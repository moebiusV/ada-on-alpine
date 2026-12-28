. "$1"
for v in CFLAGS CXXFLAGS LDFLAGS RUSTFLAGS GOFLAGS DFLAGS DC BUILDCFLAGS BUILDCXXFLAGS BUILDLDFLAGS HOSTCFLAGS HOSTCXXFLAGS HOSTLDFLAGS; do
	eval "set=\${$v+y} val=\${$v-}"
	[ -n "$set" ] || { echo "$v <unset>"; continue; }
	space=; case $val in " "*|*" ") space="<space>" ;; esac
	echo "$v $(printf '%s\n' $val | grep -v '^--sysroot' | sort | tr '\n' ' ')$space"
done
