// Draws the graphics for the promo video as PNGs (ffmpeg here has no text
// filter): lower-third captions and the end card, in ReWatch's colours.
//   swift promo-graphics.swift caption "<text>" <width> <height> <out.png>
//   swift promo-graphics.swift endcard <icon.png> <width> <height> <out.png>
import AppKit

let a = CommandLine.arguments
let W = CGFloat(Double(a[3])!), H = CGFloat(Double(a[4])!)
let glow = NSColor(srgbRed: 0xAD/255, green: 1, blue: 1, alpha: 1)
let rose = NSColor(srgbRed: 0x9B/255, green: 0x66/255, blue: 0x6B/255, alpha: 1)

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
let cg = ctx.cgContext

func centred(_ text: String, font: NSFont, colour: NSColor, y: CGFloat, kern: CGFloat = 0) -> CGSize {
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: colour, .kern: kern]
    let size = (text as NSString).size(withAttributes: attrs)
    (text as NSString).draw(at: NSPoint(x: (W - size.width) / 2, y: y), withAttributes: attrs)
    return size
}

if a[1] == "caption" {
    // A full-frame transparent image: a dark fade rising from the bottom
    // edge so white text stays readable over any film frame, the caption,
    // and a short accent line in the app's cyan above it. The text sits
    // above the player's seek bar, which stays visible underneath.
    let fade = NSGradient(colors: [NSColor(white: 0, alpha: 0.78), NSColor(white: 0, alpha: 0.45), NSColor(white: 0, alpha: 0)],
                          atLocations: [0, 0.55, 1], colorSpace: .deviceRGB)!
    fade.draw(in: NSRect(x: 0, y: 0, width: W, height: H * 0.42), angle: 90)
    let font = NSFont.systemFont(ofSize: H * 0.058, weight: .bold)
    let size = centred(a[2], font: font, colour: .white, y: H * 0.165, kern: 0.5)
    glow.setFill()
    NSBezierPath(roundedRect: NSRect(x: (W - 84) / 2, y: H * 0.165 + size.height + 16, width: 84, height: 7),
                 xRadius: 3.5, yRadius: 3.5).fill()
} else {
    // End card: the icon's own sky (rose, lit from the centre), the icon,
    // the name and the promise.
    let sky = NSGradient(colors: [NSColor(srgbRed: 0xB5/255, green: 0x86/255, blue: 0x8A/255, alpha: 1), rose,
                                  NSColor(srgbRed: 0x5A/255, green: 0x34/255, blue: 0x39/255, alpha: 1)],
                         atLocations: [0, 0.5, 1], colorSpace: .deviceRGB)!
    sky.draw(fromCenter: NSPoint(x: W / 2, y: H * 0.6), radius: 0, toCenter: NSPoint(x: W / 2, y: H * 0.6),
             radius: W * 0.75, options: [.drawsAfterEndingLocation])
    let side = H * 0.34
    let box = NSRect(x: (W - side) / 2, y: H * 0.50, width: side, height: side)
    let icon = NSImage(contentsOfFile: a[2])!
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -14), blur: 44, color: NSColor(white: 0, alpha: 0.45).cgColor)
    NSBezierPath(roundedRect: box, xRadius: side * 0.225, yRadius: side * 0.225).fill()
    cg.restoreGState()
    cg.saveGState()
    NSBezierPath(roundedRect: box, xRadius: side * 0.225, yRadius: side * 0.225).addClip()
    icon.draw(in: box)
    cg.restoreGState()
    _ = centred("ReWatch", font: .systemFont(ofSize: H * 0.115, weight: .heavy), colour: glow, y: H * 0.31, kern: 1)
    _ = centred("No account.  No ads.  No tracking.", font: .systemFont(ofSize: H * 0.043, weight: .medium),
                colour: .white, y: H * 0.225, kern: 0.5)
}
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a.last!))
