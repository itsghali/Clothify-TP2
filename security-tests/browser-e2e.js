import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { createServer } from 'node:http';
import { mkdir, readFile } from 'node:fs/promises';
import { dirname, extname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';

import {
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  setDoc,
} from 'firebase/firestore';
import 'firebase/compat/firestore';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { chromium } from 'playwright';

const projectId = 'demo-clothify';
const firebaseSdkVersion = '13.3.0';
const emulatorAddress = '127.0.0.1';
const authHost = `${emulatorAddress}:9099`;
const firestoreHost = `${emulatorAddress}:8080`;
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const buildDirectory = resolve(root, 'build', 'e2e-web');
const widths = [320, 390, 599, 600, 768, 1023, 1024, 1440, 1920];
const mimeTypes = {
  '.css': 'text/css; charset=utf-8',
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.ttf': 'font/ttf',
  '.wasm': 'application/wasm',
};

function assertEmulatorEnvironment() {
  if (
    process.env.FIREBASE_AUTH_EMULATOR_HOST !== authHost ||
    process.env.FIRESTORE_EMULATOR_HOST !== firestoreHost ||
    process.env.GCLOUD_PROJECT !== projectId
  ) {
    throw new Error('E2E requires the dedicated loopback Firebase emulators.');
  }
}

async function authEmulatorRequest(endpoint, payload) {
  const response = await fetch(
    `http://${authHost}/identitytoolkit.googleapis.com/v1/${endpoint}?key=emulator-only`,
    {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload),
    },
  );
  const result = await response.json();
  if (!response.ok) {
    throw new Error(
      `Auth emulator request ${endpoint} failed with status ${response.status}: ${result.error?.message ?? 'unknown error'}`,
    );
  }
  return result;
}

function buildEmulatorWeb() {
  const command =
    process.platform === 'win32'
      ? process.env.ComSpec ?? 'cmd.exe'
      : 'flutter';
  const args =
    process.platform === 'win32'
      ? [
          '/d',
          '/s',
          '/c',
          'flutter build web --no-pub --target lib/main_emulator.dart --dart-define=CLOTHIFY_E2E=true --dart-define=CLOTHIFY_E2E_EMULATOR_HOST=127.0.0.1 --output build/e2e-web',
        ]
      : [
          'build',
          'web',
          '--no-pub',
          '--target',
          'lib/main_emulator.dart',
          '--dart-define=CLOTHIFY_E2E=true',
          `--dart-define=CLOTHIFY_E2E_EMULATOR_HOST=${emulatorAddress}`,
          '--output',
          'build/e2e-web',
        ];
  execFileSync(
    command,
    args,
    {
      cwd: root,
      stdio: 'inherit',
    },
  );
}

function startWebServer() {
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

    const relativePath = pathname === '/' ? 'index.html' : pathname.slice(1);
    const file = resolve(buildDirectory, relativePath);
    if (file !== buildDirectory && !file.startsWith(`${buildDirectory}${sep}`)) {
      response.writeHead(403).end();
      return;
    }

    try {
      const contents = await readFile(file);
      response.writeHead(200, {
        'content-type': mimeTypes[extname(file)] ?? 'application/octet-stream',
      });
      response.end(contents);
    } catch (error) {
      if (error.code === 'ENOENT') {
        response.writeHead(404).end();
        return;
      }
      console.error(`E2E static server failed to read ${relativePath}:`, error);
      response.writeHead(500).end();
    }
  });

  return new Promise((resolveServer, reject) => {
    server.once('error', reject);
    server.listen(0, emulatorAddress, () => {
      server.removeListener('error', reject);
      resolveServer(server);
    });
  });
}

async function installNetworkGuard(page, baseUrl) {
  const allowedOrigins = new Set([
    baseUrl,
    `http://${emulatorAddress}:8080`,
    `http://${emulatorAddress}:9099`,
  ].map((value) => new URL(value).origin));

  await page.route('**/*', async (route) => {
    const url = new URL(route.request().url());
    if (url.protocol === 'http:' && allowedOrigins.has(url.origin)) {
      await route.continue();
      return;
    }

    const canvasKitAsset = url.pathname.match(
      /^\/flutter-canvaskit\/[^/]+\/(.+)$/,
    );
    if (url.protocol === 'https:' &&
        url.hostname === 'www.gstatic.com' &&
        canvasKitAsset) {
      const localFile = resolve(
        buildDirectory,
        'canvaskit',
        canvasKitAsset[1],
      );
      if (!localFile.startsWith(`${resolve(buildDirectory, 'canvaskit')}${sep}`)) {
        throw new Error('Rejected an invalid local CanvasKit asset path.');
      }
      const contents = await readFile(localFile);
      await route.fulfill({
        status: 200,
        body: contents,
        contentType:
          mimeTypes[extname(localFile)] ?? 'application/octet-stream',
        headers: { 'access-control-allow-origin': '*' },
      });
      return;
    }

    const firebaseSdkAsset = url.pathname.match(
      new RegExp(
        `^/firebasejs/${firebaseSdkVersion}/(firebase-(?:app|auth|firestore-pipelines)\\.js)$`,
      ),
    );
    if (
      url.protocol === 'https:' &&
      url.hostname === 'www.gstatic.com' &&
      firebaseSdkAsset
    ) {
      const localFile = resolve(
        root,
        'security-tests',
        'node_modules',
        'firebase',
        firebaseSdkAsset[1],
      );
      const contents = await readFile(localFile);
      await route.fulfill({
        status: 200,
        body: contents,
        contentType: mimeTypes[extname(localFile)],
        headers: { 'access-control-allow-origin': '*' },
      });
      return;
    }

    await route.abort();
  });
}

async function newIsolatedPage(browser, width, baseUrl) {
  const context = await browser.newContext({
    viewport: { width, height: 900 },
    isMobile: width < 600,
    hasTouch: width < 600,
  });
  const page = await context.newPage();
  const startupErrors = [];
  page.on('pageerror', (error) =>
    startupErrors.push(`runtime: ${error.message}`),
  );
  page.on('console', (message) => {
    if (message.type() === 'error') {
      startupErrors.push(`console: ${message.text()}`);
    }
  });
  page.on('requestfailed', (request) => {
    startupErrors.push(
      `request: ${new URL(request.url()).pathname} (${request.failure()?.errorText ?? 'failed'})`,
    );
  });
  await installNetworkGuard(page, baseUrl);
  await page.goto(baseUrl, { waitUntil: 'domcontentloaded' });
  await enableAppAutomation(page);
  try {
    await page.getByRole('textbox', { name: 'Login' }).waitFor({
      state: 'visible',
      timeout: 60000,
    });
  } catch (error) {
    const diagnostics = await page.evaluate(() => ({
      bodyText: document.body.innerText.slice(0, 1000),
      viewport: {
        width: window.innerWidth,
        height: window.innerHeight,
      },
      flutterView: document.querySelector('flutter-view')
        ?.getBoundingClientRect()
        .toJSON(),
    }));
    await page.screenshot({
      path: resolve(root, 'build', 'p4-e2e-startup-failure.png'),
      fullPage: false,
    });
    throw new Error(
      `Flutter Web did not expose Login: ${JSON.stringify({ diagnostics, startupErrors })}`,
      { cause: error },
    );
  }
  return { context, page };
}

async function enableAppAutomation(page) {
  await page.addStyleTag({
    content: '.firebase-emulator-warning { display: none !important; }',
  });
  await page
    .locator('flt-semantics-placeholder')
    .evaluate((element) => element.click());
}

async function fillAndSignIn(page, account) {
  await waitForSubmitReady(page);
  const loginField = page.getByRole('textbox', { name: 'Login' });
  const passwordField = page.getByLabel('Password');
  await fillTextField(loginField, account.email);
  await fillTextField(passwordField, account.password);
  assert.equal(await loginField.inputValue(), account.email);
  await page.getByRole('button', { name: 'Se connecter' }).click();
  try {
    await page.getByText('Acheter', { exact: true }).last().waitFor({
      state: 'visible',
      timeout: 15000,
    });
  } catch (error) {
    const diagnostics = await page.evaluate(() => ({
      bodyText: document.body.innerText.slice(0, 1000),
      inputs: [...document.querySelectorAll('input')].map((input) => ({
        label: input.getAttribute('aria-label'),
        valueLength: input.value.length,
      })),
    }));
    throw new Error(
      `Authenticated home did not load: ${JSON.stringify(diagnostics)}`,
      { cause: error },
    );
  }
}

async function fillTextField(field, value) {
  await field.click();
  await field.press('Control+A');
  await field.press('Backspace');
  await field.evaluate(
    () => new Promise((resolveFrame) =>
      requestAnimationFrame(() => requestAnimationFrame(resolveFrame)),
    ),
  );
  await field.pressSequentially(value, { delay: 5 });
}

async function selectTab(page, label) {
  const tab = page.getByRole('button', {
    name: new RegExp(`^${label} Tab`),
  });
  try {
    await tab.click({ timeout: 5000 });
  } catch (error) {
    const diagnostics = await page.evaluate(() => ({
      bodyText: document.body.innerText.slice(0, 1000),
      semantics: [...document.querySelectorAll('flt-semantics')].map(
        (element) => ({
          role: element.getAttribute('role'),
          label: element.getAttribute('aria-label'),
          text: element.innerText,
          bounds: element.getBoundingClientRect().toJSON(),
          html: element.outerHTML.slice(0, 500),
        }),
      ),
      labeledElements: [
        ...document.querySelectorAll('[role], [aria-label]'),
      ].slice(-20).map((element) => ({
        tag: element.tagName,
        role: element.getAttribute('role'),
        label: element.getAttribute('aria-label'),
        text: element.innerText,
      })),
    }));
    await page.screenshot({
      path: resolve(root, 'build', `p4-e2e-${label.toLowerCase()}.png`),
      fullPage: true,
    });
    throw new Error(
      `Could not select ${label} tab: ${JSON.stringify(diagnostics)}`,
      { cause: error },
    );
  }
}

function getText(page, value) {
  const escaped = value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  return page.getByText(new RegExp(escaped.replace(/\s+/g, '\\s+')));
}

async function waitForSubmitReady(page) {
  const submit = page.getByRole('button', { name: 'Se connecter' });
  for (let attempt = 0; attempt < 50; attempt++) {
    if (await submit.isEnabled()) return;
    await page.waitForTimeout(100);
  }
  throw new Error('Login submit control did not become enabled.');
}

async function verifyScreen(page, width, screen, evidenceDirectory) {
  const metrics = await page.evaluate(() => ({
    clientWidth: document.documentElement.clientWidth,
    innerWidth: window.innerWidth,
    scrollWidth: document.documentElement.scrollWidth,
    flutterView: document.querySelector('flutter-view')
      ?.getBoundingClientRect()
      .toJSON(),
  }));
  assert.equal(metrics.innerWidth, width, `${screen}: viewport width`);
  assert.ok(
    metrics.scrollWidth <= metrics.clientWidth + 1,
    `${screen} overflows horizontally at ${width}px: ${JSON.stringify(metrics)}`,
  );
  assert.ok(
    metrics.flutterView &&
      metrics.flutterView.left >= -1 &&
      metrics.flutterView.right <= width + 1,
    `${screen} Flutter view exceeds the viewport at ${width}px: ${JSON.stringify(metrics)}`,
  );

  if (screen === 'catalogue') {
    const expectedColumns = width < 600 ? 2 : width < 1024 ? 3 : 4;
    const itemBounds = [];
    for (const button of await page.getByRole('button').all()) {
      const name = (await button.innerText()).replace(/\s+/g, ' ');
      if (!name.includes('Taille') || !/\b\d+\s*DH\b/.test(name)) continue;
      const bounds = await button.boundingBox();
      if (bounds) itemBounds.push(bounds);
    }
    const firstRowY = Math.min(...itemBounds.map((bounds) => bounds.y));
    const firstRow = itemBounds.filter(
      (bounds) => Math.abs(bounds.y - firstRowY) < 2,
    );
    assert.ok(
      firstRow.length >= expectedColumns,
      `Catalogue first row is incomplete at ${width}px.`,
    );
    assert.equal(
      new Set(firstRow.map((bounds) => Math.round(bounds.x))).size,
      expectedColumns,
      `Catalogue should use ${expectedColumns} columns at ${width}px.`,
    );
  }

  await page.screenshot({
    path: join(evidenceDirectory, `${width}-${screen}.png`),
    fullPage: false,
  });

  await page.mouse.move(width / 2, 450);
  await page.mouse.wheel(0, 1000);
  await page.waitForTimeout(100);

  const buttons = await page.getByRole('button').all();
  for (const button of buttons) {
    const bounds = await button.boundingBox();
    if (bounds) {
      const name =
        (await button.getAttribute('aria-label')) ??
        (await button.innerText());
      if (
        screen === 'catalogue' &&
        name.includes('Taille') &&
        /\b\d+\s*DH\b/.test(name)
      ) {
        continue;
      }
      assert.ok(
        bounds.width >= 48 && bounds.height >= 48,
        `${screen} button "${name}" is smaller than 48 logical pixels at ${width}px: ${JSON.stringify(bounds)}`,
      );
    }
  }

  await page.mouse.wheel(0, -1000);
  await page.waitForTimeout(100);
  return metrics;
}

test(
  'browser Auth and Firestore flows use isolated emulators at all approved widths',
  { timeout: 15 * 60 * 1000 },
  async (t) => {
    assertEmulatorEnvironment();
    const authReadiness = await fetch(
      `http://${authHost}/emulator/v1/projects/${projectId}/config`,
    );
    if (!authReadiness.ok) {
      throw new Error('Firebase Auth emulator readiness check failed.');
    }

    const runId = randomUUID().replaceAll('-', '');
    const testEnvironment = await initializeTestEnvironment({
      projectId,
      firestore: {
        host: emulatorAddress,
        port: 8080,
        rules: await readFile(resolve(root, 'firestore.rules'), 'utf8'),
      },
    });
    const accounts = [];
    const clothes = [
      {
        id: `p4-${runId}-00-jacket`,
        imageUrl:
          'https://res.cloudinary.com/i3tsmkmq/image/upload/v1/e2e-jacket.png',
        title: `Veste E2E ${runId.slice(0, 8)}`,
        category: 'Veste',
        size: 'M',
        brand: 'Clothify E2E',
        price: 79,
      },
      {
        id: `p4-${runId}-01-shirt`,
        imageUrl:
          'https://res.cloudinary.com/i3tsmkmq/image/upload/v1/e2e-shirt.png',
        title: `Haut E2E ${runId.slice(0, 8)}`,
        category: 'Haut',
        size: 'S',
        brand: 'Clothify E2E',
        price: 49,
      },
      ...Array.from({ length: 10 }, (_, index) => {
        const category = [
          'Pantalon',
          'Short',
          'Haut',
          'Veste',
          'Robe',
          'Jupe',
        ][index % 6];
        return {
          id: `p4-${runId}-${String(index + 2).padStart(2, '0')}-clothing`,
          imageUrl: `https://res.cloudinary.com/i3tsmkmq/image/upload/v1/e2e-${index}.png`,
          title: `Vêtement E2E ${index + 3}-${runId.slice(0, 6)}`,
          category,
          size: ['Haut', 'Veste'].includes(category) ? 'S' : '38',
          brand: 'Clothify E2E',
          price: 30 + index,
        };
      }),
    ];

    async function createAccount(
      label,
      withProfile = true,
      email = `p4-${label}-${runId}@example.test`,
    ) {
      const password = `e2e-${randomUUID()}-A1!`;
      const credential = await authEmulatorRequest('accounts:signUp', {
        email,
        password,
        returnSecureToken: true,
      });
      const account = {
        email,
        password,
        idToken: credential.idToken,
        uid: credential.localId,
        withProfile,
      };
      accounts.push(account);
      return account;
    }

    let browser;
    let server;
    let page;
    try {
      const primary = await createAccount('primary');
      const other = await createAccount('other');
      const noProfile = await createAccount('missing-profile', false);
      for (const account of [primary, noProfile]) {
        const verified = await authEmulatorRequest(
          'accounts:signInWithPassword',
          {
            email: account.email,
            password: account.password,
            returnSecureToken: true,
          },
        );
        assert.equal(verified.localId, account.uid);
      }
      const responsiveAccounts = [];
      for (const width of widths) {
        responsiveAccounts.push(
          await createAccount(
            `viewport-${width}`,
            true,
            `e2e-${width}-${runId.slice(0, 6)}@example.test`,
          ),
        );
      }

      await testEnvironment.withSecurityRulesDisabled(async (context) => {
        const firestore = context.firestore();
        await Promise.all([
          ...accounts
            .filter((account) => account.withProfile)
            .map((account) =>
              setDoc(doc(firestore, 'users', account.uid), {
                login: account.email,
                birthday: Timestamp.fromDate(
                  new Date('1998-05-10T00:00:00.000Z'),
                ),
                address: 'Adresse de test 1',
                postalCode: '02060',
                city: 'Casablanca',
              }),
            ),
          ...clothes.map((item) =>
            setDoc(doc(firestore, 'clothes', item.id), {
              imageUrl: item.imageUrl,
              title: item.title,
              category: item.category,
              size: item.size,
              brand: item.brand,
              price: item.price,
            }),
          ),
        ]);
      });

      await testEnvironment.withSecurityRulesDisabled(async (context) => {
        await getDocs(collection(context.firestore(), `e2e-readiness-${runId}`));
      });
      let seededClothesCount = 0;
      await testEnvironment.withSecurityRulesDisabled(async (context) => {
        seededClothesCount = (
          await getDocs(collection(context.firestore(), 'clothes'))
        ).size;
      });
      assert.equal(seededClothesCount, clothes.length);

      buildEmulatorWeb();
      server = await startWebServer();
      const address = server.address();
      const baseUrl = `http://${emulatorAddress}:${address.port}/`;
      browser = await chromium.launch({ headless: true });
      const evidenceDirectory = resolve(root, 'build', 'p4-responsive');
      await mkdir(evidenceDirectory, { recursive: true });

      const validation = await newIsolatedPage(browser, 1440, baseUrl);
      page = validation.page;

      const keyboardLogin = page.getByRole('textbox', { name: 'Login' });
      await keyboardLogin.focus();
      await page.keyboard.press('Tab');
      assert.equal(
        await page.evaluate(
          () => document.activeElement?.getAttribute('aria-label'),
        ),
        'Password',
        'Keyboard focus should advance from Login to Password.',
      );
      await page.keyboard.press('Tab');
      const focusedSubmit = await page.evaluate(() => {
        const element = document.activeElement;
        return {
          role: element?.getAttribute('role'),
          text: element?.textContent,
        };
      });
      assert.deepEqual(
        focusedSubmit,
        { role: 'button', text: 'Se connecter' },
        `Keyboard focus should advance from Password to submit: ${JSON.stringify(focusedSubmit)}`,
      );
      await page.waitForTimeout(400);
      await page.screenshot({
        path: join(evidenceDirectory, 'keyboard-login.png'),
        fullPage: false,
      });

      await page.getByRole('button', { name: 'Se connecter' }).click();
      await page
        .getByText('Saisissez une adresse email valide.', { exact: true })
        .first()
        .waitFor({ state: 'visible' });

      const invalidEmail = `invalid-${runId}@example.test`;
      const loginField = page.getByRole('textbox', { name: 'Login' });
      await fillTextField(loginField, invalidEmail);
      assert.ok(
        (await loginField.inputValue()) === invalidEmail,
        'Browser did not populate the invalid-login email field.',
      );
      await fillTextField(
        page.getByLabel('Password'),
        `invalid-${runId}-password`,
      );
      await page.getByRole('button', { name: 'Se connecter' }).click();
      try {
        await page
          .getByText(
            'Connexion impossible. Vérifiez vos identifiants et réessayez.',
            { exact: true },
          )
          .first()
          .waitFor({ state: 'visible', timeout: 10000 });
          await waitForSubmitReady(page);
      } catch (error) {
        const bodyText = await page.locator('body').innerText();
        await page.screenshot({
          path: resolve(root, 'build', 'p4-e2e-invalid-login.png'),
          fullPage: true,
        });
        throw new Error(
          `Invalid login did not show the expected error: ${bodyText.slice(0, 1000)}`,
          { cause: error },
        );
      }

      await validation.context.close();
      const missingProfile = await newIsolatedPage(browser, 1440, baseUrl);
      page = missingProfile.page;
      const authFailureMessages = [];
      page.on('console', (message) => {
        if (message.text().startsWith('Clothify sign-in failed (')) {
          authFailureMessages.push(message.text());
        }
      });
      page.on('response', async (response) => {
        const url = new URL(response.url());
        if (
          response.status() >= 400 &&
          url.pathname.includes('accounts:signInWithPassword')
        ) {
          let reason = 'unknown';
          try {
            reason = (await response.json()).error?.message ?? reason;
          } catch {
            reason = 'non-JSON error';
          }
          console.error(`[E2E Auth ${response.status()}] ${reason}`);
        }
      });
      await fillTextField(
        page.getByRole('textbox', { name: 'Login' }),
        noProfile.email,
      );
      await fillTextField(page.getByLabel('Password'), noProfile.password);
      await page.getByRole('button', { name: 'Se connecter' }).click();
      try {
        await page
          .getByText(
            'Connexion impossible. Vérifiez vos identifiants et réessayez.',
            { exact: true },
          )
          .first()
          .waitFor({ state: 'visible', timeout: 15000 });
      } catch (error) {
        const bodyText = await page.locator('body').innerText();
        await page.screenshot({
          path: resolve(root, 'build', 'p4-e2e-missing-profile.png'),
          fullPage: true,
        });
        throw new Error(
          `Missing-profile login did not fail as expected: ${bodyText.slice(0, 1000)}; failures=${authFailureMessages.join(',')}`,
          { cause: error },
        );
      }
      await waitForSubmitReady(page);
      await page.getByRole('textbox', { name: 'Login' }).waitFor({
        state: 'visible',
      });
      assert.ok(
        authFailureMessages.includes(
          'Clothify sign-in failed (profile-not-found)',
        ),
        'The authenticated account without a profile must be rejected for the missing profile.',
      );
      assert.equal(
        await page.getByText('Acheter', { exact: true }).count(),
        0,
      );

      await missingProfile.context.close();
      const primarySession = await newIsolatedPage(browser, 1440, baseUrl);
      page = primarySession.page;
      await fillAndSignIn(page, primary);
      try {
        await getText(page, clothes[0].title).waitFor({
          state: 'visible',
          timeout: 15000,
        });
      } catch (error) {
        const bodyText = await page.locator('body').innerText();
        await page.screenshot({
          path: resolve(root, 'build', 'p4-e2e-catalogue.png'),
          fullPage: true,
        });
        throw new Error(
          `Catalogue did not render seeded records: ${bodyText.slice(0, 1000)}`,
          { cause: error },
        );
      }
      await getText(page, clothes[0].title).first().click();
      await page
        .getByText(`Catégorie : ${clothes[0].category}`, { exact: true })
        .waitFor({ state: 'visible' });
      await page.getByRole('button', { name: 'Ajouter au panier' }).click();
      await page.getByRole('button', { name: 'Retour' }).click();
      await getText(page, clothes[1].title).first().click();
      await page
        .getByText(`Catégorie : ${clothes[1].category}`, { exact: true })
        .waitFor({ state: 'visible' });
      await page.getByRole('button', { name: 'Ajouter au panier' }).click();

      await selectTab(page, 'Panier');
      await page
        .getByText('Total : 128 DH', { exact: true })
        .first()
        .waitFor({ state: 'visible' });
      await page
        .getByRole('button', { name: `Retirer ${clothes[0].title}` })
        .click();
      await page
        .getByText('Total : 49 DH', { exact: true })
        .first()
        .waitFor({ state: 'visible' });

      await selectTab(page, 'Profil');
      const primaryAddress = page.getByRole('textbox', { name: 'Adresse' });
      await primaryAddress.waitFor({ state: 'visible' });
      await fillTextField(primaryAddress, `Adresse mise à jour ${runId}`);
      await page.getByRole('button', { name: 'Valider' }).click();
      await page
        .getByText('Profil enregistré.', { exact: true })
        .first()
        .waitFor({ state: 'visible' });

      let updatedAddress;
      await testEnvironment.withSecurityRulesDisabled(async (context) => {
        const updatedProfile = await getDoc(
          doc(context.firestore(), 'users', primary.uid),
        );
        updatedAddress = updatedProfile.data()?.address;
      });
      assert.equal(updatedAddress, `Adresse mise à jour ${runId}`);

      await page.getByRole('button', { name: 'Se déconnecter' }).click();
      await page.getByRole('textbox', { name: 'Login' }).waitFor({
        state: 'visible',
      });
      await page.reload({ waitUntil: 'domcontentloaded' });
      await enableAppAutomation(page);
      await page.getByRole('textbox', { name: 'Login' }).waitFor({
        state: 'visible',
      });
      assert.equal(
        await page.getByText('Acheter', { exact: true }).count(),
        0,
        'private navigation must not survive logout and reload',
      );

      await fillAndSignIn(page, primary);
      await selectTab(page, 'Panier');
      await page
        .getByText('Total : 49 DH', { exact: true })
        .first()
        .waitFor({ state: 'visible' });
      await selectTab(page, 'Profil');
      await page.getByRole('button', { name: 'Se déconnecter' }).waitFor({
        state: 'visible',
      });
      await page.getByRole('button', { name: 'Se déconnecter' }).click();
      await page.getByRole('textbox', { name: 'Login' }).waitFor({
        state: 'visible',
      });
      await fillAndSignIn(page, other);
      await selectTab(page, 'Panier');
      await page
        .getByText('Total : 0 DH', { exact: true })
        .first()
        .waitFor({ state: 'visible' });

      for (let index = 0; index < widths.length; index++) {
        const width = widths[index];
        const { context: viewportContext, page: viewportPage } =
          await newIsolatedPage(browser, width, baseUrl);
        try {
          const records = [];
          records.push(
            await verifyScreen(
              viewportPage,
              width,
              'login',
              evidenceDirectory,
            ),
          );
          await fillAndSignIn(viewportPage, responsiveAccounts[index]);
          await getText(viewportPage, clothes[0].title)
            .waitFor({ state: 'visible' });
          records.push(
            await verifyScreen(
              viewportPage,
              width,
              'catalogue',
              evidenceDirectory,
            ),
          );

          await getText(viewportPage, clothes[0].title).first().click();
          await viewportPage
            .getByText(`Catégorie : ${clothes[0].category}`, { exact: true })
            .waitFor({ state: 'visible' });
          records.push(
            await verifyScreen(
              viewportPage,
              width,
              'detail',
              evidenceDirectory,
            ),
          );

          await viewportPage
            .getByRole('button', { name: 'Ajouter au panier' })
            .click();
          await viewportPage
            .getByText('Article ajouté au panier.', { exact: true })
            .waitFor({ state: 'hidden', timeout: 10000 });
          await selectTab(viewportPage, 'Panier');
          await viewportPage
            .getByText('Total : 79 DH', { exact: true })
            .first()
            .waitFor({ state: 'visible' });
          records.push(
            await verifyScreen(
              viewportPage,
              width,
              'cart',
              evidenceDirectory,
            ),
          );

          await selectTab(viewportPage, 'Profil');
          await viewportPage
            .getByRole('textbox', { name: 'Adresse' })
            .waitFor({ state: 'visible' });
          records.push(
            await verifyScreen(
              viewportPage,
              width,
              'profile',
              evidenceDirectory,
            ),
          );

          await viewportPage
            .getByRole('button', { name: 'Ajouter un vêtement' })
            .click();
          await viewportPage
            .getByRole('textbox', { name: 'Titre' })
            .waitFor({ state: 'visible' });
          await viewportPage.waitForTimeout(350);
          records.push(
            await verifyScreen(
              viewportPage,
              width,
              'add-clothing',
              evidenceDirectory,
            ),
          );
          t.diagnostic(`${width}px: ${JSON.stringify(records)}`);
        } finally {
          await viewportContext.close();
        }
      }
    } finally {
      if (page) await page.context().close();
      if (browser) await browser.close();
      if (server) {
        await new Promise((resolveClose, rejectClose) =>
          server.close((error) => (error ? rejectClose(error) : resolveClose())),
        );
      }

      await testEnvironment.withSecurityRulesDisabled(async (context) => {
        const firestore = context.firestore();
        for (const account of accounts) {
          const entries = await getDocs(
            collection(firestore, 'users', account.uid, 'cartItems'),
          );
          await Promise.all(entries.docs.map((entry) => deleteDoc(entry.ref)));
          if (account.withProfile) {
            await deleteDoc(doc(firestore, 'users', account.uid));
          }
        }
        await Promise.all(
          clothes.map((item) => deleteDoc(doc(firestore, 'clothes', item.id))),
        );
      });

      for (const account of accounts) {
        await authEmulatorRequest('accounts:delete', {
          idToken: account.idToken,
        });
      }
      await testEnvironment.cleanup();
    }
  },
);
