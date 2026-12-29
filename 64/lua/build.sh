#!/bin/bash
# builds lua-<version>.zip from the official source release. run: bash build.sh
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common.sh"
V=5.4.9
SUM=2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6
T=$(mktemp -d); cd "$T"
fetch lua.tar.gz $SUM https://www.lua.org/ftp/lua-$V.tar.gz \
    http://archive.ubuntu.com/ubuntu/pool/universe/l/lua5.4/lua5.4_$V.orig.tar.gz
tar xzf lua.tar.gz
cd */src
make -s posix CC=musl-gcc MYCFLAGS=-fPIE >/dev/null
link lua lua.o liblua.a
link luac luac.o liblua.a
S=$T/stage; L=$S/usr/share/licenses/lua
mkdir -p $S/bin $L
cp lua luac $S/bin/
{ echo "Lua $V"; echo; cat "$HERE/LICENSE"; echo; echo "----- musl, the C library built into these programs -----"; echo; cat "$HERE/LICENSE.musl"; } > $L/LICENSE
cp "$HERE/INFO" $L/INFO
pack lua $V $S MIT "" "Lua, a small and fast scripting language."
rm -rf "$T"
