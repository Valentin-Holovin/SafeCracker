#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

echo "Building SafeCracker (release)..."
swift build --disable-sandbox -c release

BIN_PATH="$PROJECT_DIR/.build/release/SafeCracker"
APP_DIR="$PROJECT_DIR/SafeCracker.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/SafeCracker"
chmod +x "$MACOS_DIR/SafeCracker"

# Generate a crisp low-poly app icon PNG & icns using CoreGraphics + ImageIO
cat > /tmp/safecracker_icon.swift <<'SWIFT'
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let resDir = CommandLine.arguments[1]

func renderIconPNGData(size: Int) -> Data? {
    let s = CGFloat(size)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    let rect = CGRect(x: s * 0.06, y: s * 0.06, width: s * 0.88, height: s * 0.88)
    let clipPath = CGPath(roundedRect: rect, cornerWidth: s * 0.21, cornerHeight: s * 0.21, transform: nil)
    ctx.addPath(clipPath)
    ctx.clip()

    let bgColors = [
        CGColor(red: 0.18, green: 0.22, blue: 0.31, alpha: 1.0),
        CGColor(red: 0.09, green: 0.11, blue: 0.16, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    }

    let center = CGPoint(x: s * 0.5, y: s * 0.5)
    func polyPath(radius: CGFloat, sides: Int) -> CGMutablePath {
        let p = CGMutablePath()
        for i in 0..<sides {
            let a = CGFloat(i) / CGFloat(sides) * .pi * 2 + .pi / CGFloat(sides)
            let pt = CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    ctx.addPath(polyPath(radius: s * 0.36, sides: 12))
    ctx.setFillColor(CGColor(red: 0.24, green: 0.29, blue: 0.39, alpha: 1.0))
    ctx.fillPath()

    ctx.addPath(polyPath(radius: s * 0.31, sides: 12))
    ctx.setStrokeColor(CGColor(red: 0.96, green: 0.75, blue: 0.26, alpha: 1.0))
    ctx.setLineWidth(max(1.5, s * 0.026))
    ctx.strokePath()

    ctx.addPath(polyPath(radius: s * 0.27, sides: 12))
    ctx.setFillColor(CGColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 1.0))
    ctx.fillPath()

    ctx.addPath(polyPath(radius: s * 0.13, sides: 8))
    ctx.setFillColor(CGColor(red: 0.96, green: 0.74, blue: 0.24, alpha: 1.0))
    ctx.fillPath()

    let tri = CGMutablePath()
    tri.move(to: CGPoint(x: center.x, y: center.y + s * 0.21))
    tri.addLine(to: CGPoint(x: center.x - s * 0.065, y: center.y + s * 0.34))
    tri.addLine(to: CGPoint(x: center.x + s * 0.065, y: center.y + s * 0.34))
    tri.closeSubpath()
    ctx.addPath(tri)
    ctx.setFillColor(CGColor(red: 0.96, green: 0.29, blue: 0.28, alpha: 1.0))
    ctx.fillPath()

    guard let image = ctx.makeImage() else { return nil }
    let out = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(out as CFMutableData, UTType.png.identifier as CFString, 1, nil) else { return nil }
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
    return out as Data
}

func bigEndianUInt32(_ v: UInt32) -> Data {
    var be = v.bigEndian
    return Data(bytes: &be, count: 4)
}

var body = Data()
for (tag, size) in [("ic08", 256), ("ic09", 512), ("ic10", 1024)] {
    if let png = renderIconPNGData(size: size) {
        body.append(tag.data(using: .ascii)!)
        body.append(bigEndianUInt32(UInt32(png.count + 8)))
        body.append(png)
    }
}

var icns = Data()
icns.append("icns".data(using: .ascii)!)
icns.append(bigEndianUInt32(UInt32(body.count + 8)))
icns.append(body)
try icns.write(to: URL(fileURLWithPath: resDir + "/AppIcon.icns"))
SWIFT

swift /tmp/safecracker_icon.swift "$RESOURCES_DIR"
rm -f /tmp/safecracker_icon.swift

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>SafeCracker</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.antigravity.safecracker</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>SafeCracker</string>
    <key>CFBundleDisplayName</key>
    <string>SafeCracker</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.3.0</string>
    <key>CFBundleVersion</key>
    <string>4</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true

echo "Built $APP_DIR successfully!"
