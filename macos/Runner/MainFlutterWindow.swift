import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow, NSDraggingDestination {
  private var fileDropChannel: FlutterMethodChannel?
  private var hasValidFileDrag = false
  private var lastDragPoint: NSPoint = .zero

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let targetSize = NSSize(width: 1180, height: 760)
    self.contentViewController = flutterViewController
    self.setContentSize(targetSize)
    self.minSize = NSSize(width: 920, height: 620)
    self.title = "fScrcpy"
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    self.fileDropChannel = FlutterMethodChannel(
      name: "fscrcpy/file_drop",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    self.registerForDraggedTypes([.fileURL])

    super.awakeFromNib()
  }

  private func extractDraggedPaths(_ sender: NSDraggingInfo) -> [String] {
    guard let urls = sender.draggingPasteboard.readObjects(
      forClasses: [NSURL.self],
      options: [.urlReadingFileURLsOnly: true]
    ) as? [URL] else {
      return []
    }
    return urls.map { $0.path }
  }

  private func logicalLocation(_ sender: NSDraggingInfo) -> (Double, Double) {
    if let view = self.contentView {
      let local = view.convert(sender.draggingLocation, from: nil)
      let y = view.isFlipped ? local.y : (view.bounds.height - local.y)
      return (Double(local.x), Double(max(0, y)))
    }
    let loc = sender.draggingLocation
    return (Double(loc.x), Double(max(0, self.contentLayoutRect.height - loc.y)))
  }

  func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    let paths = extractDraggedPaths(sender)
    guard !paths.isEmpty else {
      hasValidFileDrag = false
      return []
    }
    hasValidFileDrag = true
    lastDragPoint = sender.draggingLocation
    let (x, y) = logicalLocation(sender)
    fileDropChannel?.invokeMethod("onDragEntered", arguments: [
      "paths": paths,
      "x": x,
      "y": y,
    ])
    return .copy
  }

  func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
    guard hasValidFileDrag else {
      return []
    }
    let loc = sender.draggingLocation
    if abs(loc.x - lastDragPoint.x) >= 2.0 || abs(loc.y - lastDragPoint.y) >= 2.0 {
      lastDragPoint = loc
      let (x, y) = logicalLocation(sender)
      fileDropChannel?.invokeMethod("onDragUpdated", arguments: [
        "x": x,
        "y": y,
      ])
    }
    return .copy
  }

  func draggingExited(_ sender: NSDraggingInfo?) {
    if hasValidFileDrag {
      hasValidFileDrag = false
      fileDropChannel?.invokeMethod("onDragExited", arguments: nil)
    }
  }

  func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    let wasValid = hasValidFileDrag
    hasValidFileDrag = false
    let paths = extractDraggedPaths(sender)
    guard !paths.isEmpty else {
      if wasValid {
        fileDropChannel?.invokeMethod("onDragExited", arguments: nil)
      }
      return false
    }
    let (x, y) = logicalLocation(sender)
    fileDropChannel?.invokeMethod("onDragDropped", arguments: [
      "paths": paths,
      "x": x,
      "y": y,
    ])
    return true
  }
}
