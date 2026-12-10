/**
 * Reads an upload and returns it, or null when it is larger than `maxBytes`.
 *
 * Supabase's gateway holds back our answer until the upload is taken, so a
 * refusal has to read the rest too. Those bytes are dropped, never stored,
 * and reading stops at `maxDropped`.
 */
export async function readBody(
  request: Request,
  { maxBytes, maxDropped }: { maxBytes: number; maxDropped: number },
): Promise<Uint8Array | null> {
  if (!request.body || request.bodyUsed) return new Uint8Array();

  const reader = request.body.getReader();
  let kept: Uint8Array[] = [];
  let total = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.length;
    if (total <= maxBytes) {
      kept.push(value);
    } else {
      kept = [];
      if (total > maxDropped) {
        await reader.cancel().catch(() => {});
        break;
      }
    }
  }
  if (total > maxBytes) return null;

  const bytes = new Uint8Array(total);
  let offset = 0;
  for (const chunk of kept) {
    bytes.set(chunk, offset);
    offset += chunk.length;
  }
  return bytes;
}
