#!/usr/bin/env python3
"""Правки Android-проекта, который `flutter create` генерирует в CI.

Каталог `android/` не хранится в репозитории, поэтому всё, что нужно
плагинам уведомлений и WorkManager, добавляется здесь.
"""

from pathlib import Path

PERMISSIONS = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "android.permission.REQUEST_INSTALL_PACKAGES",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.WAKE_LOCK",
]

DESUGAR = "com.android.tools:desugar_jdk_libs:2.1.4"

# flutter_local_notifications 23 и androidx.core 1.19 требуют API 37.
COMPILE_SDK = 37

KEEP_XML = """<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@mipmap/ic_launcher,@drawable/*" />
"""


def patch_manifest() -> None:
    path = Path("android/app/src/main/AndroidManifest.xml")
    text = path.read_text()
    missing = [name for name in PERMISSIONS if name not in text]
    if missing:
        block = "".join(f'    <uses-permission android:name="{name}"/>\n' for name in missing)
        text = text.replace("    <application", block + "    <application", 1)
        path.write_text(text)
    print("permissions added:", missing)


def patch_gradle() -> None:
    kts = Path("android/app/build.gradle.kts")
    groovy = Path("android/app/build.gradle")
    path = kts if kts.exists() else groovy
    if not path.exists():
        raise SystemExit("не найден build.gradle приложения")
    text = path.read_text()
    if "coreLibraryDesugaring" not in text:
        kotlin = path == kts
        text = text.replace(
            "    compileOptions {",
            "    compileOptions {\n"
            + ("        isCoreLibraryDesugaringEnabled = true\n" if kotlin else "        coreLibraryDesugaringEnabled true\n"),
            1,
        )
        text = text.replace(
            "    defaultConfig {",
            "    defaultConfig {\n"
            + ("        multiDexEnabled = true\n" if kotlin else "        multiDexEnabled true\n"),
            1,
        )
        if kotlin:
            text += f'\n\ndependencies {{\n    coreLibraryDesugaring("{DESUGAR}")\n}}\n'
        else:
            text += f"\n\ndependencies {{\n    coreLibraryDesugaring '{DESUGAR}'\n}}\n"
        path.write_text(text)
    print("gradle patched:", path)


def patch_compile_sdk() -> None:
    for name in ("android/app/build.gradle.kts", "android/app/build.gradle"):
        path = Path(name)
        if not path.exists():
            continue
        text = path.read_text()
        if path.suffix == ".kts":
            text = text.replace("compileSdk = flutter.compileSdkVersion", f"compileSdk = {COMPILE_SDK}", 1)
        else:
            text = text.replace("compileSdkVersion flutter.compileSdkVersion", f"compileSdkVersion {COMPILE_SDK}", 1)
        path.write_text(text)
        print("compileSdk set:", name)


def write_keep_rules() -> None:
    raw = Path("android/app/src/main/res/raw")
    raw.mkdir(parents=True, exist_ok=True)
    (raw / "keep.xml").write_text(KEEP_XML)
    print("keep rules written:", raw / "keep.xml")


if __name__ == "__main__":
    patch_manifest()
    patch_compile_sdk()
    patch_gradle()
    write_keep_rules()
