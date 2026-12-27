![onemory, written with one blue string on yellow. One memory for every AI tool you use, kept on your own computer.](banner.png)

# Onemory releases

Downloads for Onemory, one memory for every AI tool you use. Tell one tool something once, and the others know it too.
It is kept in a file on your own computer, and it needs no account and no internet.

**[Download](https://github.com/me-sayanghosh/onemory-releases/releases/latest)** ·
[Guide](GUIDE.md) ·
[onemory.pages.dev](https://onemory.pages.dev)

## Install

| Your computer | File |
|---|---|
| Mac with Apple silicon (M1 or newer), macOS 13.5 or later | [Onemory.dmg](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory.dmg) |
| Mac with an Intel processor, macOS 13.5 or later | [Onemory-Intel.dmg](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory-Intel.dmg) |
| Windows 10 or 11, 64-bit | [Onemory-Windows.exe](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory-Windows.exe) |
| Ubuntu 22.04 or later, Debian 12 or later, 64-bit | [Onemory-Linux.deb](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory-Linux.deb) |
| Fedora and other Linux from 2022 or later, 64-bit, as one file that needs no installing | [Onemory-Linux.AppImage](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory-Linux.AppImage) |

The files for Windows and Linux are made for processors by Intel and AMD.

macOS and Windows stop Onemory the first time, because it has no certificate that Apple or Microsoft knows. Those cost
money every year. If you would like to be sure that the file is the one published here,
[check it](#check-a-download) first.

### On a Mac

**About This Mac** in the Apple menu says which processor yours has.

1. Open the file, drag Onemory onto Applications, and open it from there.
2. macOS stops it. Close that message, open **System Settings, Privacy & Security**, scroll down to Onemory and click
   **Open Anyway**. You are asked once for every version you download.

### On Windows

1. Open `Onemory-Windows.exe`. If your browser asks whether to keep the file, keep it.
2. Windows stops it. Click **More info**, then **Run anyway**.
3. Go through the installer. It installs Onemory for your account only, so it needs no administrator. Then open Onemory
   from the Start menu.

### On Linux

On Ubuntu and Debian, open a terminal in the folder with the file and install it. Then open Onemory from your
applications:

```sh
sudo apt install ./Onemory-Linux.deb
```

The AppImage needs no installing. Move it to a folder where it can stay, open a terminal there, allow it to run, and
start it:

```sh
chmod +x Onemory-Linux.AppImage
./Onemory-Linux.AppImage
```

## Check a download

Each release lists the SHA-256 of its files in [`SHA256SUMS`](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/SHA256SUMS).
Put that file beside your download, and open a terminal in the same folder.

On a Mac:

```sh
shasum -a 256 --ignore-missing -c SHA256SUMS
```

On Linux:

```sh
sha256sum --ignore-missing -c SHA256SUMS
```

Either should say `OK` after the name of your file. On Windows, in PowerShell:

```powershell
Get-FileHash Onemory-Windows.exe
```

Compare the hash with the line for that file in `SHA256SUMS`. Capital and small letters mean the same.

This shows that the file arrived whole and is the one on the release page. It does not replace a signature.

## Not there yet

- **ARM processors under Windows and Linux.** There is no file for them.
- **Updates by themselves.** "Check for updates" tells you about a new version and opens this page.
- **Phones, ChatGPT and claude.ai.** They cannot reach your computer. For those there is
  ["Use it everywhere"](GUIDE.md#use-it-everywhere), a second copy in your own Cloudflare account.

## Something is off?

Look at [the end of the guide](GUIDE.md#when-something-is-off), then please
[open an issue](https://github.com/me-sayanghosh/onemory-releases/issues).

This repository holds only the downloads; the source is elsewhere.

## Where it comes from

Onemory is built from [Second Brain](https://github.com/rahilp/second-brain-cloudflare) by Rahil Pirani and its
contributors, under the MIT License. It is a separate product, and they do not make, check or support it. Please do not
report problems with Onemory to them. The [license](LICENSE) names both.
