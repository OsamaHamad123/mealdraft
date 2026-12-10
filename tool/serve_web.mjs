// Serves build/web like the real host: unknown paths return index.html,
// so links such as /chat work after a refresh.
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize, sep } from 'node:path';

const root = join(import.meta.dirname, '..', 'build', 'web');
const types = {
  '.css': 'text/css',
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.mjs': 'text/javascript',
  '.png': 'image/png',
  '.wasm': 'application/wasm',
};

createServer((request, response) => {
  const { pathname } = new URL(request.url, 'http://localhost');
  let file = normalize(join(root, decodeURIComponent(pathname)));
  const isFile =
    file.startsWith(root + sep) && existsSync(file) && statSync(file).isFile();
  if (!isFile) file = join(root, 'index.html');
  response.writeHead(200, {
    'Content-Type': types[extname(file)] ?? 'application/octet-stream',
    'Cache-Control': 'no-store',
  });
  createReadStream(file).pipe(response);
}).listen(8123, '127.0.0.1', () => console.log('http://localhost:8123'));
