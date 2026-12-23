#!/bin/zsh
# [INPUT]: 依赖 SwiftPM、xcrun actool、codesign、Assets/AppIcon.icon 与 Sources/Veil/Resources/Info.plist。
# [OUTPUT]: 生成已签名、含 macOS 27 Liquid Glass 图标（Assets.car + AppIcon.icns）的 dist/Veil.app，可选安装到 /Applications。
# [POS]: Veil 唯一原生应用打包脚本；优先使用本机 Apple Development / Developer ID 签名，保障重编后 TCC 完全磁盘访问权限不失效。
# [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="Veil"
INFO_PLIST="$ROOT_DIR/Sources/Veil/Resources/Info.plist"
ICON_BUNDLE="$ROOT_DIR/Assets/AppIcon.icon"
DIST_DIR="$ROOT_DIR/dist"
OUT_APP="$DIST_DIR/$APP_NAME.app"
INSTALL_TO_APPLICATIONS=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install)
      INSTALL_TO_APPLICATIONS=true
      shift
      ;;
    *)
      echo "未知参数: $1" >&2
      echo "用法: $0 [--install]" >&2
      exit 2
      ;;
  esac
done

resolve_identity() {
  if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    echo "$SIGN_IDENTITY"
    return
  fi
  local dev_id
  dev_id="$(security find-identity -v -p codesigning 2>/dev/null | grep -m1 'Developer ID Application' | sed -E 's/.*"(.*)"/\1/' || true)"
  if [[ -n "$dev_id" ]]; then
    echo "$dev_id"
    return
  fi
  local apple_dev
  apple_dev="$(security find-identity -v -p codesigning 2>/dev/null | grep -m1 'Apple Development' | sed -E 's/.*"(.*)"/\1/' || true)"
  if [[ -n "$apple_dev" ]]; then
    echo "$apple_dev"
    return
  fi
  echo "-"
}

IDENTITY="$(resolve_identity)"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
MIN_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$INFO_PLIST")"

echo "==> 构建 Release 二进制 (macOS $MIN_VERSION / SDK $SDK_VERSION)..."
swift build -c release --sdk "$SDK_PATH" \
  -Xlinker -platform_version -Xlinker macos -Xlinker "$MIN_VERSION" -Xlinker "$SDK_VERSION"

echo "==> 组装 $OUT_APP..."
rm -rf "$OUT_APP"
mkdir -p "$OUT_APP/Contents/MacOS" "$OUT_APP/Contents/Resources"
cp "$ROOT_DIR/.build/release/$APP_NAME" "$OUT_APP/Contents/MacOS/$APP_NAME"
cp "$INFO_PLIST" "$OUT_APP/Contents/Info.plist"

if [[ -d "$ICON_BUNDLE" ]]; then
  echo "==> 编译 Icon Composer 图标 (Assets/AppIcon.icon)..."
  PARTIAL_PLIST="$DIST_DIR/.actool-partial.plist"
  xcrun actool "$ICON_BUNDLE" \
    --compile "$OUT_APP/Contents/Resources" \
    --output-format human-readable-text \
    --notices --warnings --errors \
    --output-partial-info-plist "$PARTIAL_PLIST" \
    --app-icon AppIcon \
    --include-all-app-icons \
    --enable-on-demand-resources NO \
    --development-region en \
    --target-device mac \
    --minimum-deployment-target "$MIN_VERSION" \
    --platform macosx >/dev/null
  rm -f "$PARTIAL_PLIST"
fi

echo "==> 代码签名 (Identity: $IDENTITY)..."
if [[ "$IDENTITY" == "-" ]]; then
  echo "⚠️  未找到代码签名证书，回退为 ad-hoc 签名；重编后 TCC 完全磁盘访问权限可能需重新勾选。" >&2
  codesign --force --deep --sign - "$OUT_APP"
else
  codesign --force --deep --options runtime --timestamp=none --sign "$IDENTITY" "$OUT_APP"
fi

codesign --verify --deep --strict "$OUT_APP"
echo "✅ 已生成并校验: $OUT_APP"

if [[ "$INSTALL_TO_APPLICATIONS" == "true" ]]; then
  echo "==> 安装到 /Applications/$APP_NAME.app..."
  rm -rf "/Applications/$APP_NAME.app"
  cp -R "$OUT_APP" "/Applications/$APP_NAME.app"
  echo "✅ 已安装: /Applications/$APP_NAME.app"
fi
