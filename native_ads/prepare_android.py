#!/usr/bin/env python3
"""Install the original Godot Android template and inject the app's native ads bridge."""
from pathlib import Path
import re, shutil, zipfile, os
root=Path.cwd()
android=root/"android"
build=android/"build"
template=Path.home()/".local/share/godot/export_templates/4.7.2.stable/android_source.zip"
assert template.is_file(), template
build.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(template) as z:
    for member in z.infolist():
        p=Path(member.filename)
        assert not p.is_absolute() and ".." not in p.parts
    z.extractall(build)
(android/".build_version").write_text("4.7.2.stable\n")
(build/".gdignore").touch()
(build/"gradlew").chmod(0o755)
src=build/"src/main/java/com/godot/game"
assert (src/"GodotApp.java").is_file(), "Unexpected Android template structure"
shutil.copyfile(root/"native_ads/BloomvitoAds.java",src/"BloomvitoAds.java")
manifest=build/"src/main/AndroidManifest.xml"
s=manifest.read_text()
marker='<meta-data android:name="org.godotengine.plugin.v2.BloomvitoAds" android:value="com.godot.game.BloomvitoAds" />'
assert "<application" in s
s,n=re.subn(r"(<application\b[^>]*>)",lambda m:m.group(1)+"\n        "+marker,s,count=1,flags=re.S)
assert n==1
# Let AGP set extractNativeLibs consistently with compressed JNI packaging.
s=re.sub(r'\s+android:extractNativeLibs="[^"]*"', '', s)
manifest.write_text(s)
repo="maven { url = uri('https://developer.huawei.com/repo/') }"
for name in ("settings.gradle","build.gradle","config.gradle"):
    p=build/name
    if p.exists():
        s=p.read_text()
        s=re.sub(r"\brepositories\s*\{",lambda m:m.group(0)+"\n        "+repo,s)
        p.write_text(s)
gradle=build/"build.gradle"
s=gradle.read_text()
s+="\n// Bloomvito Petal Ads runtime dependency\ndependencies { implementation 'com.huawei.hms:ads-prime:3.4.92.300' }\n"
# Keep both ABIs; compress native libraries instead of storing them raw.
s+="\nandroid { packagingOptions { jniLibs { useLegacyPackaging = true } } }\n"
gradle.write_text(s)
# Preserve JNI and SDK callbacks if the export template enables shrinking.
rules=build/"proguard-rules.pro"
with rules.open("a") as f:
    f.write("\n-keep class com.huawei.hms.ads.** { *; }\n-keep class com.godot.game.BloomvitoAds { *; }\n")
print("Android template patched; Petal Ads native plugin registered.")
