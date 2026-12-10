import { Hono } from "hono";
import { cors } from "hono/cors";
import { AiFailure, type AiProvider } from "./ai/provider.ts";
import { errorResponse } from "./errors.ts";
import { readBody } from "./guards/body.ts";
import { dailyHash, installIdOf, ipOf, nextReset } from "./guards/caller.ts";
import { jpegSize } from "./guards/jpeg.ts";
import type { Caller, Quota, QuotaDecision } from "./guards/quota.ts";
import {
  aiTimeoutMs,
  maxDroppedBytes,
  maxPhotoBytes,
  maxPhotoSide,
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

/** Receives everything from outside, so tests can pass fakes. */
export function createApp(deps: Dependencies) {
  const now = deps.now ?? (() => new Date());
  const log = deps.log ?? console.error;

  const app = new Hono<{ Variables: { caller: Caller } }>().basePath("/api");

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
    const { aiEnabled, left } = await deps.quota.status(
      "photo",
      c.get("caller"),
    );
    return c.json({
      ai: aiEnabled && deps.ai !== null,
      photosLeft: left,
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

      // Last step before money is spent. If the counter can't be read, we
      // stop here: no AI call is better than an uncounted one.
      const caller = c.get("caller");
      const decision = await deps.quota.take("photo", caller)
        .catch((error): QuotaDecision => {
          log(`quota failed: ${nameOf(error)}`);
          return { outcome: "ai_off" };
        });
      if (decision.outcome === "ai_off") {
        return errorResponse(c, "ai_unavailable");
      }
      if (decision.outcome === "limit_reached") {
        return errorResponse(c, "limit_reached", {
          scope: decision.scope,
          resetsAt: nextReset(now()),
        });
      }

      try {
        const { answer, tokens } = await deps.ai.readMeal(
          jpeg,
          AbortSignal.timeout(aiTimeoutMs),
        );
        await finish(caller, true, tokens);
        return c.json({ ...answer, photosLeft: decision.left });
      } catch (error) {
        const failure = error instanceof AiFailure ? error : null;
        log(`analyze failed: ${failure?.message ?? nameOf(error)}`);
        await finish(caller, false, failure?.tokens);
        return errorResponse(c, "ai_unavailable");
      }
    },
  );

  /** A missing statistic must not take a paid answer away from the user. */
  async function finish(
    caller: Caller,
    ok: boolean,
    tokens = { input: 0, output: 0 },
  ) {
    try {
      await deps.quota.finish("photo", caller, ok, tokens);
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
