#!/bin/bash
# Tries out the two Linux files of a release on a machine with Debian or Ubuntu: installs the package, uses the app,
# quits and kills it, removes it, and does the same with the AppImage. Elsewhere only the AppImage is tried. It has no screen to look at, so it brings one:
# Xvfb with a window manager and a D-Bus session.
#
# usage: try-linux.sh <folder with Onemory-Linux.deb and Onemory-Linux.AppImage> [version]
#
# It prints a line for each check, "ok" or "FAILED", and ends with 1 when one of them failed. Pictures of the windows
# are put into the folder that SHOTS names, or ./shots. It installs and removes packages with sudo, so run it on a
# machine that is made for tests. try-app.mjs has to lie beside it or in the folder above. The app gets a home folder
# of its own, which is deleted afterwards.
set -u

here=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C.UTF-8
failed=0
ok() { echo "ok  $*"; }
bad() { echo "FAILED  $*"; failed=1; }
check() { local what=$1; shift; if "$@" >/dev/null 2>&1; then ok "$what"; else bad "$what"; fi; }
until_true() { local end=$((SECONDS + $1)); shift; until "$@" >/dev/null 2>&1; do [ $SECONDS -lt $end ] || return 1; sleep 0.3; done; }

if [ "${1:-}" != --inside ]; then
    [ $# -ge 1 ] || { sed -n 's/^# usage: /usage: /p' "$0" >&2; exit 2; }
    files=$(cd "$1" && pwd) || exit 2
    version=${2:-}
    try_app=$here/try-app.mjs
    [ -f "$try_app" ] || try_app=$here/../try-app.mjs
    for file in "$files/Onemory-Linux.deb" "$files/Onemory-Linux.AppImage" "$try_app"; do
        [ -f "$file" ] || { echo "FAILED  $file is missing"; exit 1; }
    done
    shots=${SHOTS:-shots}; mkdir -p "$shots"; shots=$(cd "$shots" && pwd)
    lacking() { for tool in xvfb-run xauth openbox xdotool import convert xprop dbus-run-session curl pgrep; do command -v $tool >/dev/null || echo $tool; done; }
    if [ -n "$(lacking)" ] && command -v apt-get >/dev/null; then
        sudo apt-get update -q >/dev/null
        sudo apt-get install -y -q --no-install-recommends xvfb xauth openbox xdotool imagemagick x11-utils dbus curl procps >/dev/null
    fi
    [ -z "$(lacking)" ] || { echo "FAILED  this test needs:" $(lacking); exit 1; }
    export files version try_app shots
    # The programs of a desktop have a lot to say about a machine that is none.
    exec dbus-run-session -- xvfb-run -a -s "-screen 0 1280x900x24" "$0" --inside 2>/dev/null
fi

# From here on there is a screen.
work=$(mktemp -d)
the_app='(^|/)onemory-desktop( |$)'
home=$work/home
openbox >/dev/null 2>&1 &
manager=$!
finish() {
    pkill -9 -f "$the_app" 2>/dev/null
    kill "$manager" 2>/dev/null
    rm -rf "$work"
}
trap finish EXIT

data() { echo "$home/.local/share/onemory"; }
fresh_home() { rm -rf "$home"; mkdir -p "$home"; }
# Only what a desktop gives a program, and a home folder with nothing in it.
clean() { env -i PATH=/usr/local/bin:/usr/bin:/bin LANG=C.UTF-8 HOME="$home" DISPLAY="$DISPLAY" XAUTHORITY="${XAUTHORITY:-}" DBUS_SESSION_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS" "$@"; }
windows() { xdotool search --onlyvisible --name '^Onemory$' 2>/dev/null; }
has_window() { [ -n "$(windows)" ]; }
no_window() { ! has_window; }
address() { sed -n 's/.*"url":"\([^"]*\)".*/\1/p' "$(data)/server.json" 2>/dev/null; }
healthy() { [ -n "$(address)" ] && curl -fsS -m 3 "$(address)/health" | grep -q '"mode":"local"'; }
engines() { pgrep -f 'onemory-node .*onemory\.mjs' | wc -l; }
no_engine() { [ "$(engines)" -eq 0 ]; }
shot() { sleep 3; import -window root "$shots/$1.png" 2>/dev/null; }
# A window that shows nothing has one colour, or a few.
drawn() { [ "$(identify -format %k "$shots/$1.png" 2>/dev/null || echo 0)" -gt 40 ]; }
# The mark behind "Home" is there for a person who is signed in, and not on the page that asks for the access token.
signed_in() {
    n=$(convert "$shots/$1.png" -depth 8 -format %c histogram:info:- | sed -n 's/^ *\([0-9]*\):.*#FFF3CF.*/\1/p' | head -1)
    [ "${n:-0}" -gt 3000 ]
}
start() { clean "$@" >"$work/app.log" 2>&1 & }
# Not by the number of what was started: an AppImage that unpacks itself starts the app as a program of its own.
no_app() { ! pgrep -f "$the_app"; }
end_app() { pkill "$1" -f "$the_app"; }

use() { # <name> <command...>
    local name=$1; shift
    fresh_home
    start "$@"
    if until_true 60 has_window; then ok "$name: a window opens"; else bad "$name: a window opens"; tail -20 "$work/app.log"; return; fi
    shot "$name-1-welcome"; check "$name: it shows something" drawn "$name-1-welcome"
    check "$name: nothing is kept before the person says so" test ! -e "$(data)"

    # The only button there.
    xdotool mousemove --window "$(windows | tail -1)" 150 567 click 1
    check "$name: its button starts the memory" until_true 60 healthy
    shot "$name-2-tools"
    end_app -TERM; check "$name: it ends when the system asks" until_true 15 no_app
    check "$name: and its engine with it" until_true 15 no_engine

    start "$@"
    check "$name: the memory starts with the app" until_true 60 healthy
    check "$name: its window opens" until_true 30 has_window
    check "$name: only its owner can open the data folder" test "$(stat -c %a "$(data)" 2>/dev/null)" = 700
    shot "$name-3-memory"; check "$name: it shows the dashboard and asks for no token" signed_in "$name-3-memory"

    clean timeout 30 "$@" >/dev/null 2>&1; local second=$?
    check "$name: a second start hands over to the first and ends" test "$second" -eq 0
    check "$name: there is still one window and one engine" test "$(windows | wc -l)-$(engines)" = 1-1

    # No icon in the panel here, as on GNOME: the window closed, the memory goes on, and a new start shows it again.
    xdotool search --onlyvisible --name '^Onemory$' windowclose 2>/dev/null
    until_true 10 no_window; sleep 1
    check "$name: closing the window leaves the memory on" healthy
    clean timeout 30 "$@" >/dev/null 2>&1
    check "$name: opening it again brings the window back" until_true 20 has_window

    end_app -KILL
    check "$name: a crash of the app takes the engine with it" until_true 20 no_engine
    until_true 10 no_window

    start "$@"
    check "$name: it starts again after a crash" until_true 60 healthy
    until_true 30 has_window; sleep 2
    xdotool search --onlyvisible --name '^Onemory$' windowactivate --sync windowfocus key ctrl+q 2>/dev/null
    check "$name: Quit in the menu ends the app" until_true 20 no_app
    check "$name: and the engine, which closes its files" until_true 10 no_engine
    check "$name: nothing is left that says it runs" test ! -e "$(data)/server.json"
    until_true 5 no_app || end_app -KILL
}

echo "== The package"
if ! command -v apt-get >/dev/null; then echo "    this system has no use for a deb"
elif sudo apt-get install -y -q "$files/Onemory-Linux.deb" >"$work/apt.log" 2>&1; then ok "it installs, with what it needs"; else bad "it installs"; tail -20 "$work/apt.log"; fi
if [ -x /usr/bin/onemory-node ]; then
    [ -z "$version" ] || check "its version is $version" test "$(dpkg-query -W -f '${Version}' onemory)" = "$version"
    program=/usr/bin/$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' /usr/share/applications/Onemory.desktop)
    check "the menu has it" test -x "$program"
    if ldd "$program" /usr/bin/onemory-node | grep "not found"; then bad "no library is missing"; else ok "no library is missing"; fi
    if /usr/bin/onemory-node "$try_app" / $version 2>&1; then ok "try-app.mjs is content"; else bad "try-app.mjs is content"; fi
    use deb "$program"
    check "it can be removed" sudo apt-get purge -y -q onemory
    check "nothing of the program is left" test ! -e /usr/lib/Onemory -a ! -e "$program"
    check "the memories are still there" test -s "$(data)/memory.db"
fi

echo "== The AppImage"
image=$work/Onemory-Linux.AppImage
cp "$files/Onemory-Linux.AppImage" "$image" && chmod +x "$image"
(cd "$work" && "$image" --appimage-extract >/dev/null 2>&1)
root=$work/squashfs-root
if [ -x "$root/usr/bin/onemory-node" ]; then ok "it can be unpacked"; else bad "it can be unpacked"; fi
if "$root/usr/bin/onemory-node" "$try_app" "$root" $version 2>&1; then ok "try-app.mjs is content"; else bad "try-app.mjs is content"; fi
rm -rf "$root"
# A machine without FUSE cannot mount it, and then it is told to unpack itself.
if (fresh_home; clean timeout 20 "$image" --appimage-mount >"$work/mount" 2>&1 & sleep 3; grep -q '^/' "$work/mount"); then
    ok "it can be mounted here"; use appimage "$image"
else
    echo "    there is no FUSE here, so it unpacks itself"; use appimage env APPIMAGE_EXTRACT_AND_RUN=1 "$image"
fi

# What it tells other programs has to be there when the app is not.
runtime=$home/.local/share/dev.onemory.desktop/runtime
hello='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"try","version":"1"}}}'
answer=$( (echo "$hello"; sleep 15) | clean "$runtime/bin/onemory-node" "$runtime/engine/mcp-stdio.mjs" 2>/dev/null | head -1)
case "$answer" in *'"onemory"'*) ok "an AI tool can start the memory while the app is closed" ;; *) bad "an AI tool can start the memory while the app is closed" ;; esac
pkill -f "$runtime/engine/onemory.mjs" 2>/dev/null

[ $failed -eq 0 ] && echo "ok  everything works" || echo "FAILED  see above"
exit $failed
