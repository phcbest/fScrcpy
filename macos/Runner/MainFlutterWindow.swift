import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let targetSize = NSSize(width: 1180, height: 760)
    self.contentViewController = flutterViewController
    self.setContentSize(targetSize)
    self.minSize = NSSize(width: 920, height: 620)
    self.title = "fScrcpy"
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
