// Renders one line of caption text on a transparent WxH PNG, for ffmpeg to overlay on an
// app preview (Apple allows textual overlays on a full-screen capture; nothing else).
//   preview-caption <out.png> <w> <h> "<text>"
import AppKit
let a = CommandLine.arguments
guard a.count == 5, let w = Int(a[2]), let h = Int(a[3]) else { print("usage: preview-caption out.png w h text"); exit(1) }
let image = NSImage(size: NSSize(width: w, height: h), flipped: true) { rect in
    let size = CGFloat(w) / 19
    let font = NSFont(name: "ArialRoundedMTBold", size: size) ?? NSFont.boldSystemFont(ofSize: size)
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.55); shadow.shadowBlurRadius = size / 5; shadow.shadowOffset = NSSize(width: 0, height: -size / 12)
    let para = NSMutableParagraphStyle(); para.alignment = .center; para.lineBreakMode = .byWordWrapping
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white, .shadow: shadow, .paragraphStyle: para]
    let text = NSAttributedString(string: a[4], attributes: attrs)
    let box = text.boundingRect(with: NSSize(width: CGFloat(w) * 0.86, height: CGFloat(h)), options: [.usesLineFragmentOrigin])
    text.draw(with: NSRect(x: CGFloat(w) * 0.07, y: CGFloat(h) * 0.055, width: CGFloat(w) * 0.86, height: box.height + size), options: [.usesLineFragmentOrigin])
    return true
}
guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else { exit(2) }
try! png.write(to: URL(fileURLWithPath: a[1]))
