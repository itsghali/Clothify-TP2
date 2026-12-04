import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { createReadStream } from 'node:fs';
import { copyFile, mkdir, stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { dirname, extname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';

import { chromium } from 'playwright';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const buildDirectory = resolve(root, 'build', 'p4-ai-browser');
const assetDirectory = process.env.CLOTHIFY_AI_ASSET_DIR;
const expectedModelHash =
  '82F31D7B059C6FB6B9C415155818AF4067CF955CDA098BB0D6BC45AF4993EF11';
const runtimeFiles = [
  'ort.min.js',
  'ort-wasm-simd-threaded.mjs',
  'ort-wasm-simd-threaded.wasm',
  'ort-wasm-simd-threaded.jsep.mjs',
  'ort-wasm-simd-threaded.jsep.wasm',
];
const mimeTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json',
  '.mjs': 'text/javascript; charset=utf-8',
  '.onnx': 'application/octet-stream',
  '.wasm': 'application/wasm',
};

async function sha256(path) {
  const hash = createHash('sha256');
  for await (const chunk of createReadStream(path)) hash.update(chunk);
  return hash.digest('hex').toUpperCase();
}

async function prepareAssets() {
  if (!assetDirectory) {
    throw new Error(
      'Set CLOTHIFY_AI_ASSET_DIR to the accepted benchmark results directory.',
    );
  }

  const source = resolve(assetDirectory);
  const modelPath = join(source, 'model.onnx');
  const runtimeDirectory = join(source, 'ort');
  assert.equal(
    await sha256(modelPath),
    expectedModelHash,
    'Only the approved FP32 benchmark model may be used.',
  );

  const destination = join(buildDirectory, 'clothify-ai');
  const destinationRuntime = join(destination, 'ort');
  await mkdir(destinationRuntime, { recursive: true });
  await copyFile(modelPath, join(destination, 'model.onnx'));
  for (const file of runtimeFiles) {
    await copyFile(join(runtimeDirectory, file), join(destinationRuntime, file));
  }
  await copyFile(
    join(root, 'web', 'clothing_inference.js'),
    join(buildDirectory, 'clothing_inference.js'),
  );
}

function startServer() {
  const server = createServer(async (request, response) => {
    let pathname;
    try {
      pathname = decodeURIComponent(
        new URL(request.url, 'http://127.0.0.1').pathname,
      );
    } catch {
      response.writeHead(400).end();
      return;
    }

    if (pathname === '/') {
      const html =
        '<!doctype html><meta charset="utf-8"><script src="/clothing_inference.js"></script>';
      response.writeHead(200, {
        'content-type': 'text/html; charset=utf-8',
        'content-length': Buffer.byteLength(html),
      });
      response.end(html);
      return;
    }

    const file = resolve(buildDirectory, pathname.slice(1));
    if (file !== buildDirectory && !file.startsWith(`${buildDirectory}${sep}`)) {
      response.writeHead(403).end();
      return;
    }

    try {
      const metadata = await stat(file);
      response.writeHead(200, {
        'content-type':
          mimeTypes[extname(file)] ?? 'application/octet-stream',
        'content-length': metadata.size,
      });
      createReadStream(file).pipe(response);
    } catch (error) {
      if (error.code === 'ENOENT') {
        response.writeHead(404).end();
        return;
      }
      response.writeHead(500).end();
      throw error;
    }
  });

  return new Promise((resolveServer, reject) => {
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      server.removeListener('error', reject);
      resolveServer(server);
    });
  });
}

test(
  'approved ONNX model retries session creation and runs locally in Chromium',
  { timeout: 15 * 60 * 1000 },
  async (t) => {
    await prepareAssets();
    const server = await startServer();
    const address = server.address();
    const baseUrl = `http://127.0.0.1:${address.port}/`;
    const origin = new URL(baseUrl).origin;
    const browser = await chromium.launch({ headless: true });
    const page = await browser.newPage();
    const assetTransfers = new Map();
    const externalRequests = [];
    let injectInvalidModelOnce = true;
    let modelRequestCount = 0;

    try {
      await page.route('**/*', async (route) => {
        const url = new URL(route.request().url());
        if (url.protocol !== 'http:' || url.origin !== origin) {
          externalRequests.push(url.origin);
          await route.abort();
          return;
        }
        if (url.pathname === '/clothify-ai/model.onnx') {
          modelRequestCount++;
        }
        if (injectInvalidModelOnce &&
            url.pathname === '/clothify-ai/model.onnx') {
          injectInvalidModelOnce = false;
          await route.fulfill({
            status: 200,
            body: Buffer.from('Invalid ONNX model response.'),
            contentType: 'application/octet-stream',
          });
          return;
        }
        await route.continue();
      });
      page.on('response', async (response) => {
        const url = new URL(response.url());
        if (url.origin !== origin || !url.pathname.startsWith('/clothify-ai/')) {
          return;
        }
        const headers = await response.allHeaders();
        assetTransfers.set(
          url.pathname,
          Number(headers['content-length'] ?? 0),
        );
      });
      await page.goto(baseUrl, { waitUntil: 'load' });

      const samplePng = await page.evaluate(async () => {
        const canvas = document.createElement('canvas');
        canvas.width = canvas.height = 224;
        const context = canvas.getContext('2d');
        context.fillStyle = '#ad8265';
        context.fillRect(0, 0, canvas.width, canvas.height);
        const blob = await new Promise((resolveBlob) =>
          canvas.toBlob(resolveBlob, 'image/png'),
        );
        return [...new Uint8Array(await blob.arrayBuffer())];
      });
      const failure = await page.evaluate(async (bytes) => {
        try {
          await window.clothifyClassifyImage(
            new Uint8Array(bytes),
            'image/png',
          );
          return null;
        } catch (error) {
          return `${error.name}: ${error.message}`;
        }
      }, samplePng);
      assert.ok(failure, 'The injected model-session failure should reject.');
      assert.equal(injectInvalidModelOnce, false);

      const measurements = await page.evaluate(async (bytes) => {
        const image = new Uint8Array(bytes);
        const heapBefore = performance.memory?.usedJSHeapSize ?? null;
        const initializationStart = performance.now();
        const category = await window.clothifyClassifyImage(
          image,
          'image/png',
        );
        const initializationAndFirstInferenceMs =
          performance.now() - initializationStart;
        const warmInferenceMs = [];
        for (let index = 0; index < 3; index++) {
          const start = performance.now();
          await window.clothifyClassifyImage(image, 'image/png');
          warmInferenceMs.push(performance.now() - start);
        }
        return {
          category,
          initializationAndFirstInferenceMs,
          warmInferenceMs,
          jsHeapBefore: heapBefore,
          jsHeapAfter: performance.memory?.usedJSHeapSize ?? null,
        };
      }, samplePng);

      assert.ok(
        ['Pantalon', 'Short', 'Haut', 'Veste', 'Robe', 'Jupe'].includes(
          measurements.category,
        ),
      );
      assert.equal(externalRequests.length, 0);
      assert.ok(modelRequestCount >= 2, 'The failed model session should retry.');
      assert.ok(assetTransfers.get('/clothify-ai/model.onnx') > 300_000_000);
      assert.ok(
        measurements.warmInferenceMs.every(
          (duration) => Number.isFinite(duration) && duration > 0,
        ),
      );
      t.diagnostic(
        JSON.stringify({
          measurements,
          transferBytes: [...assetTransfers.values()].reduce(
            (total, bytes) => total + bytes,
            0,
          ),
          assets: [...assetTransfers.entries()],
          memoryNote:
            'JS heap only; WebAssembly linear memory and total process memory are not included.',
          injectedInvalidModelOnce: true,
          modelRequestCount,
        }),
      );
    } finally {
      await page.close();
      await browser.close();
      await new Promise((resolveClose, rejectClose) =>
        server.close((error) => (error ? rejectClose(error) : resolveClose())),
      );
    }
  },
);
