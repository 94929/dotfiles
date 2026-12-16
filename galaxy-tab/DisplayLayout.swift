import CoreGraphics
import Foundation

struct Display: Codable, Equatable {
    let id: CGDirectDisplayID
    let x: Int32
    let y: Int32
    let mode: Int32
    let width: Int
    let height: Int
    let pixelWidth: Int
    let pixelHeight: Int
    let refresh: Double
    let mirror: CGDirectDisplayID
}

struct Layout: Codable {
    let main: CGDirectDisplayID
    let displays: [Display]
}

enum LayoutError: Error {
    case coreGraphics(CGError)
    case missingMode(CGDirectDisplayID)
    case topologyChanged
    case layoutChanged
    case invalidArguments
}

func check(_ result: CGError) throws {
    if result != .success { throw LayoutError.coreGraphics(result) }
}

func currentLayout(excluding target: CGDirectDisplayID) throws -> Layout {
    var count: UInt32 = 0
    try check(CGGetOnlineDisplayList(0, nil, &count))
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    try check(CGGetOnlineDisplayList(count, &ids, &count))
    let displays = try ids.prefix(Int(count)).filter { $0 != target }.sorted().map { id in
        let bounds = CGDisplayBounds(id)
        guard let mode = CGDisplayCopyDisplayMode(id) else { throw LayoutError.missingMode(id) }
        return Display(id: id, x: Int32(bounds.minX), y: Int32(bounds.minY),
                       mode: mode.ioDisplayModeID, width: mode.width, height: mode.height,
                       pixelWidth: mode.pixelWidth, pixelHeight: mode.pixelHeight,
                       refresh: mode.refreshRate, mirror: CGDisplayMirrorsDisplay(id))
    }
    return Layout(main: CGMainDisplayID(), displays: displays)
}

func restore(_ saved: Layout, target: CGDirectDisplayID, place: Bool) throws {
    let current = try currentLayout(excluding: target)
    guard current.displays.map(\.id) == saved.displays.map(\.id),
          let main = saved.displays.first(where: { $0.id == saved.main }) else {
        throw LayoutError.topologyChanged
    }
    let tabletMirrored = target != 0 && CGDisplayMirrorsDisplay(target) != 0
    if saved.main == current.main && current.displays == saved.displays && !place && !tabletMirrored {
        return
    }

    var config: CGDisplayConfigRef?
    try check(CGBeginDisplayConfiguration(&config))
    var committed = false
    defer { if !committed { CGCancelDisplayConfiguration(config) } }

    if tabletMirrored {
        try check(CGConfigureDisplayMirrorOfDisplay(config, target, kCGNullDirectDisplay))
    }
    for (before, now) in zip(saved.displays, current.displays) {
        if before.mirror != now.mirror {
            try check(CGConfigureDisplayMirrorOfDisplay(config, before.id, before.mirror))
        }
        if before.mode != now.mode || before.pixelWidth != now.pixelWidth || before.pixelHeight != now.pixelHeight {
            guard let mode = (CGDisplayCopyAllDisplayModes(before.id, nil) as? [CGDisplayMode])?
                .first(where: {
                    $0.ioDisplayModeID == before.mode && $0.width == before.width && $0.height == before.height &&
                    $0.pixelWidth == before.pixelWidth && $0.pixelHeight == before.pixelHeight &&
                    $0.refreshRate == before.refresh
                }) else { throw LayoutError.missingMode(before.id) }
            try check(CGConfigureDisplayWithDisplayMode(config, before.id, mode, nil))
        }
    }
    for display in [main] + saved.displays.filter({ $0.id != saved.main }) where display.mirror == 0 {
        try check(CGConfigureDisplayOrigin(config, display.id, display.x, display.y))
    }
    if place && target != 0 {
        let width = CGDisplayBounds(target).width
        let x = Double(main.x) + (Double(main.width) - width) / 2
        let bottom = saved.displays.filter {
            Double($0.x) < x + width && Double($0.x) + Double($0.width) > x
        }.map { Int($0.y) + $0.height }.max() ?? main.height
        try check(CGConfigureDisplayOrigin(config, target, Int32(x.rounded()), Int32(bottom)))
    }
    try check(CGCompleteDisplayConfiguration(config, .permanently))
    committed = true
}

do {
    let args = CommandLine.arguments
    guard args.count == 4 || args.count == 5, let target = CGDirectDisplayID(args[3]) else {
        throw LayoutError.invalidArguments
    }
    let path = URL(fileURLWithPath: args[2])
    switch args[1] {
    case "snapshot":
        let layout = try currentLayout(excluding: target)
        guard layout.displays.contains(where: { $0.id == layout.main }),
              !layout.displays.contains(where: { target != 0 && $0.mirror == target }) else {
            throw LayoutError.topologyChanged
        }
        try JSONEncoder().encode(layout).write(to: path)
    case "restore", "verify":
        let saved = try JSONDecoder().decode(Layout.self, from: Data(contentsOf: path))
        if args[1] == "restore" {
            try restore(saved, target: target, place: args.last == "place")
        } else {
            let now = try currentLayout(excluding: target)
            guard now.main == saved.main, now.displays == saved.displays,
                  target == 0 || (CGDisplayIsActive(target) != 0 && CGDisplayIsInMirrorSet(target) == 0) else {
                throw LayoutError.layoutChanged
            }
        }
    default:
        throw LayoutError.invalidArguments
    }
} catch {
    fputs("Display layout check failed: \(error)\n", stderr)
    exit(1)
}
