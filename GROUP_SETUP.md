# CVU capstone group setup

This is the complete source project for the Character and Values Unit student mobile frontend.

## Open and run

1. Extract the ZIP to a normal folder.
2. Open the inner `cvu_mobile_app` folder in VS Code or Android Studio. This is the folder containing `pubspec.yaml`.
3. Use Flutter with Dart compatible with `^3.13.2`. This project was developed with Flutter 3.47.2 / Dart 3.13.2.
4. For VS Code, enable the Flutter and Dart extensions. For Android, configure the Android SDK and an emulator, or connect an Android phone.
5. Open a terminal in the project folder and run:

```sh
flutter doctor
flutter pub get
flutter run
```

The first dependency restore and Android build may require internet access. Select the Android emulator/phone when Flutter asks for a device. In VS Code, you can also select the device in the status bar and press F5.

Machine-specific SDK paths and generated caches are deliberately excluded from the ZIP. Flutter regenerates them using your computer's SDK installation.

## Try the student flow

- Email: `student@example.com`
- Password: `sample123`
- Student ID with an active record: `2023-2636`
- Student ID with no record: `2023-0000`
- Click Send Verification Code, then enter `8888` and click Verify.
- Active records continue through the confirmation to Dashboard. No record returns to the login page.
- The top-right menu opens Dashboard, Violations, Community Service, Duty Journal, Profile, and Settings.

Any valid-looking email and a password of at least six characters work in this frontend. Verification uses local sample data; it does not send an email or check a real student record.

## Project contents

- `lib/main.dart`: application entry point.
- `lib/src/auth.dart`: login, sign-up, and student verification.
- `lib/src/portal.dart`: student portal screens and local interaction state.
- `lib/src/style.dart`: theme, solid navy cards, and shared components.
- `assets/`: images, bundled fonts, and font licenses.
- `android/`: Android application and the camera/file-selection bridge.
- `ios/`: iOS platform project.
- `test/`: functional and responsive widget checks.
- `tool/render_preview_test.dart`: renders the reference screens to PNG previews.
- `pubspec.yaml` and `pubspec.lock`: dependencies and locked versions.

## Checks and APK build

```sh
flutter analyze
flutter test
flutter test tool/render_preview_test.dart
flutter build apk --debug
```

Screen previews are generated under `build/previews/`. The Android APK is generated at `build/app/outputs/flutter-apk/app-debug.apk`.

## Frontend scope

- There is no connected backend, real authentication, verification email, Google sign-in, password service, notification delivery, or staff approval service.
- Student data, edited information, notification preferences, attendance references, and journal submissions are kept in memory and reset when the app restarts.
- Time-in and time-out require live Android camera photos. Documentation contains those attendance photos only. Hardware camera testing is still required.
- Attendance stays pending CVU approval. Journal submissions stay pending supervisor verification. These submissions do not automatically add approved hours.
- Duty Journal Module 1 is available; Modules 2–4 remain locked pending confirmation of their required-hour thresholds.
- Academic data, violation details, progress, completed days, and account-security labels are sample records.
- Android camera/file selection is implemented. iOS camera/file selection is not implemented. Building iOS requires a Mac with Xcode and appropriate signing setup.

The source ZIP contains the CVU project only. It does not require the separate SLU project.
