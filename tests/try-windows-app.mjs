// Presses what a person presses in the app's own window on Windows, through the debugging port that WebView2 opens
// when try-windows.ps1 asks for it. What came of it in the files of the tools is for try-windows.ps1 to see.
//
//   onemory-node.exe try-windows-app.mjs <port> first     up to its settings, which stay on the screen
//   onemory-node.exe try-windows-app.mjs <port> memory    opens the dashboard
//   onemory-node.exe try-windows-app.mjs <port> shows     waits until the dashboard is on the screen, with words in it
const [port, part] = process.argv.slice(2);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function check(ok, what) {
  if (!ok) throw new Error(what);
  console.log(`ok  ${what}`);
}

/** The app's own page, or the dashboard, which has none of the app's commands. */
async function page(address = /tauri\.localhost/) {
  for (let n = 0; n < 120; n++) {
    try {
      const pages = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
      const found = pages.find((p) => p.type === "page" && address.test(p.url));
      if (found) return found;
    } catch { /* not yet */ }
    await sleep(500);
  }
  throw new Error("the app's window did not open");
}

async function connect({ webSocketDebuggerUrl }) {
  const socket = new WebSocket(webSocketDebuggerUrl);
  await new Promise((done, failed) => { socket.onopen = done; socket.onerror = () => failed(new Error("the window does not answer")); });
  const waiting = new Map();
  let last = 0;
  socket.onmessage = ({ data }) => { const message = JSON.parse(data); waiting.get(message.id)?.(message); };
  return async (expression) => {
    const id = ++last;
    const answer = new Promise((done) => waiting.set(id, done));
    socket.send(JSON.stringify({ id, method: "Runtime.evaluate", params: { expression, awaitPromise: true, returnByValue: true } }));
    const { result } = await answer;
    if (result.exceptionDetails) throw new Error(`${expression}: ${JSON.stringify(result.exceptionDetails.exception?.value ?? result.exceptionDetails.text)}`);
    return result.result.value;
  };
}

try {
  if (part === "shows") {
    const run = await connect(await page(/^http:\/\/127\.0\.0\.1:\d+\//));
    let words = "";
    for (let n = 0; n < 60 && words.length < 80; n++, await sleep(250)) words = await run("document.visibilityState === 'visible' ? document.body.innerText.trim() : ''").catch(() => "");
    check(words.length >= 80, `the dashboard shows ${JSON.stringify(words.slice(0, 60))}`);
    process.exit(0);
  }
  const run = await connect(await page());
  const invoke = (command, args = {}) => run(`window.__TAURI_INTERNALS__.invoke(${JSON.stringify(command)}, ${JSON.stringify(args)})`);
  if (part === "memory") {
    await invoke("open_memory");
    process.exit(0);
  }
  let words = "";
  for (let n = 0; n < 40 && !words; n++, await sleep(250)) words = await run("document.body.innerText.trim()");
  check(words.includes("Onemory") || words.length > 40, "the window has words in it");
  check((await invoke("home_state")).started === false, "it is the first start");
  check((await invoke("start_memory")).phase === "running", "the button starts the memory");
  for (const tool of ["claude-desktop", "claude-code", "cursor", "codex"]) {
    await invoke("connect_local_tool", { tool });
    const { state } = (await invoke("list_tools")).find((t) => t.id === tool);
    check(state === "connected", `${tool} is connected`);
  }
  await invoke("save_tool_sessions", { tool: "claude-code", on: true });
  check((await invoke("list_tools")).find((t) => t.id === "claude-code").sessions === true, "Claude Code saves its sessions");
  check((await invoke("set_open_at_login", { on: true })) === true, "it is set to open at login");
  await run(`location.hash = "settings"; location.reload()`).catch(() => {});
  let settings = "";
  for (let n = 0; n < 40 && !/Explorer|Esplora/.test(settings); n++, await sleep(250)) settings = await run("document.body.innerText").catch(() => "");
  check(/File Explorer|Esplora file/.test(settings) && !/Finder|menu bar/.test(settings), "its settings use the words of Windows");
  process.exit(0);
} catch (e) {
  console.log(`FAILED  ${e.message}`);
  process.exit(1);
}
