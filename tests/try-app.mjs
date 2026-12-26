// Uses a built Onemory.app the way a person would, with a memory of its own that is deleted afterwards. It is run
// by the Node.js inside the app, so nothing else has to be installed:
//
//   Onemory.app/Contents/MacOS/onemory-node try-app.mjs Onemory.app [version]
//
// packaging/release.sh runs it before a release, and tests/try-app.mjs in onemory-releases is the same file, run on
// a clean Mac after one. Change both together.
import { spawn } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const app = resolve(process.argv[2] ?? "Onemory.app");
const wanted = process.argv[3];
const engine = join(app, "Contents", "Resources", "engine");
const home = mkdtempSync(join(tmpdir(), "onemory-try-"));
const data = join(home, "data");
// The real HOME, and with it the person's own memory and settings, stays out of reach.
const env = { PATH: "/usr/bin:/bin", HOME: home, CFFIXED_USER_HOME: home, TMPDIR: process.env.TMPDIR ?? "/tmp", ONEMORY_DATA: data };
const running = new Set();
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function check(ok, what) {
  if (!ok) throw new Error(what);
  console.log(`ok  ${what}`);
}

function start(command, args) {
  const child = spawn(command, args, { env, stdio: ["pipe", "pipe", "pipe"] });
  running.add(child);
  child.once("exit", () => running.delete(child));
  child.text = "";
  child.stdout.on("data", (c) => { child.text += c; });
  child.errors = "";
  child.stderr.on("data", (c) => { child.errors += c; });
  return child;
}

async function until(what, seconds, probe) {
  for (const end = Date.now() + seconds * 1000; Date.now() < end; await sleep(100)) {
    const found = await probe();
    if (found) return found;
  }
  throw new Error(`waited ${seconds} s in vain: ${what}`);
}

async function stop(child) {
  if (child.exitCode !== null || child.signalCode) return;
  child.kill("SIGTERM");
  await until("the program stops when asked", 20, () => child.exitCode !== null || child.signalCode);
}

async function main() {
  const server = start(process.execPath, [join(engine, "onemory.mjs"), "--port", "0", "--data", data]);
  const line = await until("Onemory starts", 60, () => {
    if (server.exitCode !== null) throw new Error(`Onemory ended at once: ${server.errors}`);
    return /^\{.*\}$/m.exec(server.text)?.[0];
  });
  const { url, version } = JSON.parse(line);
  check(/^http:\/\/127\.0\.0\.1:\d+$/.test(url), "it starts, and only this computer can reach it");
  check(!wanted || version === wanted, `its version is ${version}`);

  const token = readFileSync(join(data, "token"), "utf8").trim();
  check((statSync(join(data, "token")).mode & 0o077) === 0, "nobody else can read its token");
  const ask = async (path, init = {}, key = token) => {
    const res = await fetch(url + path, { ...init, headers: { "Content-Type": "application/json", ...(key ? { Authorization: `Bearer ${key}` } : {}) } });
    return { status: res.status, body: await res.text() };
  };
  const health = JSON.parse((await ask("/health", {}, "")).body);
  check(health.ok === true && health.mode === "local", "it says that it is well");
  check((await ask("/recall?query=x", {}, "")).status === 401, "it answers nobody without the token");
  const page = await ask("/", {}, "");
  check(page.status === 200 && page.body.includes("<html"), "the dashboard opens");

  const saved = await ask("/capture", { method: "POST", body: JSON.stringify({ content: "The spare key of the workshop hangs behind the blue toolbox.", source: "try" }) });
  check(saved.status === 200, "it saves a memory");
  const { results } = JSON.parse((await ask(`/recall?query=${encodeURIComponent("where can I find a way into the shed when I lost mine?")}`)).body);
  check(results?.[0]?.content?.includes("blue toolbox"), "it recalls it by meaning, from other words");

  // The way Claude Desktop connects: a program that speaks MCP over its input and output.
  const bridge = start(process.execPath, [join(engine, "mcp-stdio.mjs")]);
  const send = (message) => bridge.stdin.write(`${JSON.stringify({ jsonrpc: "2.0", ...message })}\n`);
  const answer = (id) => until(`MCP answers message ${id}`, 30, () => bridge.text.split("\n").filter(Boolean).map((l) => JSON.parse(l)).find((m) => m.id === id));
  send({ id: 1, method: "initialize", params: { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "try-app", version: "1" } } });
  check((await answer(1)).result?.serverInfo?.name === "onemory", "an AI tool can connect to it");
  send({ method: "notifications/initialized" });
  send({ id: 2, method: "tools/call", params: { name: "recall", arguments: { query: "Where is the spare key of the workshop?" } } });
  check(JSON.stringify((await answer(2)).result).includes("blue toolbox"), "and finds the same memory");
  await stop(bridge);

  await stop(server);
  check(!existsSync(join(data, "server.json")), "it stops cleanly");

  // The window itself: it has to stay open. What it shows is for a person to look at.
  const program = /<key>CFBundleExecutable<\/key>\s*<string>([^<]+)</.exec(readFileSync(join(app, "Contents", "Info.plist"), "utf8"))?.[1];
  check(program, "the app names its program");
  const window = start(join(app, "Contents", "MacOS", program), []);
  await sleep(8000);
  check(window.exitCode === null && !window.signalCode, "the app opens and stays open");
  await stop(window);
}

let failed = false;
try { await main(); } catch (e) { failed = true; console.error(`FAILED  ${e.message}`); }
for (const child of running) child.kill("SIGKILL");
// Onemory may have been started by the app or the bridge, and then it is not ours to wait for.
try { process.kill(JSON.parse(readFileSync(join(data, "server.json"), "utf8")).pid, "SIGTERM"); await sleep(2000); } catch { /* none left */ }
rmSync(home, { recursive: true, force: true });
process.exit(failed ? 1 : 0);
