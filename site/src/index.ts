import { MP4_SIZES } from "./media-sizes";

const RANGE_RE = /^bytes=(\d*)-(\d*)$/;

function parseByteRange(header: string, total: number): { start: number; end: number } | null {
  const m = RANGE_RE.exec(header.trim());
  if (!m) return null;
  const [, rawStart, rawEnd] = m;
  if (!rawStart && !rawEnd) return null;

  let start: number;
  let end: number;
  if (!rawStart) {
    const suffix = Number(rawEnd);
    if (!Number.isInteger(suffix) || suffix <= 0) return null;
    start = Math.max(0, total - suffix);
    end = total - 1;
  } else {
    start = Number(rawStart);
    end = rawEnd ? Number(rawEnd) : total - 1;
    if (!Number.isInteger(start) || !Number.isInteger(end)) return null;
  }

  if (start < 0 || start >= total || end < start) return null;
  return { start, end: Math.min(end, total - 1) };
}

function sliceStream(body: ReadableStream<Uint8Array>, start: number, end: number): ReadableStream<Uint8Array> {
  const reader = body.getReader();
  let offset = 0;

  return new ReadableStream<Uint8Array>({
    async pull(controller) {
      while (true) {
        const { done, value } = await reader.read();
        if (done) {
          controller.close();
          return;
        }
        const chunkStart = offset;
        const chunkEnd = offset + value.byteLength - 1;
        offset += value.byteLength;

        if (chunkEnd < start) continue;

        const sliceStart = Math.max(0, start - chunkStart);
        const sliceEnd = Math.min(value.byteLength, end - chunkStart + 1);
        if (sliceEnd > sliceStart) {
          controller.enqueue(value.subarray(sliceStart, sliceEnd));
        }

        if (chunkEnd >= end) {
          await reader.cancel();
          controller.close();
          return;
        }
        return;
      }
    },
    async cancel() {
      await reader.cancel();
    },
  });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    const rangeHeader = request.headers.get("range");

    // Fetch clean upstream asset without Range so ASSETS returns full Content-Length
    const upstreamReq = new Request(request.url, { method: request.method });
    const assetResponse = await env.ASSETS.fetch(upstreamReq);

    if (!assetResponse.ok) {
      return assetResponse;
    }

    const headers = new Headers(assetResponse.headers);
    if (url.pathname.endsWith(".wasm")) {
      headers.set("Content-Type", "application/wasm");
    }
    headers.set("Accept-Ranges", "bytes");
    headers.set("Vary", "Range");
    headers.set("X-Content-Type-Options", "nosniff");
    headers.set("Referrer-Policy", "strict-origin-when-cross-origin");
    headers.set("Cache-Control", "public, max-age=86400, stale-while-revalidate=604800");

    if (request.method === "HEAD" || !rangeHeader || !assetResponse.body) {
      return new Response(assetResponse.body, {
        status: assetResponse.status,
        statusText: assetResponse.statusText,
        headers,
      });
    }

    const total = Number(assetResponse.headers.get("content-length") || "0") || (MP4_SIZES[url.pathname] ?? 0);
    if (!Number.isInteger(total) || total <= 0) {
      return new Response(assetResponse.body, {
        status: assetResponse.status,
        statusText: assetResponse.statusText,
        headers,
      });
    }

    const range = parseByteRange(rangeHeader, total);
    if (!range) {
      await assetResponse.body.cancel();
      headers.set("Content-Range", `bytes */${total}`);
      headers.delete("Content-Length");
      console.log(JSON.stringify({ message: "unsatisfiable range", path: url.pathname, range: rangeHeader }));
      return new Response(null, { status: 416, headers });
    }

    const length = range.end - range.start + 1;
    headers.set("Content-Range", `bytes ${range.start}-${range.end}/${total}`);
    headers.set("Content-Length", String(length));

    return new Response(sliceStream(assetResponse.body, range.start, range.end), {
      status: 206,
      statusText: "Partial Content",
      headers,
    });
  },
} satisfies ExportedHandler<Env>;
