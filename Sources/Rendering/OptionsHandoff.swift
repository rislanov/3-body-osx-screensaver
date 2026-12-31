import AppKit

/// A login-session hint between the sandboxed Options host and Preview.
/// The dedicated board is separate from the user's copy/paste clipboard.
enum OptionsHandoff {
  private static let type = NSPasteboard.PasteboardType("studio.threebody.options.v1")
  static let board = NSPasteboard(name: NSPasteboard.Name(
    CommandLine.arguments.contains("--lifecycle-test") ? SaverSettings.lifecycleID : type.rawValue))

  static func send(_ config: SaverSettings.Configuration) {
    guard let data = try? JSONEncoder().encode(config) else { return }
    board.prepareForNewContents(with: .currentHostOnly)
    _ = board.setData(data, forType: type)
  }

  static func saveDraft(_ value: Settings, in defaults: UserDefaults) -> SaverSettings.Preview {
    SaverSettings.current.saveDraft(value, in: defaults, options: board.data(forType: type))
  }

  static func preview(in defaults: UserDefaults) -> SaverSettings.Preview {
    SaverSettings.current.preview(in: defaults, options: board.data(forType: type))
  }
}
