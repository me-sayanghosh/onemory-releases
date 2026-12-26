# Onemory guide

- [The first start](#the-first-start)
- [Connect your tools](#connect-your-tools)
- [What to say](#what-to-say)
- [Projects](#projects)
- [Undo, history and the trash](#undo-history-and-the-trash)
- [Save a copy, and bring it back](#save-a-copy-and-bring-it-back)
- [What works without a language model](#what-works-without-a-language-model)
- [Use it everywhere](#use-it-everywhere)
- [Where your data is](#where-your-data-is)
- [Remove it completely](#remove-it-completely)
- [When something is off](#when-something-is-off)

## The first start

Install Onemory [as the front page says](README.md#install), open it from Applications and click **Start my memory**.
There is no account to make and no password to choose: this makes your memory, an empty file on your Mac.

Onemory then lives in the menu bar. Closing its window does not stop it, because your tools need it. Its menu has:

- **Open my memory**: the page where you read, search, add and change memories yourself.
- **Connect your tools…**: see below.
- **Settings…**: whether Onemory opens at login, the language, and the folder your memory is in.
- **Check for updates…**: asks GitHub for the newest version, and only when you click it.
- **Quit Onemory**: your tools have no memory until it is open again.

## Connect your tools

Choose **Connect your tools…** in the menu, and click **Connect** beside a tool. Onemory adds one entry called `onemory`
to the tool's settings, keeps a copy of the file as it was, and leaves your other entries alone. If the tool was open
meanwhile, quit it and open it again.

| Tool | Where the entry goes | Can save sessions |
|---|---|---|
| Claude Code | `~/.claude.json` | yes |
| Claude Desktop | `~/Library/Application Support/Claude/claude_desktop_config.json` | no |
| Codex | `~/.codex/config.toml` | yes |
| Cursor | `~/.cursor/mcp.json` | yes |
| Devin | its `mcp_config.json` | yes |
| OpenCode | `~/.config/opencode/opencode.json` | yes |

**Save sessions by itself** is a choice of its own. With it, the tool begins each session with what you remember about the
project, and at the end saves the last few messages. Things that look like passwords or keys are taken out first, but
that catches common forms only, so leave it off where you work with secrets.

**Any other tool on this Mac** that speaks MCP, such as Gemini CLI or VS Code, can be connected by hand. Under **Any
other tool** the window copies what it needs: the address, usually `http://127.0.0.1:4277/mcp`, and the key, which goes in
as a bearer token. For a tool that starts a program instead, copy the command. The key opens your whole memory. Paste it
into the tool's settings and nowhere else.

To see whether it works, ask the tool: "What do you remember about me?" An empty memory is a good answer on the first
day.

## What to say

In your own words. These are examples, not commands.

| You want to | Say |
|---|---|
| keep something | "Remember that the invoices app uses Postgres, because we need row locks." |
| find it again, in any tool | "Why did we pick Postgres for the invoices app?" |
| keep a task | "Remind me on Friday to send the contract to Ana." |
| see what is open | "What is due, and what did I promise?" |
| change something | "We moved the launch to 12 March. Update that." |
| keep it out | "Off the record: ..." |
| take something back | "Undo that." |
| let it go | "Forget what I said about the old flat." |

Onemory finds by meaning, so other words than the ones you used will do. It reads English best.

A reminder comes up when you or a tool next ask what is due.

Do not give it passwords, keys, card numbers or identity numbers. Tools are told not to save them, but they can make
mistakes, and everything in your memory can be read by every tool you connect.

## Projects

A project is a place for memories about one thing: a client, a trip, a product. Make one under **Projects** in your
memory, or say "Save that under invoices". A tool that knows the project searches there first, so that two clients do
not get mixed up. A memory can be in several, and one that is in none is still found.

If you already use a tag for the same thing, add it to the project as an alias; nothing is rewritten. An archived project
leaves the lists, and its memories stay.

## Undo, history and the trash

- **Undo.** Say "undo that" to the tool, or click **Undo** right after a change in your memory.
- **History.** Open a memory to see what it said before each change, and put an older text back. The last 20 changes are
  kept.
- **Trash.** Whatever is forgotten goes there first, also when a tool did it. Open **Settings, Trash** in your memory and
  click **Restore**. After 14 days it is removed for good. A tool cannot empty the trash.

Both numbers can be changed under **Settings, History and trash**.

## Save a copy, and bring it back

Under **Settings** in your memory:

- **Back up as JSON** saves everything Onemory can read again. **Restore from backup** adds it to a memory, also on
  another computer.
- **Export as Markdown** saves text for you to read.

Neither has the history of your memories or the trash. For a copy with everything, quit Onemory and copy its
[folder](#where-your-data-is). None of these is encrypted, so keep them where you would keep a diary.

## What works without a language model

Saving and finding work fully: a small model for search comes with the app and runs on your Mac. There is no language
model in it. So a question in your own memory page brings back the memories themselves and not a written answer, labels
are made by simple rules, and summaries and insights stay off. Your AI tools are language models already, and write their
answers from what they find.

You can add one with [Ollama](https://ollama.com/download), a free app that runs language models on your Mac. Download a
model in Ollama, then open the settings of your memory page and, under "On this computer", turn on "Use a language model". It
is off until you do. It then answers questions in words, picks better labels, and writes summaries and insights. Onemory
only offers models that run on your Mac. Ollama's cloud models are left out, because your memories would leave it.

## Use it everywhere

ChatGPT, claude.ai and phones cannot reach a file on your Mac. For them you can put a second copy online, in a Cloudflare
account of your own. You do not need this for the tools on your computer.

Choose **Use it everywhere** in the Onemory window, then **Set up an online copy**, and follow the steps. You sign in to
Cloudflare in your browser and choose a password for the copy. When it is ready, **Links and password** shows its address
and how to connect each service.

Before you do, know that:

- **Your memories then also lie on Cloudflare's computers**, and its AI models read them to sort and find them. The
  account is yours; no one who makes Onemory can see into it.
- Cloudflare has a free plan with daily limits. What you use beyond it, on a paid plan, Cloudflare charges to you.
- It starts empty. **Copy my memories** sends everything on this Mac to it, and you can do that again later. The two are
  not kept in sync, and what is saved online does not come back to your Mac.
- Anyone with the address and the password can read it. Use a long password that you use nowhere else.

## Where your data is

| Folder | What is in it |
|---|---|
| `~/Library/Application Support/Onemory` | your memory (`memory.db`), its key (`token`) and logs |
| `~/Library/Application Support/dev.onemory.desktop` | the app's own settings, the programs that save sessions, and copies of your tools' settings from before a change |
| `~/.config/onemory` | address and key for saving sessions, if you turned that on |
| `~/.cache/onemory` | sessions that wait to be saved |
| `~/Library/Logs/Onemory` | the app's log |

Only programs on your Mac can reach Onemory, and only with the key. It sends nothing out by itself. But when an AI tool
looks something up, what it finds becomes part of your conversation, and goes wherever that tool sends conversations.

The files are not encrypted by Onemory. Turn on FileVault in **System Settings, Privacy & Security** if someone else could
get hold of your Mac.

## Remove it completely

1. If you want to keep your memories, [back them up](#save-a-copy-and-bring-it-back).
2. In **Connect your tools…**, disconnect each one. That takes Onemory out of their settings again.
3. In **Settings…**, turn off **Open at login**. Then quit Onemory from the menu bar.
4. Move Onemory from Applications to the Trash.
5. In Finder, choose **Go, Go to Folder…** and move each of the folders [above](#where-your-data-is) to the Trash.
   **The first one is your memory.** Once the Trash is empty it is gone.

If you made an online copy, it is still there. Delete it in your
[Cloudflare dashboard](https://dash.cloudflare.com): the Worker, its D1 database, its Vectorize index and its KV
namespace, all with onemory in the name. The password that the app kept for it is in **Keychain Access** under
`dev.onemory.desktop`.

## When something is off

**macOS says it cannot check Onemory.** That is expected; see [Install](README.md#install), step 3. If it says the app is
damaged, delete it, download it again and [check the file](README.md#check-a-download).

**A tool does not know Onemory.** Look for the Onemory icon in the menu bar, and open the app if it is not there. Then
quit the tool and open it again, since most read their settings only at the start. Then look in **Connect your tools…**.

**Connecting asks you to move the app.** It is still running from the downloaded file. Drag it onto Applications, open it
from there and connect again.

**Onemory says the settings of a tool cannot be changed.** The file has comments or a mistake in it. Onemory leaves such a
file alone. Repair it, or copy the entry under **Any other tool** and add it by hand.

**A tool says 401 or "unauthorized".** Its key is an old one. Disconnect the tool and connect it again.

**The tool is connected but never uses it.** Say it once: "Look in Onemory." If that works, add a line to the tool's own
instructions: "Use Onemory as your memory: recall at the start, and remember what will matter later."

**It finds the wrong memory.** Ask with a few more words, and name the project. If an old memory is no longer true, say
so, and the tool will correct it.

**Your memory does not start.** Click **Try again**, then restart the Mac. If that does not help, the logs may say why:
`~/Library/Application Support/Onemory/logs/onemory.log` and `~/Library/Logs/Onemory`.

Still off? [Open an issue](https://github.com/me-sayanghosh/onemory-releases/issues). Say which version of Onemory, macOS
and the tool you have. Issues are public: leave out your key, your memories and anything private.
