#!/bin/zsh
# Writes the signed Sparkle update feed for a release DMG to appcast.xml beside it.
#
#   Scripts/generate_appcast.sh dist/NeoShuttle-<version>.dmg [release-notes.md]
#
# Upload appcast.xml with the DMG to the GitHub release v<version>. Every release needs one:
# installed copies read it from releases/latest, so a release without it breaks updates.
# The private key is in the login keychain, under the account SPARKLE_KEY_ACCOUNT.

set -euo pipefail

fail() {
  print -u2 -- "错误：$*"
  exit 1
}

PROJECT_DIRECTORY="${0:A:h:h}"
SPARKLE_BIN="${SPARKLE_BIN:-${PROJECT_DIRECTORY}/build/SourcePackages/artifacts/sparkle/Sparkle/bin}"
SPARKLE_KEY_ACCOUNT="${SPARKLE_KEY_ACCOUNT:-com.wenren.neoshuttle}"
RELEASES_URL="https://github.com/shaun17/NeoShuttle/releases"

DMG_PATH="${1:-}"
NOTES_PATH="${2:-}"
[[ -f "${DMG_PATH}" ]] || fail "用法：${0:t} <NeoShuttle-版本.dmg> [更新说明.md]"
[[ "${DMG_PATH:t}" =~ '^NeoShuttle-([0-9]+([.][0-9]+)*)[.]dmg$' ]] || fail "不是正式安装包的文件名：${DMG_PATH:t}"
VERSION="${match[1]}"
[[ -z "${NOTES_PATH}" || -f "${NOTES_PATH}" ]] || fail "未找到更新说明：${NOTES_PATH}"
[[ -x "${SPARKLE_BIN}/generate_appcast" ]] || fail "未找到 Sparkle 工具，请先运行 Scripts/build_dmg.sh：${SPARKLE_BIN}"

# generate_appcast reads a whole folder, so give it one holding only this release.
mkdir -p "${PROJECT_DIRECTORY}/build/tmp"
WORK_DIRECTORY="$(mktemp -d "${PROJECT_DIRECTORY}/build/tmp/appcast.XXXXXX")"
trap 'rm -rf -- "${WORK_DIRECTORY}"' EXIT
ditto "${DMG_PATH}" "${WORK_DIRECTORY}/${DMG_PATH:t}"

ARGUMENTS=(
  --account "${SPARKLE_KEY_ACCOUNT}"
  --download-url-prefix "${RELEASES_URL}/download/v${VERSION}/"
  --link "https://github.com/shaun17/NeoShuttle"
  --full-release-notes-url "${RELEASES_URL}"
  --maximum-deltas 0
  -o "${WORK_DIRECTORY}/appcast.xml"
)
if [[ -n "${NOTES_PATH}" ]]; then
  ditto "${NOTES_PATH}" "${WORK_DIRECTORY}/${DMG_PATH:t:r}.${NOTES_PATH:e}"
  ARGUMENTS+=(--embed-release-notes)
fi
"${SPARKLE_BIN}/generate_appcast" "${ARGUMENTS[@]}" "${WORK_DIRECTORY}"

# Check both signatures before anything is uploaded.
SIGNATURE="$(xmllint --xpath 'string(//*[local-name()="enclosure"]/@*[local-name()="edSignature"])' "${WORK_DIRECTORY}/appcast.xml")"
[[ -n "${SIGNATURE}" ]] || fail "appcast.xml 缺少安装包签名"
"${SPARKLE_BIN}/sign_update" --account "${SPARKLE_KEY_ACCOUNT}" --verify "${WORK_DIRECTORY}/${DMG_PATH:t}" "${SIGNATURE}"
"${SPARKLE_BIN}/sign_update" --account "${SPARKLE_KEY_ACCOUNT}" --verify "${WORK_DIRECTORY}/appcast.xml"

ditto "${WORK_DIRECTORY}/appcast.xml" "${DMG_PATH:h}/appcast.xml"
print "更新清单：${DMG_PATH:h}/appcast.xml"
