# Calculator

A clean, fast calculator for Android. The keypad is laid out exactly like the
reference screenshot: dark display, drag handle, grey keypad and a tall blue
equals key. Flutter app, built by GitHub Actions
from your phone).

The app needs no internet and asks for no permissions.

## Build the APK from your phone (no computer)

1. Create a **private** GitHub repo named `Calculator-App-project` and upload
   everything in this folder. Make sure the `.github` and `tool` folders are
   included.
2. Add the signing secrets (the same four secrets you use for your other apps) under **Settings -> Secrets
   and variables -> Actions -> New repository secret**:
   `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.
   Use a NEW key for this app, not one from another app.
3. Open **Actions -> Build APK -> Run workflow**.
4. When it finishes, open **Releases** and download
   `app-arm64-v8a-release.apk`.

If the workflow fails, open the failed step, copy the red error text and send
it to me.

## Using the calculator

- Live answer under the sum while you type. `=` keeps the answer.
- `%` works like a phone calculator: `200 + 10%` gives 220.
- Tap the **sqrt x** icon, or tap or drag the handle above the keypad, for
  sin, cos, tan, ln, log, square root, power, factorial, brackets, pi and e.
  Tap DEG or RAD to switch angle units.
- The **currency** icon opens a converter. You type the amount and the rate,
  so no rates are built in.
- Long press the delete key to clear everything.

## Files

- `lib/calc_engine.dart` reads and calculates sums (plain Dart).
- `lib/calc_controller.dart` handles key presses and the live answer.
- `lib/screens/calculator_screen.dart` the screen and keypad.
- `lib/widgets/` the round key and the converter sheet.
- `test/` tests for the engine and the key presses.
- `tool/` scripts the build runs on the generated `android/` folder.
