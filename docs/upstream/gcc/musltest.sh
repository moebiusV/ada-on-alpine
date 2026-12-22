#!/bin/sh
# Behaviour of trunk.v2 patches 1 and 2 on 32-bit musl (i586 Alpine): build
# trunk with patch 1 and run the time and socket tests, then add patch 2,
# rebuild the Ada runtime and run them again.  Run on the host: ./musltest.sh
# The tree and logs stay in the container gccmusl-dev under /build.
set -e
here=$(cd "$(dirname "$0")" && pwd)
sha=$(sed -n 's/^base-commit: //p' "$here/trunk.v2/0000-cover-letter.patch")
[ -n "$sha" ]
n=gccmusl-dev
if ! docker ps -a --format '{{.Names}}' | grep -qx "$n"; then
	docker run -d --name "$n" --cpuset-cpus 0-4,6-10 i386/alpine:edge sleep infinity
	docker exec "$n" mkdir -p /series /build /tests
	for p in "$here"/trunk.v2/000[12]*.patch; do docker cp "$p" "$n":/series/; done
	docker cp "$here/../../bugs/gnat-32bit-musl-time64-mismatch/t_all.adb" "$n":/tests/
	docker cp "$here/../../bugs/gnat-32bit-musl-time64-mismatch/t64c.adb" "$n":/tests/
fi
docker start "$n" >/dev/null
docker exec -d -e sha="$sha" "$n" linux32 sh -c '
	(
	set -e
	apk add -q build-base gcc-gnat gmp-dev mpfr-dev mpc1-dev zlib-dev flex bison \
		texinfo gawk curl linux-headers
	cd /build
	if [ ! -d src ]; then
		curl -sfL -o src.tar.gz https://github.com/gcc-mirror/gcc/archive/$sha.tar.gz
		rm -rf src.new; mkdir src.new
		tar -xzf src.tar.gz -C src.new --strip-components=1
		(cd src.new && cat /series/0001-*.patch | patch -p1 -F0)
		mv src.new src
	fi
	mkdir -p obj; cd obj
	[ -f Makefile ] || ../src/configure --build=i586-alpine-linux-musl \
		--prefix=/build/inst --enable-languages=c,ada --disable-bootstrap \
		--disable-multilib --disable-libsanitizer --disable-nls

	check() {
		make -j6 && make install >/dev/null
		rm -rf /build/run-$1; mkdir /build/run-$1; cd /build/run-$1
		cp /tests/*.adb /build/src/gcc/testsuite/gnat.dg/time64_1.adb .
		for t in time64_1 t64c t_all; do
			PATH=/build/inst/bin:$PATH gnatmake -q $t.adb -bargs -static -largs -static
			rc=0; timeout 60 ./$t > $t.out 2>&1 || rc=$?
			echo "RESULT $1 $t rc=$rc fail=$(grep -c ^FAIL $t.out || true)"
			grep -E "^FAIL" $t.out || true
		done
		cd /build/obj
	}

	if [ ! -f /build/p1.ok ]; then check p1; touch /build/p1.ok; fi
	if [ ! -f /build/p2.applied ]; then
		(cd ../src && cat /series/0002-*.patch | patch -p1 -F0)
		touch /build/p2.applied
	fi
	rm -rf /build/obj/gcc/ada/rts /build/obj/gcc/stamp-gnatlib-rts \
		/build/obj/i586-alpine-linux-musl/libada
	check p2
	) > /build/log.txt 2>&1
	echo $? > /build/exit
'
