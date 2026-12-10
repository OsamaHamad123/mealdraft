import { type Context, Hono } from "hono";
import { cors } from "hono/cors";
import { chatPrompt } from "./ai/chat_prompt.ts";
import { AiFailure, type AiProvider, type ChatPiece } from "./ai/provider.ts";
import { eventText } from "./ai/sse.ts";
import { errorResponse } from "./errors.ts";
import { readBody } from "./guards/body.ts";
import { dailyHash, installIdOf, ipOf, nextReset } from "./guards/caller.ts";
import { parseChatRequest } from "./guards/chat_request.ts";
import { jpegSize } from "./guards/jpeg.ts";
import { parseReport } from "./guards/report_request.ts";
import type { Caller, Quota } from "./guards/quota.ts";
import {
  type AiKind,
  aiTimeoutMs,
  maxChatBytes,
  maxDroppedBytes,
  maxPhotoBytes,
  maxPhotoSide,
  maxReportBytes,
  type UseKind,
} from "./limits.ts";

export type Dependencies = {
  quota: Quota;
  /** Null while no AI key is set: the app then shows its sample mode. */
  ai: AiProvider | null;
  publishableKeys: string[];
  allowedOrigins: string[];
  hashSecret: string;
  now?: () => Date;
  log?: (message: string) => void;
};

type Env = { Variables: { caller: Caller } };

/** Receives everything from outside, so tests can pass fakes. */
export function createApp(deps: Dependencies) {
  const now = deps.now ?? (() => new Date());
  const log = deps.log ?? console.error;

  const app = new Hono<Env>().basePath("/api");

  // A refusal that leaves the upload unread would hang. See readBody.
  app.use(async (c, next) => {
    await next();
    await readBody(c.req.raw, { maxBytes: 0, maxDropped: maxDroppedBytes })
      .catch(() => null);
  });

  app.use(cors({
    origin: (origin) => deps.allowedOrigins.includes(origin) ? origin : null,
    allowHeaders: ["apikey", "content-type", "x-install-id"],
    allowMethods: ["GET", "POST"],
    maxAge: 86_400,
  }));

  app.use("/v1/*", async (c, next) => {
    // Phones send no origin. A browser always does, and it must be ours.
    const origin = c.req.header("origin");
    if (origin && !deps.allowedOrigins.includes(origin)) {
      return errorResponse(c, "forbidden");
    }
    if (!deps.publishableKeys.includes(c.req.header("apikey") ?? "")) {
      return errorResponse(c, "forbidden");
    }
    const installId = installIdOf(c);
    if (!installId) return errorResponse(c, "bad_request");

    const today = now();
    c.set("caller", {
      device: await dailyHash(deps.hashSecret, "device", installId, today),
      ip: await dailyHash(deps.hashSecret, "ip", ipOf(c), today),
    });
    await next();
  });

  app.get("/v1/status", async (c) => {
    const [photo, chat] = await Promise.all([
      deps.quota.status("photo", c.get("caller")),
      deps.quota.status("chat", c.get("caller")),
    ]);
    return c.json({
      ai: photo.aiEnabled && deps.ai !== null,
      photosLeft: photo.left,
      chatsLeft: chat.left,
      resetsAt: nextReset(now()),
    });
  });

  app.post(
    "/v1/analyze",
    async (c) => {
      const jpeg = await readBody(c.req.raw, {
        maxBytes: maxPhotoBytes,
        maxDropped: maxDroppedBytes,
      });
      const size = jpeg && jpegSize(jpeg);
      if (!size || Math.max(size.width, size.height) > maxPhotoSide) {
        return errorResponse(c, "photo_rejected");
      }
      if (!deps.ai) return errorResponse(c, "ai_unavailable");

      const use = await takeUse(c, "photo");
      if (use instanceof Response) return use;
      const caller = c.get("caller");

      try {
        const { answer, tokens } = await deps.ai.readMeal(
          jpeg,
          AbortSignal.timeout(aiTimeoutMs),
        );
        await finish("photo", caller, true, tokens);
        return c.json({ ...answer, photosLeft: use.left });
      } catch (error) {
        const failure = error instanceof AiFailure ? error : null;
        log(`analyze failed: ${failure?.message ?? nameOf(error)}`);
        await finish("photo", caller, false, failure?.tokens);
        return errorResponse(c, "ai_unavailable");
      }
    },
  );

  app.post("/v1/chat", async (c) => {
    const body = await readBody(c.req.raw, {
      maxBytes: maxChatBytes,
      maxDropped: maxDroppedBytes,
    });
    const question = body && parseChatRequest(body);
    if (!question) return errorResponse(c, "bad_request");
    if (!deps.ai) return errorResponse(c, "ai_unavailable");

    const use = await takeUse(c, "chat");
    if (use instanceof Response) return use;
    const caller = c.get("caller");

    // Aborted when the user taps Stop, so Google stops writing too.
    const stop = new AbortController();
    const pieces = deps.ai.chat(
      question,
      AbortSignal.any([stop.signal, AbortSignal.timeout(aiTimeoutMs)]),
    )[Symbol.asyncIterator]();

    const failed = async (error: unknown) => {
      const failure = error instanceof AiFailure ? error : null;
      log(`chat failed: ${failure?.message ?? nameOf(error)}`);
      await finish("chat", caller, false, failure?.tokens);
    };

    // Wait for the first words. Until then a problem can still be a normal
    // error with its own status, which is simpler for the app.
    let next: IteratorResult<ChatPiece>;
    try {
      next = await pieces.next();
      if (next.done) throw new AiFailure("empty answer");
      if ("tokens" in next.value) {
        throw new AiFailure("empty answer", next.value.tokens);
      }
    } catch (error) {
      await failed(error);
      return errorResponse(c, "ai_unavailable");
    }

    let written = 0;
    const encoder = new TextEncoder();
    const stream = new ReadableStream<Uint8Array>({
      async pull(controller) {
        const send = (event: string, data: unknown) =>
          controller.enqueue(encoder.encode(eventText(event, data)));
        try {
          if (next.done) throw new AiFailure("stream ended early");
          const piece = next.value;
          if ("text" in piece) {
            written += piece.text.length;
            send("delta", piece);
            next = await pieces.next();
            return;
          }
          send("done", { chatsLeft: use.left });
          await finish("chat", caller, true, piece.tokens);
        } catch (error) {
          // The user stopped, and `cancel` does the counting.
          if (stop.signal.aborted) return;
          send("error", { code: "ai_unavailable" });
          await failed(error);
        }
        controller.close();
      },
      async cancel() {
        stop.abort();
        // Google sends the real numbers only at the end, so this is a guess:
        // about four letters per token. The use is not given back.
        const read = [
          chatPrompt,
          question.journal,
          question.question,
          ...question.history.map((turn) => turn.text),
        ].join("").length;
        await finish("chat", caller, true, {
          input: Math.ceil(read / 4),
          output: Math.ceil(written / 4),
        });
      },
    });
    return c.body(stream, 200, {
      "content-type": "text/event-stream; charset=utf-8",
      // Some proxies collect a response before passing it on. Not this one.
      "cache-control": "no-store, no-transform",
      "x-accel-buffering": "no",
    });
  });

  app.post("/v1/report", async (c) => {
    const body = await readBody(c.req.raw, {
      maxBytes: maxReportBytes,
      maxDropped: maxDroppedBytes,
    });
    const report = body && parseReport(body);
    if (!report) return errorResponse(c, "bad_request");
    const use = await takeUse(c, "report");
    if (use instanceof Response) return use;
    await deps.quota.saveReport(report);
    return c.body(null, 204);
  });

  /**
   * Last step before money is spent: one use, or the answer that refuses it.
   * If the counter can't be read, we stop here: no AI call is better than an
   * uncounted one.
   */
  async function takeUse(
    c: Context<Env>,
    kind: UseKind,
  ): Promise<{ left: number } | Response> {
    try {
      const decision = await deps.quota.take(kind, c.get("caller"));
      switch (decision.outcome) {
        case "allowed":
          return decision;
        case "ai_off":
          return errorResponse(c, "ai_unavailable");
        case "limit_reached":
          return errorResponse(c, "limit_reached", {
            scope: decision.scope,
            resetsAt: nextReset(now()),
          });
      }
    } catch (error) {
      log(`quota failed: ${nameOf(error)}`);
      return errorResponse(c, "ai_unavailable");
    }
  }

  /** A missing statistic must not take a paid answer away from the user. */
  async function finish(
    kind: AiKind,
    caller: Caller,
    ok: boolean,
    tokens = { input: 0, output: 0 },
  ) {
    try {
      await deps.quota.finish(kind, caller, ok, tokens);
    } catch (error) {
      log(`finish failed: ${nameOf(error)}`);
    }
  }

  app.notFound((c) => errorResponse(c, "not_found"));
  app.onError((error, c) => {
    log(`unexpected: ${nameOf(error)}`);
    return errorResponse(c, "unexpected");
  });

  return app;
}

/** The type only. Messages can contain addresses or pieces of input. */
function nameOf(error: unknown): string {
  return error instanceof Error ? error.name : typeof error;
}
