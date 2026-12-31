#!/bin/sh
# Builds build/oathbound.apk. Needs GODOT, ANDROID_HOME, JAVA_HOME and Godot's export templates.
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-godot}"
config="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
settings="$config/editor_settings-4.8.tres"
if [ ! -f "$settings" ]; then
	mkdir -p "$config"
	printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings"
fi
sed -i '/^export\/android\/android_sdk_path/d; /^export\/android\/java_sdk_path/d' "$settings"
sed -i "/^\[resource\]/a export/android/android_sdk_path = \"$ANDROID_HOME\"\nexport/android/java_sdk_path = \"$JAVA_HOME\"" "$settings"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$PWD/android/debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
mkdir -p build
"$GODOT" --headless --import >/dev/null 2>&1
"$GODOT" --headless --export-debug Android build/oathbound.apk
