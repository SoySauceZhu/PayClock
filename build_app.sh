#!/bin/bash
# 编译 PayClock 并组装成 macOS .app 应用
set -e

cd "$(dirname "$0")"
APP_NAME="PayClock"
BUNDLE_ID="com.payclock.app"
BUILD_DIR=".build/release"
APP_DIR="${APP_NAME}.app"

# 版本号：优先用环境变量 VERSION（CI 注入，形如 v1.0.0 或 1.0.0），否则默认 1.0
RAW_VERSION="${VERSION:-1.0}"
VERSION="${RAW_VERSION#v}"

echo "==> 编译 (release)…"
swift build -c release --disable-sandbox

echo "==> 组装 ${APP_DIR}…"
rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

# 拷贝可执行文件
cp "${BUILD_DIR}/${APP_NAME}" "${APP_DIR}/Contents/MacOS/${APP_NAME}"
chmod +x "${APP_DIR}/Contents/MacOS/${APP_NAME}"

# 写入 Info.plist（LSUIElement=YES 纯菜单栏 App）
cat > "${APP_DIR}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>PayClock</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
</dict>
</plist>
PLIST

# 如存在图标则拷贝
if [ -f "AppIcon.icns" ]; then
    cp "AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"
fi

# 临时签名（ad-hoc），便于本机运行
codesign --force --deep --sign - "${APP_DIR}" 2>/dev/null || echo "(跳过签名)"

echo "==> 完成：$(pwd)/${APP_DIR}"
