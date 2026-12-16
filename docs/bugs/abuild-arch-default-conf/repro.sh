#!/bin/sh
# Show that the per-architecture default flags follow the architecture of the abuild
# PACKAGE, not the one being built for.  Needs docker and network; run anywhere.
docker run --rm alpine:edge sh -c '
apk update -q; apk add -q abuild >/dev/null 2>&1; apk list -I abuild
echo "--- x86_64 package, default.conf:"; grep -n "fno-plt\|pack-relative" /usr/share/abuild/default.conf
for a in aarch64 armv7 x86_64; do
  printf "CHOST=%s -> " $a
  (unset CFLAGS CXXFLAGS LDFLAGS; ABUILD_CONF=/dev/null ABUILD_USERCONF=/dev/null CHOST=$a \
    sh -c ". /usr/share/abuild/functions.sh; echo \"CFLAGS=[\$CFLAGS] LDFLAGS=[\$LDFLAGS]\"")
done
for a in aarch64 armv7; do
  mkdir -p /r/$a && apk add -q --root /r/$a --initdb --no-scripts --no-cache --arch $a --allow-untrusted \
    -X https://dl-cdn.alpinelinux.org/alpine/edge/main abuild >/dev/null 2>&1
  echo "--- $a package, default.conf:"; grep -c "fno-plt\|pack-relative" /r/$a/usr/share/abuild/default.conf
done'
