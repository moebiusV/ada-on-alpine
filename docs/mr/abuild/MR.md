> Note: This file records the original 2026-12-19 `default-$CARCH.conf` draft
> carried by `testing/abuild/`. Active `!594` has since expanded into a single
> commit covering C, C++, Go, Rust, and D (`functions.sh, abuild: fix
> cross-compilation flags and targets`), setting per-arch flags directly in
> `functions.sh.in` without `default-$CARCH.conf`.

Title: functions.sh: read default-$CARCH.conf for the target arch

A cross build gets the default flags of the build machine, not of the
target.  With the x86_64 package:

    $ CHOST=aarch64 sh -c '. /usr/share/abuild/functions.sh; echo $CFLAGS $LDFLAGS'
    ... -fno-plt ... -Wl,-z,pack-relative-relocs

main/abuild appends these to default.conf according to the CARCH abuild
itself is built on.  Of the 81 build/target pairs of our nine architectures,
48 get the wrong flags.  -fno-plt is meant for x86_64 only and gives larger
code on aarch64, loongarch64, ppc64le and riscv64.  A riscv64 cross build
log in alpine/aports#15652 shows both stray flags.

This makes readconfig() source `$sharedir/default-$CARCH.conf`, if there is
one, once CARCH is known, and documents it in abuild.conf(5).  With the aport
change below, all 81 pairs get the target's flags.

The main/abuild follow-up, in package(), replacing the two `case "$CARCH"`
blocks:

```sh
local a d="$pkgdir"/usr/share/abuild
for a in aarch64 loongarch64 ppc64le x86 x86_64; do
	cat > "$d/default-$a.conf" <<-EOF
	export RUSTFLAGS="\${RUSTFLAGS-} -Clink-arg=-Wl,-z,pack-relative-relocs"
	export LDFLAGS="\$LDFLAGS -Wl,-z,pack-relative-relocs"
	EOF
done
cat >> "$d/default-x86_64.conf" <<-EOF
export CFLAGS="\$CFLAGS -fno-plt"
export CXXFLAGS="\$CXXFLAGS -fno-plt"
EOF
```

Appending the target defaults after abuild.conf and the environment also
ensures custom CFLAGS in abuild.conf do not drop them, and keeps target-only
flags out of BUILDCFLAGS and BUILDLDFLAGS.

`make check`: 113/113 on x86_64, including the new
funcs_check_arch_defconfig.
