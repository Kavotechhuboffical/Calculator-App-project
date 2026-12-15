#!/usr/bin/env python3
"""Adds the native app lock to the generated android/ folder."""
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAIN = ROOT / "android/app/src/main"
dest = MAIN / "kotlin/com/getcalc/app"
dest.mkdir(parents=True, exist_ok=True)
for f in (ROOT / "tool/applock").glob("*.kt"):
    shutil.copy(f, dest / f.name)

manifest = MAIN / "AndroidManifest.xml"
text = manifest.read_text()
if "LockService" not in text:
    perms = "".join(
        f'    <uses-permission android:name="android.permission.{p}"{extra}/>\n'
        for p, extra in [
            ("PACKAGE_USAGE_STATS", ' xmlns:tools="http://schemas.android.com/tools" tools:ignore="ProtectedPermissions"'),
            ("SYSTEM_ALERT_WINDOW", ""), ("FOREGROUND_SERVICE", ""),
            ("FOREGROUND_SERVICE_SPECIAL_USE", ""), ("RECEIVE_BOOT_COMPLETED", ""),
        ])
    launcher = ('<intent><action android:name="android.intent.action.MAIN"/>'
                '<category android:name="android.intent.category.LAUNCHER"/></intent>')
    parts = """
        <service android:name=".LockService" android:exported="false"
            android:foregroundServiceType="specialUse">
            <property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                android:value="App lock chosen by the user"/>
        </service>
        <activity android:name=".LockActivity" android:exported="false"
            android:taskAffinity="" android:excludeFromRecents="true"
            android:theme="@android:style/Theme.DeviceDefault.NoActionBar"/>
        <receiver android:name=".BootReceiver" android:exported="false">
            <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/></intent-filter>
        </receiver>
    </application>"""
    text = text.replace("</application>", parts, 1)
    if "<queries>" in text:
        text = text.replace("<queries>", "<queries>" + launcher, 1)
    else:
        text = text.replace("</manifest>", f"<queries>{launcher}</queries>\n</manifest>")
    text = text.replace("<application", perms + "    <application", 1)
    manifest.write_text(text)
print("app lock added")
