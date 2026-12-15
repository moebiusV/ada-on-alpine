# Drafts for AdaCore/vss-text (not posted)

Checked 2026-12-14 against the tip of the default branch (09b025f, 2026-12-11):
both patches apply there, so neither bug is fixed upstream.  The GitHub tracker
has 3 issues in all (none about this).  Against the tag v26.0.0 (01c9adf)
`ucd-endianness.patch` does NOT apply (the code is laid out differently there);
the other one does.  Not run: a reproducer on s390x in this form; the evidence
below is what the earlier s390x runs showed.

---

## Issue 1

**Title:** Unicode core data decodes wrongly on big-endian targets (s390x):
`Display_Width` of "(" is 2

`VSS.Implementation.UCD_Core` stores the core character properties as 32-bit
words (`Core_Data_Raw_Table`), with each field at a fixed bit position counting
from the least significant bit.  `Core_Data_Table` then overlays an array of
`Core_Data_Record` on that table, a packed record whose fields are placed with
`at 0 range N .. M`.  That layout follows the machine's bit and byte order, so
the overlay reads the right fields only on little-endian targets.

On s390x (big-endian) the properties come out wrong.  Observed: `Display_Width`
of "(", ")", "[", "]" and "{" is 2 instead of 1 (their general category, Ps or
Pe, reads back as a wide East Asian width).  Prettier-Ada lays text out by
display width, so lines holding a bracket pair broke two columns early, and
three Liblktlang unparsing tests of the langkit testsuite failed on s390x only
(`unparsing/array_lit`, `dot_expr`, `raise_expr`).

With the fix below, the lkt testsuite on s390x passes (114 pass, 0 fail,
2 skipped; without it: 110 pass, 4 fail).

**Fix we use** (patch attached, `ucd-endianness.patch`): decode the raw 32-bit
word with shifts and masks where the record is built (`Extract_Core_Data`),
using the bit positions of `Core_Data_Record`.  Same result on every machine;
unchanged on little-endian.  A cleaner change may be to generate the table with
the fields combined, or to give the record a big-endian representation; the
shift-and-mask form needs no generator change.

Note: at the current tip `Core_Data_Table` is also read directly in
`vss-strings-cursors-iterators-grapheme_clusters.adb` and
`vss-strings-cursors-iterators-words.adb`, so a fix has to cover those too
(our patch was written against an older snapshot where one function was the
only reader).  Not checked: other big-endian targets (ppc64 big-endian).

---

## Issue 2

**Title:** Casing and normalization tables decode wrongly on big-endian
targets: `Constraint_Error` in `Unchecked_Append` when lower-casing

Same mistake as issue 1, in `VSS.Implementation.UCD_Casing_UTF8`
(`Simplified_Mapping_Data_Table`, `Contextual_Mapping_Data_Table`) and
`UCD_Normalization_UTF8` (`Mapping_Data_Table`): a record overlaid on a table
of raw 32/64-bit words.

On s390x any lower- or upper-casing raised
`CONSTRAINT_ERROR : vss-implementation-utf8_strings-mutable_operations.adb:700
range check failed` (`from => 18562`, a garbage offset into `UTF8_Data_Table`),
which killed `ada_language_server` at start-up.  The normalization forms
(NFC, NFD, NFKC, NFKD) returned garbage or raised.  A test of 13 cases through
`VSS.Transformers.Casing` and `.Normalization` (ASCII and accented lower/upper
case, final sigma, sharp s, NFC/NFD/NFKC/NFKD of an accented letter, a ligature
and Hangul): 12 failed before the fix, all pass after.

**Fix we use** (patch attached, `ucd-mapping-endianness.patch`): decode the raw
word with shifts and masks in `Get_Contextual_Case_Mapping_Information`,
`Get_Simplified_Case_Mapping_Information` and `Get_Decomposition_Information`.
Unchanged on little-endian (not re-run there; the decode follows the existing
representation clauses).
