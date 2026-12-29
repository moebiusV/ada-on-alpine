#!/bin/sh -e
# usage: run.sh ABUILD-TREE [BASE-COMMIT]
# Tests ABUILD-TREE (alpine/abuild git checkout) in an alpine:edge container:
# its own test suite, the compiler flag test, and the comparison with BASE.
# The tree is copied; nothing in it is changed.  CPUSET limits the container.
here=$(cd "$(dirname "$0")" && pwd)
tree=${1:?usage: run.sh ABUILD-TREE [BASE-COMMIT]}
base=${2:-origin/master}
mkdir -p "${WORKDIR:=$here/tmp}"
w=$(mktemp -d "$WORKDIR/run.XXXXXX")
mkdir "$w/tmp"
cp -a "$tree" "$w/src"
git -C "$tree" show "$base:functions.sh.in" >"$w/old.sh"
cp "$tree/functions.sh.in" "$w/new.sh"
cp "$here/judge.sh" "$here/dump.sh" "$here/compiler-flags-test.patch" "$here/hare-d.sh" "$w/"
cat >"$w/go.sh" <<'END'
apk add -q git build-base openssl openssl-dev zlib-dev pkgconf scdoc kyua atf fakeroot libcap-getcap libcap-setcap musl-utils lzip patch tar
adduser -D build
chown -R build /w
su build -c 'set -e; : >/w/diffs; : >/w/count; sh -e /w/judge.sh
cd /w/src; export TMPDIR=/w/tmp; make -s clean; make -s; make check
git -c safe.directory=/w/src apply /w/compiler-flags-test.patch
make -s tests/Kyuafile Kyuafile; kyua test tests/abuild_test:abuild_compiler_flags'
rc=$?
sh /w/hare-d.sh /w/src/functions.sh || rc=1
chown -R "$OWNER" /w
exit $rc
END
rc=0
docker run --rm ${CPUSET:+--cpuset-cpus "$CPUSET"} -e TMPDIR=/w/tmp -e OWNER="$(id -u):$(id -g)" \
	-v "$w:/w" alpine:edge sh /w/go.sh || rc=$?
# the only accepted differences from BASE: these are now taken from the environment
other=$(awk '!($2 ~ /^env/ && $3 ~ /^(DFLAGS|GOFLAGS|BUILD|HOST)/)' "$w/diffs")
echo "comparison: $(wc -l <"$w/count") cases, $(printf '%s' "$other" | grep -c .) unexpected differences"
[ -z "$other" ] || { printf '%s\n' "$other" | head; rc=1; }
[ -s "$w/count" ] || rc=1
rm -rf "$w"
exit $rc
