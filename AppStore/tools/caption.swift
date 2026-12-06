// Draws one caption as a transparent PNG: white text on a dark rounded pill.
// ffmpeg here has no text filter, so preview captions are overlaid as images.
// Usage: swift caption.swift "<text>" <canvas width> <font size> <out.png>
import AppKit
let a = CommandLine.arguments
let text = a[1], width = CGFloat(Double(a[2])!), fontSize = CGFloat(Double(a[3])!)
let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
let size = (text as NSString).size(withAttributes: attrs)
let padX = fontSize * 0.9, padY = fontSize * 0.55
let h = size.height + padY * 2
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(h), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let pill = NSRect(x: (width - size.width) / 2 - padX, y: 0, width: size.width + padX * 2, height: h)
NSColor(calibratedWhite: 0, alpha: 0.72).setFill()
NSBezierPath(roundedRect: pill, xRadius: h / 2, yRadius: h / 2).fill()
(text as NSString).draw(at: NSPoint(x: (width - size.width) / 2, y: padY), withAttributes: attrs)
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[4]))
