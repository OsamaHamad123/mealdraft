import { assertEquals } from "@std/assert";
import { readBody } from "../guards/body.ts";

/** An upload that says how much of it was taken, and whether it was stopped. */
function upload(chunks: number, chunkSize = 10) {
  const seen = { chunks: 0, stopped: false };
  const body = new ReadableStream<Uint8Array>({
    pull(controller) {
      if (seen.chunks === chunks) return controller.close();
      controller.enqueue(new Uint8Array(chunkSize).fill(++seen.chunks));
    },
    cancel() {
      seen.stopped = true;
    },
  }, { highWaterMark: 0 });
  return { seen, request: new Request("http://x", { method: "POST", body }) };
}

Deno.test("an upload at the limit is returned whole", async () => {
  const { request } = upload(3);
  const bytes = await readBody(request, { maxBytes: 30, maxDropped: 100 });
  assertEquals(bytes?.length, 30);
  assertEquals([bytes?.[0], bytes?.[29]], [1, 3]);
});

Deno.test("a larger upload is refused, but still read to its end", async () => {
  const { request, seen } = upload(8);
  const bytes = await readBody(request, { maxBytes: 30, maxDropped: 100 });
  assertEquals(bytes, null);
  assertEquals(seen, { chunks: 8, stopped: false });
});

Deno.test("an endless upload is cut off", async () => {
  const { request, seen } = upload(1_000_000);
  const bytes = await readBody(request, { maxBytes: 30, maxDropped: 100 });
  assertEquals(bytes, null);
  assertEquals(seen, { chunks: 11, stopped: true });
});
