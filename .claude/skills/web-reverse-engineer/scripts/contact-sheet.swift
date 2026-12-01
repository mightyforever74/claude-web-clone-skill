// Contact sheet: sheet.swift <input> <output.png> <cols> <thumbWidth> <t1> <t2> ...
import AVFoundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
let input = URL(fileURLWithPath: a[1])
let output = URL(fileURLWithPath: a[2])
let cols = Int(a[3])!
let tw = CGFloat(Double(a[4])!)
let times = a[5...].map { Double($0)! }

let asset = AVURLAsset(url: input)
let gen = AVAssetImageGenerator(asset: asset)
gen.appliesPreferredTrackTransform = true
gen.requestedTimeToleranceBefore = CMTime(seconds: 1, preferredTimescale: 600)
gen.requestedTimeToleranceAfter = CMTime(seconds: 1, preferredTimescale: 600)
gen.maximumSize = CGSize(width: tw * 2, height: tw * 4)

var images: [(Double, CGImage)] = []
for t in times {
  if let img = try? gen.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil) {
    images.append((t, img))
  }
}
guard let first = images.first else { fatalError("no frames") }
let ratio = CGFloat(first.1.height) / CGFloat(first.1.width)
let th = (tw * ratio).rounded()
let rows = Int(ceil(Double(images.count) / Double(cols)))
let pad: CGFloat = 4
let W = Int(CGFloat(cols) * (tw + pad) + pad)
let H = Int(CGFloat(rows) * (th + pad) + pad)
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.setFillColor(CGColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
for (i, (t, img)) in images.enumerated() {
  let c = i % cols, r = i / cols
  let x = pad + CGFloat(c) * (tw + pad)
  let y = CGFloat(H) - (pad + CGFloat(r + 1) * (th + pad)) + pad
  ctx.draw(img, in: CGRect(x: x, y: y, width: tw, height: th))
  let label = String(format: " %.0fs ", t) as CFString
  let font = CTFontCreateWithName("Helvetica-Bold" as CFString, 14, nil)
  let attrs = [kCTFontAttributeName: font,
               kCTForegroundColorAttributeName: CGColor(red: 1, green: 1, blue: 0, alpha: 1)] as CFDictionary
  let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, label, attrs)!)
  ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.75))
  ctx.fill(CGRect(x: x, y: y + th - 20, width: 64, height: 20))
  ctx.textPosition = CGPoint(x: x + 2, y: y + th - 16)
  CTLineDraw(line, ctx)
}
let dest = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("wrote \(output.path) \(W)x\(H) frames=\(images.count)")
