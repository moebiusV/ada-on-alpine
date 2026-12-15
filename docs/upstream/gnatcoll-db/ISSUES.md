# Draft for AdaCore/gnatcoll-db (not posted)

Checked 2026-12-14 against the tip of the default branch (a521814, 2026-11-16):
the patch applies, so the bug is not fixed upstream.  The tracker has 66 issues
and PRs in all (47 open); none mention closing a connection, virtual tables or
FTS5 (nearest: an embedded-SQLite update PR #20 and a build fix #17).  The
reproducer `repro.adb` is the one in `docs/bugs/gnatcoll-db-close-vtab/`; it
was run against the pinned snapshot (e43ed894, 2026-05-18) with an external
SQLite, not against the current tip.

---

**Title:** Closing a SQLite connection that has an FTS5 (or any virtual) table
crashes: `Close` finalizes statements the virtual table owns (double
`sqlite3_finalize`, SIGSEGV)

`GNATCOLL.SQL.Sqlite.Builder.Close` calls

    Close (Connection.DB, Finalize_Prepared_Statements => True);

and `GNATCOLL.SQL.Sqlite.Gnade.Close` then loops

    Stmt := sqlite3_next_stmt (DB);  exit when none;  sqlite3_finalize (Stmt);

before `sqlite3_close_v2`.  `sqlite3_next_stmt` lists every prepared statement
on the connection, including those a virtual-table module prepared for its own
use (FTS5 prepares statements on the content table and its shadow tables).
Those are finalized again by the module when the table is disconnected as the
connection closes, so they are finalized twice: a use of freed memory.  On
Alpine it is a SIGSEGV (GNAT reports it as `STORAGE_ERROR`).

Creating an FTS5 table and closing the connection is enough (`repro.adb`).  It
went unnoticed while the bundled SQLite (3.21.0, built without FTS5) was the
only one in use; it shows with `GNATCOLL_SQLITE=external` against a system
libsqlite3 with FTS5 (we saw it with 3.53 and 3.54).

**Fix we use** (patch attached): do not finalize "everything SQLite lists".
GNATCOLL's own statements are finalized by their owners (the cursors, and
`Finalize (Connection, Prepared)`), and `sqlite3_close_v2` is made for the
rest: it defers the deallocation until the remaining statements are gone and
lets the virtual-table modules clean up their own.  The patch passes
`Finalize_Prepared_Statements => False`.  A statement GNATCOLL leaked then keeps
a "zombie" connection until process exit, which is harmless next to a crash.
