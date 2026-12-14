Title: testing/gprbuild: take over maintainership

Description (paste into the merge request):

----------------------------------------------------------------------

This changes the maintainer line of testing/gprbuild from Ian Douglas
Scott to me. Ian stays as Contributor, and pkgrel goes from 0 to 1.
Nothing else changes.

Why: Ian added the package in February 2020 and has not touched it
since; every later change was made by other people. I emailed him at
ian@iandouglasscott.com offering to take it over [DATE OF THE EMAIL]
and have had no reply.

I raised it in #alpine-devel on 2026-10-31 (08:09 UTC) and asked whether
anyone objected. achill answered:

    08:46:53  moebiusV: that sounds like a usual case of 'you can take over'
    08:52:17  moebiusV: yes, also dont forget to bump the pkgrel= line

(after I asked "so just submit the aport mr with maintainer line
changed?"). Nobody objected. @achill, for reference.

Why I want it: gprbuild is the base of a set of Ada packages I am
preparing for testing (xmlada, gnatcoll, libadalang, the Ada language
server and others), and I will keep it current and fix it on all
architectures. The upgrade to 26.0.0 follows as a separate merge
request after this one, so the maintainer change can be judged by
itself.

Tested: apkbuild-lint is clean, and abuild -r builds gprbuild-25.0.0-r1
on x86_64 against current edge.

----------------------------------------------------------------------
