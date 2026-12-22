#!/usr/bin/env bash
# The abuild-fetch lock race: file the issue, then push the fix and open its
# merge request.  At each step: go, view, edit, skip or quit.
#
#   ./push-mr.sh            guided
#   ./push-mr.sh --check    pre-flight only; files and pushes nothing
#   ./push-mr.sh --show     print both texts and the commit (no network)
#
# Safe to run again: what is done is remembered in *.url.  The API token is
# made over your ssh key, lasts a day at most, and is revoked on exit.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TREE=$HOME/claude/ada-scratch/abuild-lockfix
GITLAB=git@gitlab.alpinelinux.org
API=https://gitlab.alpinelinux.org/api/v4
PROJECT=projects/alpine%2Fabuild
BRANCH=abuild-fetch-lock-race
BASE=d1842c4da1a428055a9eccdc9fa6a8b46d223f61
SHA=6cf9c9a9014727831554f896748d50e9e76b2d72

# ================================ texts (edit freely) ============================

TITLE_issue='abuild-fetch: two fetches of the same file can run at once'

read -r -d '' DESC_issue <<'END_ISSUE' || true
`abuild-fetch` can let a second download start while one is already running,
both writing the same `.part` file.  It shows up as an occasional failure of
`abuild_fetch_locking`, here in a merge request that does not touch
`abuild-fetch` (a retry passed):
https://gitlab.alpinelinux.org/moebius/abuild/-/jobs/2677000

    stderr:
    stamp3 should not exist here

**Reproduce**

On Alpine edge, after `make`, run the unchanged test in a loop with its CPU
kept busy (`taskset` is in util-linux-misc):

    for i in 1 2; do taskset 1 sh -c 'while :; do :; done' & done
    while taskset 1 kyua test -k tests/Kyuafile \
        abuild_fetch_test:abuild_fetch_locking; do :; done
    kill %1 %2

It failed 3 times in 23 runs on one occasion and 3 times in 5 on another,
with the same message as the CI job and `foo.lock` among the files left.

**Cause**

At the end of `fetch()`:

    release_lock(lockfd);
    /* sleep for a millisecond */
    nanosleep(&ts, NULL);
    if (status == 0 || try_lock(lockfd))
        unlink(lockfile);

1. A holds the lock, B has the lock file open and waits for it.
2. A fails, releases the lock and sleeps 1 ms.
3. B does not get to run within that millisecond.  A takes the lock back
   and unlinks the file.
4. B gets its lock, on a file that no longer has a name.
5. C creates a new lock file, locks it at once and downloads next to B.

**A second problem, on NFS**

With two NFS clients sharing distfiles, a file that one has just downloaded
is often downloaded again by the other: its earlier lookup, which found
nothing, is still cached when it gets the lock.
END_ISSUE

TITLE_mr='abuild-fetch: do not download the same file twice'

read -r -d '' DESC_mr <<'END_MR' || true
Two fetches of the same file can download it at once, both writing the same
`.part` file.  This is what makes `abuild_fetch_locking` fail now and then:

    stderr:
    stamp3 should not exist here

To reproduce, run the unchanged test with its CPU kept busy:

    for i in 1 2; do taskset 1 sh -c 'while :; do :; done' & done
    while taskset 1 kyua test -k tests/Kyuafile \
        abuild_fetch_test:abuild_fetch_locking; do :; done

The old code failed 3 times in 23 runs, and 3 times in 5 on a busier
machine.  With this it passed 100 out of 100.

A waiter that does not take the lock within 1 ms of its release gets a lock
on a file that has already been unlinked.  The first commit unlinks the lock
file only when the download succeeded.  After a failure it stays, with the
group of the destination directory and mode 0660.  The new test case for a
delayed waiter fails every time with the old code.

The second commit is for distfiles shared over NFS, where a client could
still have a failed lookup cached after getting the lock, and downloaded a
file another client had just finished.  It reads the directory first.

Two NFS clients fetching 300 files, three processes each, with a fake curl
that fails 40% of the time.  "twice" is two downloads of a file at once,
"again" a download of a file already there, "hung" a fetch killed after 120 s.
Counts are twice / again / hung, one run each:

| server | before | after |
|---|---|---|
| Linux, NFSv3 | 0 / 50 / 0 | 0 / 0 / 0 |
| Linux, NFSv4.2 | 1 / 49 / 0 | 0 / 0 / 0 |
| FreeBSD 15.0, v3 and v4.2 | 0 / 0 / 0 | 0 / 0 / 0 |
| OpenBSD 8.0, v3 | 2 / 35 / 0 | 0 / 0 / 2 |
| NetBSD 11.0, v3 | 4 / 2 / 6 | 0 / 0 / 0, again 0 / 0 / 1 |
| illumos (OpenIndiana), v3 | 1 / 12 / 0 | 0 / 0 / 0 |
| illumos (OpenIndiana), v4.0 | 39 / 25 / 0 | 0 / 0 / 0 |

The NetBSD server had the clients' names in /etc/hosts; without them its
lockd fails and fetches hang with either version.

Holding the waiter with `kill -STOP` across two clients of the Linux server,
the old code downloaded twice 5 times out of 5 over NFSv4.2, the new one never.

`make check`: 114/114 on x86_64.
END_MR

# ================================== procedure ====================================
die() { echo "push-mr: $*" >&2; exit 1; }
ask() { local a; read -r -p "$1 " a || die "no answer; stopping"; printf '%s' "$a"; }
var() { local v=$1_$2; printf '%s' "${!v}"; }

# A text you edit is kept in STEP.message.md (title, blank line, text) and from
# then on replaces the one in this script.  Delete the file to go back.
title() {
	if [ -f "$HERE/$1.message.md" ]; then head -n1 "$HERE/$1.message.md"
	else var TITLE "$1"; fi
}
description() {
	local d
	if [ -f "$HERE/$1.message.md" ]; then d=$(tail -n +3 "$HERE/$1.message.md")
	else d=$(var DESC "$1"); fi
	if [ "$1" = mr ] && [ -f "$HERE/issue.url" ]; then
		d="$d"$'\n\n'"Closes $(cat "$HERE/issue.url")"
	fi
	printf '%s' "$d"
}
edit_message() {
	local f=$HERE/$1.message.md
	[ -f "$f" ] || printf '%s\n\n%s\n' "$(var TITLE "$1")" "$(var DESC "$1")" > "$f"
	${VISUAL:-${EDITOR:-nano}} "$f"
}
show_step() {
	printf '\n################ %s -> alpine/abuild\n' "$1"
	[ "$1" != mr ] || git -C "$TREE" log --format='commit: %h %an <%ae>  %s' "$BASE..$SHA"
	printf '\nTitle: %s\n\n%s\n\n' "$(title "$1")" "$(description "$1")"
}

TOKEN=
api() {	# METHOD path [curl arguments]; the token never appears in ps or a file
	local m=$1 p=$2; shift 2
	curl -sS -K <(printf 'header = "PRIVATE-TOKEN: %s"\n' "$TOKEN") -X "$m" "$API/$p" "$@"
}
field() {
	python3 -I -c 'import json,sys
v = json.load(sys.stdin).get(sys.argv[1])
print("" if v is None else v)' "$1"
}
get_token() {
	TOKEN=$(ssh -o BatchMode=yes "$GITLAB" personal_access_token push-mr api 1 2>&1 |
		sed -n 's/.*Token: *\([^ ]*\).*/\1/p' | head -n1)
	[ -n "$TOKEN" ] || die "could not get a token over ssh"
	trap drop_token EXIT
}
drop_token() {
	api DELETE personal_access_tokens/self >/dev/null 2>&1 ||
		echo "note: token push-mr not revoked; it expires within a day"
}

file_issue() {
	local r url
	description issue > "$HERE/issue.description.md"
	r=$(api POST "$PROJECT/issues" --data-urlencode "title=$(title issue)" \
		--data-urlencode "description@$HERE/issue.description.md")
	url=$(printf '%s' "$r" | field web_url)
	[ -n "$url" ] || die "GitLab refused the issue: $r"
	echo "$url" > "$HERE/issue.url"
	echo "== $url"
}

push_mr() {
	local d log url r
	d=$(description mr)
	printf '%s\n' "$d" > "$HERE/mr.description.md"
	log=$HERE/mr.push.log
	git -C "$TREE" push \
		-o merge_request.create \
		-o merge_request.target=master \
		-o merge_request.target_project=alpine/abuild \
		-o "merge_request.title=$(title mr)" \
		-o "merge_request.description=${d//$'\n'/\\n}" \
		fork "$BRANCH:$BRANCH" 2>&1 | tee "$log"
	url=$(grep -o 'https://gitlab\.alpinelinux\.org/[^ ]*/merge_requests/[0-9][0-9]*' "$log" | head -n1 || true)
	[ -n "$url" ] || die "pushed, but no MR number in the output (see $log).
Open the MR in the web page; its text is in $HERE/mr.description.md."
	echo "$url" > "$HERE/mr.url"
	# set the text again with real newlines, and let committers amend the branch
	r=$(api PUT "$PROJECT/merge_requests/${url##*/}" \
		--data-urlencode "description@$HERE/mr.description.md" \
		--data allow_collaboration=true)
	[ -n "$(printf '%s' "$r" | field iid)" ] ||
		echo "note: could not tidy the MR ($r); check its text and 'Allow commits from members'"
	echo "== $url"
}

guided() {	# issue|mr
	local a what
	if [ -f "$HERE/$1.url" ]; then echo "$1: already done: $(cat "$HERE/$1.url")"; return; fi
	if [ "$1" = issue ]; then what="[f]ile the issue"; else what="[p]ush and open the MR, [v]iew the patches"; fi
	while :; do
		show_step "$1"
		a=$(ask "$what, [e]dit message, [s]kip, [q]uit?")
		case $1$a in
			issuef) file_issue; return;;
			mrp) push_mr; return;;
			mrv) cat "$HERE"/000*.patch | less;;
			issuee|mre) edit_message "$1";;
			issues|mrs) return;;
			issueq|mrq) exit 0;;
		esac
	done
}

if [ "${1:-}" = --show ]; then show_step issue; show_step mr; exit 0; fi

echo "== checking ssh"
ssh -o BatchMode=yes -T "$GITLAB" || die "ssh to gitlab.alpinelinux.org failed"
git -C "$TREE" ls-remote fork >/dev/null 2>&1 || die "the fork moebius/abuild is not reachable"
echo "== checking the branch against the verified commit and the patch here"
[ "$(git -C "$TREE" rev-parse "$BRANCH")" = "$SHA" ] || die "$BRANCH is no longer at $SHA"
[ "$(git -C "$TREE" log -p --reverse "$BASE..$SHA" | git patch-id --stable | cut -d' ' -f1)" = \
  "$(cat "$HERE"/000*.patch | git patch-id --stable | cut -d' ' -f1)" ] ||
	die "$BRANCH no longer matches the patches"
git -C "$TREE" fetch -q origin master
r=$(git -C "$TREE" diff --name-only "$BASE" origin/master -- abuild-fetch.c tests/abuild_fetch_test)
[ -z "$r" ] || die "upstream changed these; rebase first:
$r"
echo "== checks passed"
[ "${1:-}" != --check ] || exit 0

get_token
guided issue
guided mr
