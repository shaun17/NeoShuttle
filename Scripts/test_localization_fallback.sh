#!/bin/bash
# Exercise Foundation localization with the generated Info.plist and real String Catalog.
# Run after xcodegen generate. Does not launch NeoShuttle or change macOS language settings.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/neoshuttle-localization.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
bundle="$work/Probe.app/Contents"
mkdir -p "$bundle/MacOS" "$bundle/Resources"
cp "$root/Config/Info.plist" "$bundle/Info.plist"
/usr/libexec/PlistBuddy -c "Set CFBundleExecutable Probe" "$bundle/Info.plist"
/usr/libexec/PlistBuddy -c "Set CFBundleIdentifier com.example.neoshuttle.localization-probe" "$bundle/Info.plist"
xcrun xcstringstool compile --output-directory "$bundle/Resources" \
  "$root/Sources/NeoShuttle/Resources/Localizable.xcstrings"

cat > "$work/Probe.swift" <<'SWIFT'
import Foundation

let expected = CommandLine.arguments[1]
let english = expected == "en"
let bundle = Bundle.main
let settings = String(localized: "设置…")
let quit = bundle.localizedString(forKey: "退出 NeoShuttle", value: nil, table: nil)
let expectedSettings = english ? "Settings…" : "设置…"
let expectedQuit = english ? "Quit NeoShuttle" : "退出 NeoShuttle"
guard bundle.developmentLocalization == "en", bundle.preferredLocalizations.first == expected,
      settings == expectedSettings, quit == expectedQuit else {
    fputs("FAIL \(Locale.preferredLanguages): expected \(expected), got region=\(bundle.developmentLocalization ?? "nil"), preferred=\(bundle.preferredLocalizations), settings=\(settings), quit=\(quit)\n", stderr)
    exit(1)
}
print("PASS \(Locale.preferredLanguages) -> \(expected)")
SWIFT
xcrun swiftc -module-cache-path "$work/ModuleCache" "$work/Probe.swift" -o "$bundle/MacOS/Probe"

probe="$bundle/MacOS/Probe"
"$probe" en -AppleLanguages '(fr-FR)'
"$probe" en -AppleLanguages '(de-DE)'
"$probe" en -AppleLanguages '(ja-JP)'
"$probe" en -AppleLanguages '(fr-FR,en-FR)'
"$probe" en -AppleLanguages '(en)'
"$probe" zh-Hans -AppleLanguages '(zh-Hans)'
"$probe" zh-Hans -AppleLanguages '(fr-FR,zh-Hans)'
"$probe" en -AppleLanguages '(en,zh-Hans)'
"$probe" zh-Hans -AppleLanguages '(zh-Hans,en)'
