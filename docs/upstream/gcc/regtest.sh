#!/bin/sh
# What GCC asks of a submission: bootstrap on x86_64-linux-gnu (Debian sid)
# and run the Ada testsuites, with the series applied.  Run on the host from
# this directory: ./regtest.sh trunk|gcc-16
# The tree and logs stay in the container gccreg-<series>-dev under /build.
# Rerunning resumes with make; the source is unpacked and patched only once.
set -e
s=$1
here=$(cd "$(dirname "$0")" && pwd)
sha=$(sed -n 's/^base-commit: //p' "$here/$s/0000-cover-letter.patch")
[ -n "$sha" ]
n=gccreg-$s-dev
if ! docker ps -a --format '{{.Names}}' | grep -qx "$n"; then
	docker run -d --name "$n" --cpuset-cpus 0-4,6-10 debian:sid sleep infinity
	docker exec "$n" mkdir -p /series /build
	for p in "$here/$s"/000[1-9]*.patch; do docker cp "$p" "$n":/series/; done
fi
docker start "$n" >/dev/null
docker exec -d -e sha="$sha" "$n" sh -c '
	(
	set -e
	apt-get update -qq
	DEBIAN_FRONTEND=noninteractive apt-get install -qq -y build-essential gnat \
		libgmp-dev libmpfr-dev libmpc-dev zlib1g-dev flex bison texinfo \
		dejagnu curl gawk gnat-14 g++-14
	cd /build
	if [ ! -d src ]; then
		curl -sfL -o src.tar.gz https://github.com/gcc-mirror/gcc/archive/$sha.tar.gz
		rm -rf src.new; mkdir src.new
		tar -xzf src.tar.gz -C src.new --strip-components=1
		for p in /series/*.patch; do (cd src.new && patch -p1 -F0 < "$p"); done
		mv src.new src
	fi
	mkdir -p obj; cd obj
	# sid: the default gnat (14) is older than the default gcc; use a matching pair
	[ -f Makefile ] || CC=gcc-14 CXX=g++-14 ../src/configure --enable-languages=c,ada --disable-multilib
	make -j6
	make -k -j6 check-ada || true
	grep -E "^(FAIL|XPASS|ERROR|# of)" gcc/testsuite/gnat/gnat.sum gcc/testsuite/ada/acats/acats.sum > /build/result.txt || true
	) > /build/log.txt 2>&1
	echo $? > /build/exit
'
