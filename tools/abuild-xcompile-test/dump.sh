. "$1"
for v in CFLAGS CXXFLAGS LDFLAGS RUSTFLAGS GOFLAGS DFLAGS BUILDCFLAGS BUILDCXXFLAGS BUILDLDFLAGS HOSTCFLAGS HOSTCXXFLAGS HOSTLDFLAGS; do eval "val=\${$v-}"; echo "$v $(printf '%s\n' $val | grep -v '^--sysroot' | sort | tr '\n' ' ')"; done
