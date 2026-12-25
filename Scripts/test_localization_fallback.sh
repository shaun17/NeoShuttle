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
# Include the actual permission prompt translations in the probe bundle.
for strings in "$root"/Sources/NeoShuttle/Resources/*.lproj/InfoPlist.strings; do
  localization=$(basename "$(dirname "$strings")")
  mkdir -p "$bundle/Resources/$localization"
  cp "$strings" "$bundle/Resources/$localization/InfoPlist.strings"
done

cat > "$work/Probe.swift" <<'SWIFT'
import Foundation

let expected = CommandLine.arguments[1]
let bundle = Bundle.main
let settings = String(localized: "设置…")
let quit = bundle.localizedString(forKey: "退出 NeoShuttle", value: nil, table: nil)
let translations = [
    "en": ("Settings…", "Quit NeoShuttle"),
    "fr": ("Réglages…", "Quitter NeoShuttle"),
    "ja": ("設定…", "NeoShuttle を終了"),
    "zh-Hans": ("设置…", "退出 NeoShuttle"),
    "zh-Hant": ("設定…", "結束 NeoShuttle"),
]
let (expectedSettings, expectedQuit) = translations[expected]!
guard bundle.developmentLocalization == "en", bundle.preferredLocalizations.first == expected,
      settings == expectedSettings, quit == expectedQuit else {
    fputs("FAIL \(Locale.preferredLanguages): expected \(expected), got region=\(bundle.developmentLocalization ?? "nil"), preferred=\(bundle.preferredLocalizations), settings=\(settings), quit=\(quit)\n", stderr)
    exit(1)
}
if expected == "fr" {
    let permission = bundle.localizedString(forKey: "NSAppleEventsUsageDescription", value: nil, table: "InfoPlist")
    guard permission == "NeoShuttle a besoin de votre autorisation pour contrôler les applications de terminal et exécuter les commandes que vous sélectionnez dans le menu." else {
        fputs("FAIL French permission prompt: \(permission)\n", stderr)
        exit(1)
    }
    for count in [0, 1, 2] {
        let plural = count > 1
        let actual = [
            String(localized: "\(count) 个条目"),
            String(localized: "\(count) 台主机已加入菜单"),
            String(localized: "关闭（文件中有 \(count) 台主机）"),
            String(localized: "被 \(count) 个条目使用"),
        ]
        let expected = [
            "\(count) élément" + (plural ? "s" : ""),
            plural ? "\(count) hôtes SSH ajoutés au menu" : "\(count) hôte SSH ajouté au menu",
            plural ? "Désactivé (\(count) hôtes dans le fichier)" : "Désactivé (\(count) hôte dans le fichier)",
            "Utilisé par \(count) élément" + (plural ? "s" : ""),
        ]
        guard actual == expected else {
            fputs("FAIL French plural for \(count): \(actual)\n", stderr)
            exit(1)
        }
    }
}
print("PASS \(Locale.preferredLanguages) -> \(expected)")
SWIFT
xcrun swiftc -module-cache-path "$work/ModuleCache" "$work/Probe.swift" -o "$bundle/MacOS/Probe"

probe="$bundle/MacOS/Probe"
"$probe" fr -AppleLanguages '(fr-FR)'
"$probe" fr -AppleLanguages '(fr-CA)'
"$probe" fr -AppleLanguages '(fr-BE)'
"$probe" fr -AppleLanguages '(fr-CH)'
"$probe" fr -AppleLanguages '(fr)'
"$probe" fr -AppleLanguages '(de-DE,fr-FR)'
"$probe" en -AppleLanguages '(de-DE)'
"$probe" en -AppleLanguages '(ko-KR)'
"$probe" fr -AppleLanguages '(fr-FR,en-FR)'
"$probe" en -AppleLanguages '(en,fr-FR)'
"$probe" en -AppleLanguages '(de-DE,en-FR)'
"$probe" en -AppleLanguages '(en)'
"$probe" zh-Hans -AppleLanguages '(zh-Hans)'
"$probe" zh-Hans -AppleLanguages '(de-DE,zh-Hans)'
"$probe" en -AppleLanguages '(en,zh-Hans)'
"$probe" zh-Hans -AppleLanguages '(zh-Hans,en)'
"$probe" zh-Hans -AppleLanguages '(zh-Hans-CN)'
"$probe" zh-Hant -AppleLanguages '(zh-Hant)'
"$probe" zh-Hant -AppleLanguages '(zh-Hant-TW)'
"$probe" zh-Hant -AppleLanguages '(zh-Hant-HK)'
"$probe" zh-Hant -AppleLanguages '(zh-Hant-MO)'
"$probe" zh-Hant -AppleLanguages '(de-DE,zh-Hant-TW,en)'
"$probe" ja -AppleLanguages '(ja-JP)'
"$probe" ja -AppleLanguages '(de-DE,ja-JP,en)'
"$probe" fr -AppleLanguages '(fr-FR,ja-JP,en)'
"$probe" ja -AppleLanguages '(ja-JP,fr-FR)'
