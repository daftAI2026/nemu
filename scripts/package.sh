#!/bin/zsh
# [INPUT]: SwiftPM 读取锁定依赖。Info.plist 决定部署版本。actool 编译 AppIcon.icon。
# [OUTPUT]: dist/Nemu.app 包含图标和许可。--install 将应用复制到 /Applications。
# [POS]: 唯一打包入口。默认优先选开发者证书。SIGN_IDENTITY=- 指定临时签名。
# [PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="Nemu"
INFO_PLIST="$ROOT_DIR/Sources/Nemu/Resources/Info.plist"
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
    print -r -- "$SIGN_IDENTITY"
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
  print -r -- "-"
}

IDENTITY="$(resolve_identity)"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
MIN_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$INFO_PLIST")"

echo "==> 构建 Release 二进制 (macOS $MIN_VERSION / SDK $SDK_VERSION)..."
swift build -c release --disable-automatic-resolution --sdk "$SDK_PATH" \
  --triple "$(uname -m)-apple-macosx$MIN_VERSION"

echo "==> 组装 $OUT_APP..."
rm -rf "$OUT_APP"
mkdir -p "$OUT_APP/Contents/MacOS" "$OUT_APP/Contents/Resources"
cp "$ROOT_DIR/.build/release/$APP_NAME" "$OUT_APP/Contents/MacOS/$APP_NAME"
cp "$INFO_PLIST" "$OUT_APP/Contents/Info.plist"
cp LICENSE "$OUT_APP/Contents/Resources/LICENSE.txt"
cp .build/checkouts/cua-permission-kit/LICENSE "$OUT_APP/Contents/Resources/CUAPermissionKit-LICENSE.txt"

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
  echo "使用 ad-hoc 签名，未公证。更新后请检查完全磁盘访问权限。" >&2
  codesign --force --options runtime --sign - "$OUT_APP"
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
