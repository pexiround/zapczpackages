# shared by the build.sh files. needs ubuntu with: build-essential musl-tools curl python3
set -e
export SOURCE_DATE_EPOCH=0
M=/usr/lib/x86_64-linux-musl

# fetch <file> <sha256> <url>... : the first url that gives a file with that hash wins
fetch() {
    local out=$1 sum=$2 u; shift 2
    for u in "$@"; do
        if curl -sSfL -o "$out" "$u" && echo "$sum  $out" | sha256sum -c --quiet; then return 0; fi
    done
    echo "could not get $out with sha256 $sum" >&2
    return 1
}

# link <out> <objects>... : a static program with musl and nothing else (no gcc runtime code)
link() {
    local out=$1; shift
    gcc -nostdlib -static-pie -s -Wl,--build-id=none -o "$out" $M/rcrt1.o $M/crti.o "$@" $M/libc.a $M/crtn.o
}

# pack <name> <version> <stage folder> <licence> <depends> <description> : the zip and its line in ../packages.txt
pack() {
    python3 -I - "$@" "$HERE" <<'PY'
import hashlib, os, sys, zipfile
name, ver, stage, licence, deps, desc, here = sys.argv[1:8]
out = os.path.join(here, "%s-%s.zip" % (name, ver))
paths = sorted(os.path.relpath(os.path.join(d, f), stage) for d, _, fs in os.walk(stage) for f in fs)
with zipfile.ZipFile(out, "w") as z:
    for p in paths:
        i = zipfile.ZipInfo(p, (1980, 1, 1, 0, 0, 0))
        i.compress_type, i.external_attr = zipfile.ZIP_DEFLATED, 0o100644 << 16
        z.writestr(i, open(os.path.join(stage, p), "rb").read(), compresslevel=9)
data = open(out, "rb").read()
index = os.path.join(here, "..", "packages.txt")
lines = open(index).read().splitlines() if os.path.exists(index) else ["# ZapczOS V5 packages", "# name|version|bytes|sha256|depends|licence|description"]
line = "|".join([name, ver, str(len(data)), hashlib.sha256(data).hexdigest(), deps, licence, desc])
old = [k for k, l in enumerate(lines) if l.startswith(name + "|")]
if old: lines[old[0]] = line
else: lines.append(line)
open(index, "w", newline="\n").write("\n".join(lines) + "\n")
print(out, len(data), "bytes")
PY
}
