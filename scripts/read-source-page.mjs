import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, readdirSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const url = process.argv[2];
if (!url) {
  console.error('Usage: node scripts/read-source-page.mjs <url>');
  process.exit(1);
}

const clientModule = pathToFileURL(join(homedir(), 'AppData', 'Local', 'Temp', 'opencode', 'pw', 'node_modules', 'chrome-remote-interface', 'index.js')).href;
let CDP;
for (const spec of ['chrome-remote-interface', clientModule]) {
  try {
    CDP = (await import(spec)).default;
    break;
  } catch {}
}
if (!CDP) {
  console.error('chrome-remote-interface is not available');
  process.exit(1);
}

const browsersDir = join(homedir(), 'AppData', 'Local', 'ms-playwright');
const chromeDirs = existsSync(browsersDir) ? readdirSync(browsersDir).filter(name => name.startsWith('chromium-')).sort().reverse() : [];
let executablePath = process.env.CHROME_PATH;
if (!executablePath) {
  for (const dir of chromeDirs) {
    const candidate = join(browsersDir, dir, 'chrome-win64', 'chrome.exe');
    if (existsSync(candidate)) {
      executablePath = candidate;
      break;
    }
  }
}
if (!executablePath) {
  console.error('Chrome executable is not available');
  process.exit(1);
}

const root = process.cwd();
const profileDir = join(root, 'state', 'browser-profile');
mkdirSync(profileDir, { recursive: true });
const port = 9333;
const endpoint = `http://127.0.0.1:${port}`;

let ready = false;
for (let i = 0; i < 20; i++) {
  try {
    const response = await fetch(`${endpoint}/json/version`);
    if (response.ok) {
      ready = true;
      break;
    }
  } catch {}
  await new Promise(resolve => setTimeout(resolve, 500));
}

const chrome = ready ? null : spawn(executablePath, [
  `--user-data-dir=${profileDir}`,
  `--remote-debugging-port=${port}`,
  '--no-first-run',
  '--no-default-browser-check',
  url
], { stdio: 'ignore' });

if (!ready) {
  for (let i = 0; i < 40; i++) {
    try {
      const response = await fetch(`${endpoint}/json/version`);
      if (response.ok) {
        ready = true;
        break;
      }
    } catch {}
    await new Promise(resolve => setTimeout(resolve, 500));
  }
}
if (!ready) {
  if (chrome) chrome.kill();
  console.error('CDP endpoint is not ready');
  process.exit(1);
}

const client = await CDP({ port });
const { Page, Runtime, Network, Browser } = client;
await Page.enable();
await Runtime.enable();
await Network.enable();
await Page.navigate({ url });

async function evaluate(expression) {
  const result = await Runtime.evaluate({ expression, returnByValue: true, awaitPromise: true });
  return result.result.value;
}

const deadline = Date.now() + 180000;
let waitingReported = false;
while (Date.now() < deadline) {
  const title = await evaluate('document.title').catch(() => '');
  const state = await evaluate('document.readyState').catch(() => '');
  if (!title.includes('Один момент') && (state === 'interactive' || state === 'complete')) break;
  if (!waitingReported) {
    console.error('Пройдите проверку в открытом окне браузера.');
    waitingReported = true;
  }
  await new Promise(resolve => setTimeout(resolve, 2000));
}

const cookies = await Network.getCookies().catch(() => ({ cookies: [] }));
writeFileSync(join(root, 'state', 'browser-state.json'), JSON.stringify(cookies.cookies, null, 2));

const data = await evaluate(`(() => {
  const releases = [...document.querySelectorAll('a[href*="viewtopic.php?t="]')].map(a => ({
    title: a.textContent.trim(),
    url: a.href
  }));
  const pagination = [...document.querySelectorAll('a[href]')]
    .filter(a => a.rel === 'next' || /^(?:\\d+|\\.\\.\\.|›|»|Следующая|Next|Вперёд)$/i.test(a.textContent.trim()))
    .map(a => ({ text: a.textContent.trim(), url: a.href }));
  return {
    title: document.title,
    url: location.href,
    bodyStart: document.body ? document.body.innerText.slice(0, 600) : '',
    releases,
    pagination
  };
})()`);

console.log(JSON.stringify(data, null, 2));
await Browser.close().catch(() => {});
if (chrome) chrome.kill();
