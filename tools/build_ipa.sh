#!/bin/bash
# 在 Mac（本地或云主机）上编译并打包可用于 TrollStore 的 IPA。
# 不需要 Apple Developer 账号。
#
#    brew install ldid
#    chmod +x tools/build_ipa.sh
#    ./tools/build_ipa.sh
#
# 产物：RemoteCast.ipa

set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
OUT="$ROOT/RemoteCast.ipa"
ARCHIVE="$ROOT/build/RemoteCast.xcarchive"

echo "==> 清理旧产物"
rm -rf "$ROOT/build" "$OUT"
mkdir -p "$ROOT/build"

echo "==> 编译（跳过 Xcode 签名）"
xcodebuild \
  -project "$ROOT/RemoteCast.xcodeproj" \
  -scheme RemoteCast \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  clean archive

APP="$ARCHIVE/Products/Applications/RemoteCast.app"
if [ ! -d "$APP" ]; then
  echo "错误: 找不到归档产物 $APP"
  exit 1
fi

echo "==> 打包 Payload"
STAGE="$ROOT/build/ipa"
rm -rf "$STAGE"
mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/RemoteCast.app"

echo "==> ldid 注入 entitlements 并 ad-hoc 签名"
ldid -S"$ROOT/RemoteCast/RemoteCast.entitlements" \
  "$STAGE/Payload/RemoteCast.app/RemoteCast"

APPEX="$STAGE/Payload/RemoteCast.app/PlugIns/RemoteCastBroadcast.appex"
if [ -d "$APPEX" ]; then
  ldid -S"$ROOT/RemoteCastBroadcast/RemoteCastBroadcast.entitlements" \
    "$APPEX/RemoteCastBroadcast"
else
  echo "警告: 未找到广播扩展，请检查 Embed App Extensions 构建阶段"
fi

echo "==> 压缩 IPA"
(cd "$STAGE" && zip -qry "$OUT" Payload)
ls -lh "$OUT"
echo "完成: $OUT"
echo "用 TrollStore 打开此 IPA 即可安装。"
