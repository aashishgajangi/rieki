# Patched copy of pdfrx_engine 0.9.1 (MIT, see LICENSE)

Used via `dependency_overrides` in `app/pubspec.yaml`.

**Why:** Flutter 3.47.9's Linux **release** compiler (`gen_snapshot`, product
mode) crashes on `NativeCallable<Int Function(Pointer<IFSDK_PAUSE>)>`:
`Unexpected object (Class with illegal cid, full-aot) ... _IFSDK_PAUSE`.
Debug, profile and Android release builds were fine.

**Change** (`lib/src/native/pdfrx_pdfium.dart`, progressive page render):
the pause callback takes `Pointer<Void>` and is `.cast()` when stored in
`IFSDK_PAUSE.NeedToPauseNow`. Same native signature; behaviour unchanged.
Covered by `app/test/pdf_bill_test.dart` ("page rendering works").

**Remove** this folder and the override when a newer pdfrx/Flutter builds
`flutter build linux --release` without it.
