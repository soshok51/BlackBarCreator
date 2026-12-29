import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let appearance = FlutterMethodChannel(
      name: "blackbar/appearance", binaryMessenger: flutterViewController.engine.binaryMessenger)
    appearance.setMethodCallHandler { call, result in
      guard call.method == "accent" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let color = NSColor.controlAccentColor.usingColorSpace(.sRGB) else {
        result(nil)
        return
      }
      let red = Int((color.redComponent * 255).rounded())
      let green = Int((color.greenComponent * 255).rounded())
      let blue = Int((color.blueComponent * 255).rounded())
      result((red << 16) | (green << 8) | blue)
    }

    super.awakeFromNib()
  }
}
