// Uses a built Onemory the way a person would, with a memory of its own that is deleted afterwards. It is run
// by the Node.js inside the app, so nothing else has to be installed:
//
//   macOS:                  Onemory.app/Contents/MacOS/onemory-node try-app.mjs Onemory.app [version]
//   Linux, installed:       /usr/bin/onemory-node try-app.mjs / [version]
//   Linux, from AppImage:   squashfs-root/usr/bin/onemory-node try-app.mjs squashfs-root [version]
//                           (Onemory-Linux.AppImage --appimage-extract makes squashfs-root)
//   Windows:                "%LOCALAPPDATA%\Onemory\onemory-node.exe" try-app.mjs "%LOCALAPPDATA%\Onemory" [version]
//
// Windows gives the app the person's real folder for its settings, whatever we say, and runs only one Onemory at a
// time: there, quit Onemory first. The memory is one of its own there too.
// On Linux it needs a screen and a D-Bus session, which can be Xvfb and dbus-run-session.
// packaging/release.sh runs it before a release, and tests/try-app.mjs in onemory-releases is the same file, run on
// a clean computer after one. Change both together.
import { spawn, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, symlinkSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join, resolve } from "node:path";

const app = resolve(process.argv[2] ?? "Onemory.app");
const wanted = process.argv[3];
const home = mkdtempSync(join(tmpdir(), "onemory-try-"));
const windows = process.platform === "win32";
// A name such as people have, since on Windows it is part of every path.
const data = join(home, windows ? "Zo\u00eb Smith's data" : "data");
// The real HOME, and with it the person's own memory and settings, stays out of reach.
const env = { PATH: "/usr/bin:/bin", HOME: home, CFFIXED_USER_HOME: home, TMPDIR: process.env.TMPDIR ?? "/tmp", ONEMORY_DATA: data };
for (const name of ["DISPLAY", "XAUTHORITY", "WAYLAND_DISPLAY", "XDG_RUNTIME_DIR", "DBUS_SESSION_BUS_ADDRESS"]) {
  if (process.env[name]) env[name] = process.env[name];
}
if (windows) {
  // Without these, programs of Windows itself do not start.
  for (const name of ["SystemRoot", "SystemDrive", "windir", "ComSpec", "PATHEXT", "ProgramData", "ProgramFiles", "ProgramFiles(x86)", "TEMP", "TMP"]) {
    if (process.env[name]) env[name] = process.env[name];
  }
  const system = join(process.env.SystemRoot, "System32");
  env.PATH = `${system};${join(system, "WindowsPowerShell", "v1.0")}`;
  env.USERPROFILE = home;
  env.APPDATA = join(home, "AppData", "Roaming");
  env.LOCALAPPDATA = join(home, "AppData", "Local");
  mkdirSync(env.APPDATA, { recursive: true });
  mkdirSync(env.LOCALAPPDATA, { recursive: true });
}
const running = new Set();
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function check(ok, what) {
  if (!ok) throw new Error(what);
  console.log(`ok  ${what}`);
}

/** Where things are in this app: the engine's folder, and the program a person starts. */
function layout() {
  if (windows) return { engine: join(app, "engine"), program: join(app, "onemory-desktop.exe") };
  if (process.platform === "linux") {
    // What the menu of the desktop starts. An AppImage starts itself with AppRun, which finds its libraries.
    const entry = readFileSync(join(app, "usr", "share", "applications", "Onemory.desktop"), "utf8");
    const program = /^Exec=(\S+)/m.exec(entry)?.[1];
    const start = join(app, "AppRun");
    return { engine: join(app, "usr", "lib", "Onemory", "engine"), program: program && (existsSync(start) ? start : join(app, "usr", "bin", program)) };
  }
  const contents = join(app, "Contents");
  const program = /<key>CFBundleExecutable<\/key>\s*<string>([^<]+)</.exec(readFileSync(join(contents, "Info.plist"), "utf8"))?.[1];
  return { engine: join(contents, "Resources", "engine"), program: program && join(contents, "MacOS", program) };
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
  // Windows can only end a program, not ask it to. Ours are asked by closing their input, as the app does.
  if (windows) child.stdin.end();
  else child.kill("SIGTERM");
  await until("the program stops when asked", 20, () => child.exitCode !== null || child.signalCode);
}

/** Whether only the person, the administrators and Windows itself may read `file`. */
function isPrivate(file) {
  if (!windows) return (statSync(file).mode & 0o077) === 0;
  const { stdout } = spawnSync("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", "(Get-Acl -LiteralPath $env:FILE).Sddl"], {
    env: { ...env, FILE: file }, encoding: "utf8", windowsHide: true,
  });
  // Everyone, all users, whoever has signed in, guests, and everybody at this screen or over the network.
  return /D:.*\(A;/.test(stdout) && !/;;;(WD|BU|AU|BG|IU|NU)\)/.test(stdout);
}

/** Claude Desktop, when Windows keeps it in a package of its own. A link stands in for what Windows does then. */
async function tryFromPackage(engine) {
  const inside = join(env.LOCALAPPDATA, "Packages", "Try_1", "LocalCache", "Roaming");
  mkdirSync(inside, { recursive: true });
  symlinkSync(data, join(inside, basename(data)), "junction");
  const bridge = start(process.execPath, [join(engine, "mcp-stdio.mjs")]);
  bridge.stdin.write(`${JSON.stringify({ jsonrpc: "2.0", id: 1, method: "initialize", params: { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "try-app", version: "1" } } })}\n`);
  await until("Onemory is started for a tool", 60, () => bridge.text.includes('"serverInfo"') || bridge.exitCode !== null);
  check(bridge.text.includes('"serverInfo"'), "a tool that Windows keeps apart gets Onemory started outside");
  await stop(bridge);
  const { pid } = JSON.parse(readFileSync(join(data, "server.json"), "utf8"));
  process.kill(pid, 0);
  check(true, "and it stays when the tool closes");
  process.kill(pid);
  await until("it ends", 20, () => { try { process.kill(pid, 0); return false; } catch { return true; } });
}

async function main() {
  const { engine, program } = layout();
  const server = start(process.execPath, [join(engine, "onemory.mjs"), "--port", "0", "--data", data, ...(windows ? ["--exit-with-parent"] : [])]);
  const line = await until("Onemory starts", 60, () => {
    if (server.exitCode !== null) throw new Error(`Onemory ended at once: ${server.errors}`);
    return /^\{.*\}$/m.exec(server.text)?.[0];
  });
  const { url, version } = JSON.parse(line);
  check(/^http:\/\/127\.0\.0\.1:\d+$/.test(url), "it starts, and only this computer can reach it");
  check(!wanted || version === wanted, `its version is ${version}`);

  const token = readFileSync(join(data, "token"), "utf8").trim();
  check(isPrivate(join(data, "token")), "nobody else can read its token");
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
  if (windows) await tryFromPackage(engine);

  // The window itself: it has to stay open. What it shows is for a person to look at.
  check(program, "the app names its program");
  const window = start(program, []);
  await sleep(8000);
  check(window.exitCode === null && !window.signalCode, "the app opens and stays open");
  // A window does not listen to its input.
  if (windows) window.kill();
  else await stop(window);
}

let failed = false;
try { await main(); } catch (e) { failed = true; console.error(`FAILED  ${e.message}`); }
for (const child of running) child.kill("SIGKILL");
// Onemory may have been started by the app or the bridge, and then it is not ours to wait for.
try { process.kill(JSON.parse(readFileSync(join(data, "server.json"), "utf8")).pid, "SIGTERM"); await sleep(2000); } catch { /* none left */ }
rmSync(home, { recursive: true, force: true, maxRetries: 10, retryDelay: 300 });
process.exit(failed ? 1 : 0);
