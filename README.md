# CVU student mobile frontend

A standalone Flutter frontend for the Character and Values Unit student portal. See [GROUP_SETUP.md](GROUP_SETUP.md) for group-member setup, sample access details, and project limitations.

## Run

Open this folder as the Flutter project, choose an Android emulator or device, then run:

```powershell
flutter pub get
flutter run
```

## Preview flow

- Log in with any valid-looking email and a password of at least six characters, or use Sign up.
- Enter `2023-2636` for the sample active record, or `2023-0000` for the no-record branch, then request the verification code.
- Use demo code `8888`. This does not send an email or verify a real student.
- The account-linked confirmation leads to the record result. Active records open the dashboard; no record returns to login.
- Use the top-right menu to navigate between Dashboard, Violations, Community Service, Duty Journal, Profile, and Settings.

## Confirmed behavior

- Student-only mobile app; management screens are outside this project.
- Attendance requires live Android camera photos for both time-in and time-out. Time-out requires a successful time-in. Cancellation does not record attendance.
- Attendance is pending CVU approval after time-out; it does not add approved hours.
- Documentation displays only the captured time-in/time-out photos.
- Duty Journal collects tasks, reported hours, and reflections for supervisor verification. Journal hours do not change attendance totals.
- Full violation records show offense details, assigned requirements, and status history.
- Profile edits and notification switches work for the current session.

## Sample data and remaining decisions

The sample record has 20 assigned hours, 14 approved overall hours (70%), and 6 of 8 daily hours (75%). Values are consistent across screens. Future backend records should supply these totals and schedules.

Module 1 is unlocked as a preview. Modules 2–4 remain locked until their completed-hour thresholds are confirmed; no threshold rules have been invented. The reflection prompt and offense wording are sample content, pending official CVU text.

No backend, authentication, verification email, Google sign-in, password change, push notification delivery, or actual staff approval is connected. Forms and submissions are held in memory and reset on restart. Remember me is a visual control. Camera files are local to the device; the in-memory attendance references do not survive a restart. The Android camera bridge is reused from the SLU prototype and still requires physical-device testing. iOS attendance capture is not implemented.

## Checks

```powershell
flutter analyze
flutter test
flutter test tool/render_preview_test.dart
```

The render check writes previews to `build/previews/`.

Verified November 2, 2026: source analysis clean; six functional/responsive tests and one 13-screen render check passed; Android debug APK compiled successfully. Camera behavior on a physical Android device remains unverified.

## High-resolution UI refinement

The November 2 UI revision follows the supplied 2x PNG exports: compact dashboard summary cards, paired attendance panels, daily progress beside Documentation, segmented service progress, blurred locked Duty Journal modules, profile information cards, labeled notification switches, and the blue authentication wave. Montserrat and Roboto approximate the fonts visible in the exports; exact Figma font specifications were unavailable. Interactive elements are Flutter widgets rather than flattened screenshots.

The sample completed-days counter is 3 of 12. It is a design fixture, separate from the hour total. The security panel's last-changed date and ENABLED label are also design fixtures; the related dialogs explain that account security services are not connected. New attendance stays pending CVU approval, and journal submissions stay pending supervisor verification.

The reference's inconsistent service totals are normalized to 14/20 overall and 6/8 daily; the daily percentage is 75%. The active-record button continues to the dashboard as previously confirmed. The no-record help text names the CVU Office. Profile and Settings include the revised subtexts from the conversation.


## Card backgrounds

Cards use a solid dark navy fill (`#050D1D`) with rounded blue or purple borders. Diamond gradients are removed. The original Frame 538 and Frame 553 PNGs remain bundled as reference assets but are no longer used as card backgrounds. Text and controls remain interactive Flutter widgets.

Portal pages use `#0A1325`, Profile and Settings use `#0C1120`, and the header uses `#080E1B`. Authentication uses `#223E94` with a `#173287` wave and `#3751A1` verification panels.

Secondary text readability: page descriptions use 12 px text, shared captions have an 11 px minimum with medium weight, and secondary text uses a brighter `#B8BFCE` color. Record metadata stacks on phone widths to keep it legible. Paired cards share the same height when captions wrap. The supplied frame PNGs remain unchanged.


