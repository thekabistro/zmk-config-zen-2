// Menu bar cheat sheet for the Zen: a keyboard icon that draws every layer, read fresh from
// the keymap file's bindings each time the menu opens.
// Build: swiftc -O menubar/ZenLayout.swift -o ~/Applications/ZenLayout
// Preview without the menu bar: ZenLayout --png out.png [dark]
import AppKit

let keymapPath = NSHomeDirectory() + "/CODE/zmk-config-zen-2/config/corneish_zen.keymap"

struct LayerStyle { let title: String; let how: String; let color: NSColor }

let styles: [String: LayerStyle] = [
    "BASE": LayerStyle(title: "Base", how: "", color: .systemGray),
    "LOWER": LayerStyle(title: "Lower", how: "hold the right outer thumb key, or double-tap it to lock it on", color: .systemBlue),
    "RAISE": LayerStyle(title: "Raise", how: "hold Space", color: .systemOrange),
    "ADJUST": LayerStyle(title: "Adjust", how: "hold Lower and Space together", color: .systemPurple),
]

func style(_ layer: String) -> LayerStyle {
    styles[layer] ?? LayerStyle(title: layer.capitalized, how: "", color: .systemGray)
}

struct Key {
    var tap = ""
    var hold = ""            // what it does when held, if anything
    var layer: String? = nil // the layer it switches to
    var none = false
    var trans = false        // same as the Base layer
}

let names: [String: String] = [
    "TAB": "Tab", "ESC": "Esc", "BSPC": "Bksp", "DEL": "Del", "RET": "Enter", "SPACE": "Space",
    "LGUI": "Cmd", "RGUI": "Cmd", "MINUS": "-", "SQT": "'", "SEMI": ";", "GRAVE": "`", "COMMA": ",",
    "DOT": ".", "FSLH": "/", "BSLH": "\\", "EQUAL": "=", "LBKT": "[", "RBKT": "]", "LPAR": "(",
    "RPAR": ")", "PRCNT": "%", "PLUS": "+", "ASTRK": "*", "PG_UP": "PgUp", "PG_DN": "PgDn",
    "HOME": "Home", "END": "End", "UP": "↑", "DOWN": "↓", "LEFT": "←", "RIGHT": "→", "K_APP": "Menu",
    "C_MUTE": "Mute", "C_VOL_DN": "Vol −", "C_VOL_UP": "Vol +", "C_PREV": "Prev", "C_PP": "Play",
    "C_NEXT": "Next", "C_BRI_DN": "Bright −", "C_BRI_UP": "Bright +",
    "LSHFT": "Shift", "RSHFT": "Shift", "LCTRL": "Ctrl", "RCTRL": "Ctrl", "LALT": "Opt", "RALT": "Opt",
]
let shifted = ["N1": "!", "N2": "@", "N3": "#", "N4": "$", "N5": "%", "N6": "^", "N7": "&", "N8": "*", "N9": "(", "N0": ")"]

func label(_ code: String) -> String {
    if let name = names[code] { return name }
    if code.count == 2, code.hasPrefix("N"), let digit = code.last, digit.isNumber { return String(digit) }
    return code // letters and F-keys
}

func describe(_ entry: [String]) -> Key {
    let b = entry[0], p = Array(entry.dropFirst())
    if b.hasPrefix("AS(") {
        let code = String(b.dropFirst(3).dropLast())
        return Key(tap: label(code), hold: shifted[code] ?? "Shift")
    }
    switch (b, p.count) {
    case ("&kp", 1): return Key(tap: label(p[0]))
    case ("&mt", 2), ("&hs", 2): return Key(tap: label(p[1]), hold: label(p[0]))
    case ("&lt", 2): return Key(tap: label(p[1]), hold: style(p[0]).title, layer: p[0])
    case ("&mo", 1), ("&tog", 1), ("&to", 1): return Key(tap: style(p[0]).title, layer: p[0])
    case ("&td_lower", 0): return Key(tap: "Lower", layer: "LOWER")
    case ("&bt", 2) where p[0] == "BT_SEL": return Key(tap: "BT \((Int(p[1]) ?? 0) + 1)")
    case ("&bt", 1) where p[0] == "BT_CLR": return Key(tap: "Clear BT")
    case ("&out", 1): return Key(tap: p[0] == "OUT_USB" ? "USB" : "Bluetooth")
    case ("&studio_unlock", 0): return Key(tap: "Studio")
    case ("&bootloader", 0): return Key(tap: "Boot")
    case ("&sys_reset", 0): return Key(tap: "Restart")
    case ("&none", 0): return Key(none: true)
    case ("&trans", 0): return Key(trans: true)
    default: return Key(tap: String(b.dropFirst()))
    }
}

func parseLayers() -> [(name: String, keys: [Key])] {
    guard let text = try? String(contentsOfFile: keymapPath, encoding: .utf8) else { return [] }
    let re = try! NSRegularExpression(pattern: #"display-name\s*=\s*"([^"]+)";.*?bindings\s*=\s*<(.*?)>;"#,
                                      options: .dotMatchesLineSeparators)
    return re.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { m in
        let name = String(text[Range(m.range(at: 1), in: text)!])
        let body = text[Range(m.range(at: 2), in: text)!].split(separator: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: " ")
        var entries: [[String]] = []
        for token in body.split(whereSeparator: \.isWhitespace).map(String.init) {
            if token.hasPrefix("&") || token.hasPrefix("AS(") { entries.append([token]) }
            else if !entries.isEmpty { entries[entries.count - 1].append(token) }
        }
        return (name, entries.map(describe))
    }
}

let keyW: CGFloat = 50, keyH: CGFloat = 36, gap: CGFloat = 4, splitGap: CGFloat = 30
let margin: CGFloat = 16, headerH: CGFloat = 26, layerGap: CGFloat = 16, legendH: CGFloat = 34
let boardW = 12 * keyW + 10 * gap + splitGap
let boardH = 4 * keyH + 3 * gap

// Positions 0–35 are three rows of 12; 36–41 are the thumbs, under the three inner columns of each half.
func keyRect(_ i: Int, _ origin: NSPoint) -> NSRect {
    let (row, col) = i < 36 ? (i / 12, i % 12) : (3, i - 33)
    let x = origin.x + CGFloat(col) * (keyW + gap) + (col >= 6 ? splitGap - gap : 0)
    return NSRect(x: x, y: origin.y + CGFloat(row) * (keyH + gap), width: keyW, height: keyH)
}

func drawText(_ s: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, in r: NSRect) {
    var attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
    var textSize = (s as NSString).size(withAttributes: attrs)
    var pt = size
    while textSize.width > r.width - 6 && pt > 7 {
        pt -= 0.5
        attrs[.font] = NSFont.systemFont(ofSize: pt, weight: weight)
        textSize = (s as NSString).size(withAttributes: attrs)
    }
    (s as NSString).draw(at: NSPoint(x: r.midX - textSize.width / 2, y: r.midY - textSize.height / 2), withAttributes: attrs)
}

final class SheetView: NSView {
    static let size = NSSize(width: 2 * margin + boardW, height: margin + 4 * (headerH + boardH + layerGap) + legendH)
    let layers = parseLayers()
    var background = false
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        if background { NSColor.windowBackgroundColor.setFill(); bounds.fill() }
        guard let base = layers.first?.keys else {
            drawText("Couldn't read \(keymapPath)", size: 12, weight: .regular, color: .labelColor, in: bounds)
            return
        }
        var y = margin
        for layer in layers {
            let st = style(layer.name)
            st.color.setFill()
            NSBezierPath(ovalIn: NSRect(x: margin, y: y + 5, width: 11, height: 11)).fill()
            let heading = NSMutableAttributedString(string: st.title, attributes: [.font: NSFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: NSColor.labelColor])
            if !st.how.isEmpty {
                heading.append(NSAttributedString(string: "   " + st.how, attributes: [.font: NSFont.systemFont(ofSize: 12.5), .foregroundColor: NSColor.secondaryLabelColor]))
            }
            heading.draw(at: NSPoint(x: margin + 18, y: y + 1))
            y += headerH

            // The keys you're holding to be on this layer.
            let held = Set(base.indices.filter { i in
                guard let to = base[i].layer else { return false }
                return to == layer.name || (layer.name == "ADJUST" && (to == "LOWER" || to == "RAISE"))
            })
            for (i, key) in layer.keys.enumerated() where i < base.count {
                drawKey(key, base: base[i], held: held.contains(i), color: st.color, in: keyRect(i, NSPoint(x: margin, y: y)))
            }
            y += boardH + layerGap
        }
        drawText("Small text: what the key does when held.   Coloured key: the one you're holding for that layer.   Faded: same as Base.",
                 size: 11.5, weight: .regular, color: .secondaryLabelColor, in: NSRect(x: margin, y: y - 6, width: boardW, height: legendH - 10))
    }

    func drawKey(_ key: Key, base: Key, held: Bool, color: NSColor, in r: NSRect) {
        let path = NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6)
        if key.none && !held {
            NSColor.separatorColor.setStroke()
            path.setLineDash([3, 3], count: 2, phase: 0)
            path.stroke()
            return
        }
        var tap = key.tap, hold = key.hold, layer = key.layer, tapColor = NSColor.labelColor
        if key.trans {
            tap = base.tap; hold = base.hold; layer = base.layer
            tapColor = .tertiaryLabelColor
        }
        if held { hold = "held"; tapColor = .labelColor }
        let fill = held ? color.withAlphaComponent(0.5)
            : layer.map { style($0).color.withAlphaComponent(0.2) } ?? NSColor.labelColor.withAlphaComponent(0.07)
        fill.setFill()
        path.fill()
        if hold.isEmpty {
            drawText(tap, size: 13, weight: .medium, color: tapColor, in: r)
        } else {
            drawText(tap, size: 13, weight: .medium, color: tapColor, in: NSRect(x: r.minX, y: r.minY + 1, width: r.width, height: r.height * 0.62))
            let holdColor: NSColor = held ? .labelColor : key.trans ? .tertiaryLabelColor : layer.map { style($0).color } ?? .secondaryLabelColor
            drawText(hold, size: 9.5, weight: .regular, color: holdColor, in: NSRect(x: r.minX, y: r.minY + r.height * 0.58, width: r.width, height: r.height * 0.38))
        }
    }
}

// Scaled down if it wouldn't fit on the screen.
func sheetView() -> NSView {
    let view = SheetView(frame: NSRect(origin: .zero, size: SheetView.size))
    let available = (NSScreen.main?.visibleFrame.height ?? 2000) - 40
    if SheetView.size.height > available {
        let scale = available / SheetView.size.height
        view.setFrameSize(NSSize(width: SheetView.size.width * scale, height: available))
        view.setBoundsSize(SheetView.size)
    }
    return view
}

final class Controller: NSObject, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let menu = NSMenu()

    override init() {
        super.init()
        item.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Zen layout")
        menu.delegate = self
        item.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let sheet = NSMenuItem()
        sheet.view = sheetView()
        menu.addItem(sheet)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }
}

let args = CommandLine.arguments
if args.count >= 3 && args[1] == "--png" {
    let view = SheetView(frame: NSRect(origin: .zero, size: SheetView.size))
    view.background = true
    view.appearance = NSAppearance(named: args.count > 3 && args[3] == "dark" ? .darkAqua : .aqua)
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = Controller()
app.run()
