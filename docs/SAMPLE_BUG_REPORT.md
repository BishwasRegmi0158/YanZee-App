# Sample bug report: Login fields obscured by keyboard

**Status:** Reported fixed in the internship work log; resolution details still
need confirmation against the actual code and a retest.

**Date reported:** 2026-09-20  
**Area:** Login  
**Severity:** Usability issue; users may be unable to see the field they are
typing into.  
**Environment:** Not recorded in the work log (device, OS, app build, and
keyboard are unknown).

## Summary

When the on-screen keyboard opens on the Login screen, it covers the email and
password fields, making it difficult or impossible to see the entered text.

## Steps to reproduce

1. Open the Login screen.
2. Tap the email or password field to open the on-screen keyboard.
3. Type into the field and observe whether it remains visible.

## Expected result

The active field and entered text remain visible while the keyboard is open,
and the form can be scrolled to reach its controls.

## Actual result

The work log reports that the keyboard covered the input fields. It does not
include a device/build or a screenshot of the failure.

## Resolution recorded

The work log marks the issue as done. Its suggested implementation is to make
the form scrollable, account for the keyboard inset, and resize the scaffold.
The workbook explicitly labels this root cause and fix as a best guess, so
verify that the shipped implementation matches before presenting it as fact.

## Verification / evidence

The work log says overall app testing was performed on 2026-09-21, but the
Testing Log leaves individual results and screenshots blank. Retest this case
on the target emulator/device and attach a before/after screenshot, for example
`LO8/2026-09-20_login-keyboard-before.png` and
`LO8/2026-09-21_login-keyboard-after.png`.
