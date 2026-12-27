![onemory, written with one blue string on yellow. One memory for every AI tool you use, kept on your own computer.](banner.png)

# Onemory releases

Downloads for Onemory, one memory for every AI tool you use. Tell one tool something once, and the others know it too.
It is kept in a file on your own computer, and it needs no account and no internet.

**[Download](https://github.com/me-sayanghosh/onemory-releases/releases/latest)** ·
[Guide](GUIDE.md)

If the download page is empty, the first version is not out yet.

## Install

You need a Mac with macOS 13.5 or later. **About This Mac** in the Apple menu says which processor yours has.

1. For Apple silicon (M1 or newer), download [Onemory.dmg](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory.dmg).
   For an Intel processor, download
   [Onemory-Intel.dmg](https://github.com/me-sayanghosh/onemory-releases/releases/latest/download/Onemory-Intel.dmg).
   Open the file.
2. Drag Onemory onto Applications, and open it from there.
3. macOS stops it the first time. Close that message, open **System Settings, Privacy & Security**, scroll down to
   Onemory and click **Open Anyway**.

macOS does that because Apple has not checked the app: a check needs a developer account that costs money every year.
You are asked once for every version you download. If you would like to be sure that the file is the one published here,
check it first.

## Check a download

Each release lists the SHA-256 of its files in `SHA256SUMS`. With it beside your download:

```sh
shasum -a 256 --ignore-missing -c SHA256SUMS
```

It should say `OK` after the name of your file. This shows that the file arrived whole and is the one on the release page. It does not
replace a signature from Apple.

## Not there yet

- **Windows and Linux.** There is no download for them.
- **A test on an Intel Mac.** The Intel app has only been tried on a Mac with Apple silicon, which translates it.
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
