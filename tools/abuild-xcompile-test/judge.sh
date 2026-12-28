# today = unpatched script + the flags main/abuild appends for the machine abuild runs on
relr=-Wl,-z,pack-relative-relocs
all="aarch64 armhf armv7 loongarch64 ppc64le riscv64 s390x x86 x86_64"
rungs="none default sys sys+ user user+ repo repo+ env env+"
mkdir -p /w/tmp/r && cd /w/tmp/r && git init -q .
vars="CFLAGS CXXFLAGS LDFLAGS RUSTFLAGS GOFLAGS DFLAGS"
setup() { # rung defconf-arch(today only)
	cp /w/src/default.conf def; : >sys; : >user; : >.abuild; E=
	set_to() { for v in $vars; do echo "$v=$1"; done; }
	case $2 in default) set_to X >>def ;; esac
	case $1 in ?*) case $1 in aarch64|loongarch64|x86*|ppc64le) printf 'export RUSTFLAGS="${RUSTFLAGS-} -Clink-arg=%s"\nexport LDFLAGS="$LDFLAGS %s"\n' $relr $relr >>def ;; esac
		case $1 in x86_64) printf 'export CFLAGS="$CFLAGS -fno-plt"\nexport CXXFLAGS="$CXXFLAGS -fno-plt"\n' >>def ;; esac ;; esac
	case $2 in
	sys) set_to X >sys ;; sys+) for v in $vars; do echo "$v=\"\$$v X\""; done >sys ;;
	user) set_to X >user ;; user+) for v in $vars; do echo "$v=\"\$$v X\""; done >user ;;
	repo) set_to X >.abuild ;; repo+) for v in $vars; do echo "$v=\"\$$v X\""; done >.abuild ;;
	env) E="$(for v in $vars; do echo "$v=X"; done)" ;;
	env+) E="$(for v in $vars; do echo "$v=X"; done; for v in CFLAGS CXXFLAGS LDFLAGS; do echo "BUILD$v=B"; done)" ;;
	esac
}
run() { env -i HOME=/h PATH=$PATH APORTSDIR=$PWD CBUILD=$2 CHOST=$3 CBUILDROOT=/sr ABUILD_DEFCONF=$PWD/def ABUILD_CONF=$PWD/sys ABUILD_USERCONF=$PWD/user $E sh -e /w/dump.sh $1; }
for r in $rungs; do
	for a in $all; do setup $a $r; run /w/old.sh $a $a >today.$r.$a; done
	setup "" $r
	for b in $all; do for h in $all; do
		run /w/new.sh $b $h >new
		# right answer: target flags as on a native $h today, build flags as on a native $b today
		{ grep -v -e '^BUILD' -e '^HOST' today.$r.$h; grep '^BUILD' today.$r.$b
		  if [ $b = $h ]; then grep '^HOST' today.$r.$b; else grep '^BUILD' today.$r.$b | sed 's/^BUILD/HOST/'; fi; } >want
		kind=cross; [ $b != $h ] || kind=native
		# today's script may leave a stray space; the new one must not
		sed -i 's/ *<space>$//' want
		# cross builds always name the sysroot in RUSTFLAGS, which dump.sh drops
		[ $kind = native ] || sed -i 's/^RUSTFLAGS <unset>$/RUSTFLAGS /' want
		sed -n "s/^\([A-Z]*\) .*<space>\$/space $kind $r \1 $b $h/p" new >>/w/diffs
		while read -r v val; do
			val=${val% <space>}; [ "$val" != "<space>" ] || val=
			w=$(sed -n "s/^$v *//p" want); [ "$w" = "${val}" ] || [ "$w" = "$val " ] || [ "$(echo $w)" = "$(echo $val)" ] || echo "$kind $r $v $b $h today=[$(echo $w)] new=[$(echo $val)]"
		done <new >>/w/diffs
		echo >>/w/count
	done; done
done
