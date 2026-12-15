# Drafts for AdaCore/langkit (not posted)

Checked 2026-12-14: the four patches (four commits on top of the tip da8c005,
2026-12-11, exported here with `git format-patch`) apply cleanly, so none of
the problems is fixed upstream.  The tracker has 10 open issues, none about
alignment, descriptors or the gdb section (the keyword hits, #660, #235, #501,
#663, are build failures of other kinds).  Not run: the patches have not been
rebuilt on the current tip; they were built and tested on the pinned snapshot
537d3022 (2026-09-15) in the Alpine overlay's CI (armv7, armhf, riscv64).
AdaCore's own GitLab (gitlab.adacore-it.com) needs a login; not searched.

---

## Issue 1: Langkit_Support and the bootstrap Liblktlang do not compile on strict-alignment targets

Langkit_Support is built with `-gnatwe` and the bootstrap Liblktlang is always
built in dev mode, so any warning is fatal.  On targets that need strict
alignment GNAT reports real alignment problems in three places.

**32-bit ARM (armv7, armhf)** (`0001`):
- `Generic_Bump_Ptr.Array_Alloc.Empty_Array_Access` points at a "non-null junk
  address" that was 1: `warning: source alignment (1) < alignment of
  "Element_Array" (4)`, for each of the dozens of instantiations in Liblktlang.
  The patch uses the alignment of `Element_Array`: still non-null, never
  dereferenced.
- `Text.Decode` overlays a `Text_Type` (alignment 4) on the String returned by
  Iconv (alignment 1) with an Address clause (RM 13.3(27) warning).  The patch
  copies the bytes into the result.
- The same two units are checked in under `lkt/bootstrap/src`, changed alike.

**riscv64** (`0002`): `Vectors.To_Pointer` converts the `System.Address`
returned by `Alloc`/`Realloc` to `Internal_Elements_Array` with
`Unchecked_Conversion`.  For arrays of records such as AdaSAT's `Watcher`
the designated type needs 16-byte alignment on riscv64:
`warning: source alignment (8) < alignment of "Internal_Elements_Array" (16)`
and `liblktlang-implementation.adb` stops compiling.  `pragma Warnings Off`
does not silence this check.  The patch goes through
`System.Address_To_Access_Conversions`; nothing changes at run time.  The
declaration is in `Langkit_Support.Vectors`, its bootstrap copy and the
bootstrap copy of AdaSAT's Vectors.

---

## Issue 2: bootstrap copy of AdaSAT Vectors: descriptor-size assertion fails on riscv64

(`0003`; same bug as AdaSAT's own `Vectors`, report in the AdaSAT repository.)
`pragma Assert (Array_Bounds'Size = Elements_Array'Descriptor_Size, ...)` fails
at elaboration on riscv64 for 16-byte aligned elements, because GNAT pads the
descriptor to 16 bytes:
`raised ADA.ASSERTIONS.ASSERTION_ERROR : Unexpected size for array bounds`.
Any program that elaborates the DPLL there dies at start-up.  The patch sizes
the room in front of the elements from `Descriptor_Size` and only requires the
descriptor to be at least the bounds; for every other element type it is 8 bytes
and nothing changes.  Checked on riscv64 with a 16-byte aligned element and
with the langkit testsuite.

---

## Issue 3: `gdb_c.mako` writes `@progbits`, which is a comment on ARM

(`0004`)  The generated `*-gdb.c` defines `.debug_gdb_scripts` with inline
assembly using `,@progbits,1`.  On ARM "@" starts a comment, so the section type
and entity size are lost and every compilation prints
`Assembler messages: missing merge / string entity size, 1 assumed`, which
fails any test that compares the output of a build.  `%progbits` is accepted by
GNU as on all ELF targets (GCC itself emits it on ARM) and gives the same
section on x86_64 and ARM.
