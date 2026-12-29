# What HAREFLAGS, DC and DFLAGS come out as, for all 81 CBUILD/CHOST pairs,
# without and then with a D runtime for ldc in the sysroot.  Runs as root in a
# container: it creates /etc/ldc and /sr.  usage: hare-d.sh FUNCTIONS.SH
fn=$1
all="aarch64 armhf armv7 loongarch64 ppc64le riscv64 s390x x86 x86_64"
mkdir -p /etc/ldc/ldc2.conf /sr/usr/lib /tmp/hd && cd /tmp/hd && git init -q . || exit 1
: >conf
q() { # CBUILD CHOST [VAR=VALUE...]
	b=$1 h=$2; shift 2
	env -i HOME=/h PATH=$PATH APORTSDIR=$PWD CBUILD=$b CHOST=$h CBUILDROOT=/sr \
		ABUILD_DEFCONF=$PWD/conf ABUILD_CONF=$PWD/conf ABUILD_USERCONF=$PWD/conf "$@" \
		sh -c '. "$0"; echo "${HAREFLAGS-unset}|${DC-unset}|${DFLAGS:-unset}|$CHOST|$CC"' "$fn"
}
n=0 bad=0
check() { # label want got
	n=$((n+1)); [ "$2" = "$3" ] || { bad=$((bad+1)); echo "$1: want [$2] got [$3]"; }
}
for rt in no yes; do
	[ $rt = no ] || : >/sr/usr/lib/libdruntime-ldc.a
	for b in $all; do for h in $all; do
		IFS='|' read -r hare dc dflags chost cc <<-END
		$(q $b $h)
		END
		want=unset
		[ $b = $h ] || case $h in aarch64|riscv64|x86_64) want="-a $h" ;; esac
		check "hare $b->$h" "$want" "$hare"
		check "DC $b->$h runtime=$rt" unset "$dc"
		want=unset
		[ $b = $h ] || [ $rt = no ] || want="-mtriple=$chost -gcc=$cc"
		check "DFLAGS $b->$h runtime=$rt" "$want" "$dflags"
	done; done
done
IFS='|' read -r hare rest <<-END
$(q x86_64 aarch64 HAREFLAGS=-R)
END
check "HAREFLAGS=-R keeps -R and prepends -a" "-a aarch64 -R" "$hare"
IFS='|' read -r hare rest <<-END
$(q x86_64 aarch64 HAREFLAGS="-a x86_64 -R")
END
check "HAREFLAGS with explicit -a is honored" "-a x86_64 -R" "$hare"
echo "hare and d: $n checks, $bad failed"
[ $bad = 0 ]
