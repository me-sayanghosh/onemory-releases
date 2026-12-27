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

Install Onemory [as the front page says](README.md#install), open it and click **Start my memory**.
There is no account to make and no password to choose: this makes your memory, an empty file on your computer.

Closing the window of Onemory does not stop it, because your tools need it. Its icon and its menu stay

- on a Mac, in the menu bar at the top,
- on Windows, beside the clock, perhaps behind the small arrow there,
- on Linux, in the tray, where your desktop has one. Some desktops, such as GNOME on Debian, have none. Open Onemory again
  to get its window back. The **Memory** menu at the top of that window has the same entries.

The menu has:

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
| Claude Desktop | on a Mac `~/Library/Application Support/Claude/claude_desktop_config.json`, on Windows its `claude_desktop_config.json` | no |
| Codex | `~/.codex/config.toml` | yes |
| Cursor | `~/.cursor/mcp.json` | yes |
| Devin | its `mcp_config.json` | yes |
| OpenCode | `~/.config/opencode/opencode.json` | yes |

`~` is your own user folder. On Windows that is `%USERPROFILE%`, usually `C:\Users\` and your name.

**Save sessions by itself** is a choice of its own. With it, the tool begins each session with what you remember about the
project, and at the end saves the last few messages. Things that look like passwords or keys are taken out first, but
that catches common forms only, so leave it off where you work with secrets.

**Any other tool on this computer** that speaks MCP, such as Gemini CLI or VS Code, can be connected by hand. Under **Any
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

Saving and finding work fully: a small model for search comes with the app and runs on your computer. There is no language
model in it. So a question in your own memory page brings back the memories themselves and not a written answer, labels
are made by simple rules, and summaries and insights stay off. Your AI tools are language models already, and write their
answers from what they find.

You can add one with [Ollama](https://ollama.com/download), a free app that runs language models on your computer. Download a
model in Ollama, then open the settings of your memory page and, under "On this computer", turn on "Use a language model". It
is off until you do. It then answers questions in words, picks better labels, and writes summaries and insights. Onemory
only offers models that run on your computer. Ollama's cloud models are left out, because your memories would leave it.

## Use it everywhere

ChatGPT, claude.ai and phones cannot reach a file on your computer. For them you can put a second copy online, in a Cloudflare
account of your own. You do not need this for the tools on your computer.

Choose **Use it everywhere** in the Onemory window, then **Set up an online copy**, and follow the steps. You sign in to
Cloudflare in your browser and choose a password for the copy. When it is ready, **Links and password** shows its address
and how to connect each service. The app keeps the password in the password store of your system. On Linux that is GNOME
Keyring or KDE Wallet, and one of them has to be there.

Before you do, know that:

- **Your memories then also lie on Cloudflare's computers**, and its AI models read them to sort and find them. The
  account is yours; no one who makes Onemory can see into it.
- Cloudflare has a free plan with daily limits. What you use beyond it, on a paid plan, Cloudflare charges to you.
- It starts empty. **Copy my memories** sends everything on this computer to it, and you can do that again later. The two are
  not kept in sync, and what is saved online does not come back to your computer.
- Anyone with the address and the password can read it. Use a long password that you use nowhere else.

## Where your data is

This is your memory (`memory.db`), its key (`token`) and logs:

| System | Folder |
|---|---|
| Mac | `~/Library/Application Support/Onemory` |
| Windows | `%APPDATA%\Onemory` |
| Linux | `~/.local/share/onemory` |

These are smaller:

| What is in it | Mac | Windows | Linux |
|---|---|---|---|
| the app's own settings, the programs that save sessions, and copies of your tools' settings from before a change | `~/Library/Application Support/dev.onemory.desktop` | `%APPDATA%\dev.onemory.desktop`, `%LOCALAPPDATA%\dev.onemory.desktop` | `~/.config/dev.onemory.desktop`, `~/.local/share/dev.onemory.desktop` |
| address and key for saving sessions, if you turned that on | `~/.config/onemory` | `%USERPROFILE%\.config\onemory` | `~/.config/onemory` |
| sessions that wait to be saved | `~/.cache/onemory` | `%USERPROFILE%\.cache\onemory` | `~/.cache/onemory` |
| the app's log | `~/Library/Logs/Onemory` | `%LOCALAPPDATA%\Onemory\logs` | `~/.local/state/onemory/logs` |

Only programs on your computer can reach Onemory, and only with the key. It sends nothing out by itself. But when an AI tool
looks something up, what it finds becomes part of your conversation, and goes wherever that tool sends conversations.

The files are not encrypted by Onemory. If someone else could get hold of your computer, encrypt its disk: with FileVault
on a Mac, BitLocker or device encryption on Windows, and LUKS on Linux.

## Remove it completely

1. If you want to keep your memories, [back them up](#save-a-copy-and-bring-it-back).
2. In **Connect your tools…**, disconnect each one. That takes Onemory out of their settings again.
3. In **Settings…**, turn off **Open at login**. Then choose **Quit Onemory** in its menu.
4. Remove the app.
   - Mac: move Onemory from Applications to the Trash.
   - Windows: open **Settings, Apps, Installed apps**, find Onemory and choose **Uninstall**.
   - Linux: run `sudo apt remove onemory`, or delete the AppImage.
5. Delete the folders [above](#where-your-data-is). **The first one is your memory.** Once the trash is empty it is gone.
   To get to them, choose **Go, Go to Folder…** in Finder, or type the address into File Explorer, or show hidden files in
   the file manager of Linux.

If you made an online copy, it is still there. Delete it in your
[Cloudflare dashboard](https://dash.cloudflare.com): the Worker, its D1 database, its Vectorize index and its KV
namespace, all with onemory in the name. The password that the app kept for it is under `dev.onemory.desktop` in
**Keychain Access** on a Mac, in **Credential Manager** on Windows, and in the password store of your desktop on Linux.

## When something is off

**macOS says it cannot check Onemory.** That is expected; see [On a Mac](README.md#on-a-mac), step 2. If it says the app is
damaged, delete it, download it again and [check the file](README.md#check-a-download).

**Windows says it protected your PC.** That is expected; see [On Windows](README.md#on-windows), step 2.

**Onemory says that it could not open its window.** Restart the computer and open Onemory again. Your memories are safe.

**Windows blocks Onemory and offers no way to run it.** Smart App Control is on. It lets no unsigned app run and knows no
exception for one app. Turning it off lowers the protection of the whole computer, so think twice about it for Onemory.

**The AppImage says that FUSE is missing, or does not open.** On Ubuntu and Debian, install the `.deb` file. Elsewhere,
install `fuse3` with the package manager of your system, or start it without:
`APPIMAGE_EXTRACT_AND_RUN=1 ./Onemory-Linux.AppImage`.

**On Linux the online copy finds no place for its password, though a keyring is there.** Open the keyring's own app, such
as **Passwords and Keys**, and make sure that one keyring is set as the default.

**A tool does not know Onemory.** Look for the Onemory icon (see [the first start](#the-first-start)), and open the app if
it is not there. Then
quit the tool and open it again, since most read their settings only at the start. Then look in **Connect your tools…**.

**On a Mac, connecting asks you to move the app.** It is still running from the downloaded file. Drag it onto Applications, open it
from there and connect again.

**Onemory says the settings of a tool cannot be changed.** The file has comments or a mistake in it. Onemory leaves such a
file alone. Repair it, or copy the entry under **Any other tool** and add it by hand.

**A tool says 401 or "unauthorized".** Its key is an old one. Disconnect the tool and connect it again.

**The tool is connected but never uses it.** Say it once: "Look in Onemory." If that works, add a line to the tool's own
instructions: "Use Onemory as your memory: recall at the start, and remember what will matter later."

**It finds the wrong memory.** Ask with a few more words, and name the project. If an old memory is no longer true, say
so, and the tool will correct it.

**Your memory does not start.** Click **Try again**, then restart the computer. If that does not help, the logs may say why:
`logs/onemory.log` in the folder of your memory, and the app's log. [Where your data is](#where-your-data-is) lists both.

Still off? [Open an issue](https://github.com/me-sayanghosh/onemory-releases/issues). Say which version of Onemory, of
your system and of the tool you have. Issues are public: leave out your key, your memories and anything private.
