#!/usr/bin/env python3
"""Native polish for the generated android/ folder (safe to run twice):

- launch background in the app's own dark colour (no white flash), including
  the Android 12+ system splash;
- predictive back gesture opt-in (android:enableOnBackInvokedCallback);
- the app is portrait only, so the manifest says so too.

Run from the repo root after `android/` exists (the workflow does it).
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAIN = ROOT / "android" / "app" / "src" / "main"
RES = MAIN / "res"
BG = "#0D2D42"


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


COLORS = f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="splash_bg">{BG}</color>
</resources>
"""

V31 = """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.DeviceDefault.NoActionBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:windowSplashScreenBackground">@color/splash_bg</item>
        <item name="android:windowLayoutInDisplayCutoutMode">shortEdges</item>
        <item name="android:forceDarkAllowed">false</item>
        <item name="android:enforceNavigationBarContrast">false</item>
    </style>
</resources>
"""

LAUNCH = """<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_bg" />
</layer-list>
"""


def main() -> None:
    manifest = MAIN / "AndroidManifest.xml"
    if not manifest.exists():
        print("ERROR: android/ not generated yet", file=sys.stderr)
        sys.exit(1)

    write(RES / "values" / "splash_colors.xml", COLORS)
    write(RES / "values-night" / "splash_colors.xml", COLORS)
    for d in ("drawable", "drawable-v21"):
        write(RES / d / "launch_background.xml", LAUNCH)
    write(RES / "values-v31" / "launch_theme.xml", V31)
    write(RES / "values-night-v31" / "launch_theme.xml", V31)

    text = manifest.read_text()
    if "enableOnBackInvokedCallback" not in text:
        text = text.replace(
            "<application",
            '<application android:enableOnBackInvokedCallback="true"', 1)
    if "screenOrientation" not in text:
        text = text.replace(
            "<activity",
            '<activity android:screenOrientation="portrait"', 1)
    manifest.write_text(text)
    print("polish: splash colour, predictive back and portrait set up")


if __name__ == "__main__":
    main()
