# Calculator

A clean, fast calculator for Android. The keypad is laid out exactly like the
reference screenshot: dark display, drag handle, grey keypad and a tall blue
equals key. Flutter app, built by GitHub Actions
from your phone).

Internet is used only to fetch exchange rates.

**Vault:** on first open, a short animation shows you how to set a PIN
(4 to 8 digits, not starting with 0) and repeat it. After that, type the PIN
and press `=`. It holds photos, videos and files (copies, not encrypted). Uninstalling deletes them.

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
- The **currency** icon opens a converter. Three currencies, daily rates from fawazahmed0/exchange-api (CC0), saved for
  offline use.
- Long press the delete key to clear everything.

## Files

- `lib/calc_engine.dart` reads and calculates sums (plain Dart).
- `lib/calc_controller.dart` handles key presses and the live answer.
- `lib/screens/calculator_screen.dart` the screen and keypad.
- `lib/widgets/` the round key and the converter sheet.
- `test/` tests for the engine and the key presses.
- `tool/` scripts the build runs on the generated `android/` folder.
