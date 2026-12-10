import AppKit
import MuxFinderCore
import SwiftUI

/// A native Host menu that stays in the form's tab order even with Keyboard navigation off.
struct NewSessionHostPicker: NSViewRepresentable {
  /// The enabled hosts offered by the form.
  let hosts: [HostConfig]
  /// The draft's selected host.
  @Binding var selection: UUID?
  /// Includes both the draft's busy state and the update installation's disabled state.
  @Environment(\.isEnabled) private var isEnabled

  /// Creates the native menu control.
  func makeNSView(context: Context) -> NewSessionHostButton {
    NewSessionHostButton(frame: .zero, pullsDown: false)
  }

  /// Keeps the menu, selection, enabled state and binding current.
  func updateNSView(_ button: NewSessionHostButton, context: Context) {
    button.configure(hosts: hosts, selection: selection, isEnabled: isEnabled)
    button.onSelection = { selection = $0 }
  }
}

/// An editing control: unlike an ordinary pop-up button it can take Tab focus regardless of
/// macOS's full keyboard access preference. AppKit still handles its menu and keyboard input.
final class NewSessionHostButton: NSPopUpButton {
  /// The hosts in menu order, including their stable identities (names need not be unique).
  private var hosts: [HostConfig] = []
  /// Writes a menu pick through the form's binding.
  var onSelection: ((UUID) -> Void)?

  /// Enabled, visible Host controls always participate in the key view loop.
  override var canBecomeKeyView: Bool {
    acceptsFirstResponder && !isHiddenOrHasHiddenAncestor
  }

  /// Disabled and empty menus cannot take focus.
  override var acceptsFirstResponder: Bool { isEnabled && numberOfItems > 0 }

  /// Refreshes the items only when the hosts change, preserving a menu during other edits.
  func configure(hosts: [HostConfig], selection: UUID?, isEnabled: Bool) {
    if self.hosts != hosts {
      self.hosts = hosts
      removeAllItems()
      for host in hosts {
        menu?.addItem(NSMenuItem(title: host.displayName, action: nil, keyEquivalent: ""))
      }
    }
    selectItem(at: hosts.firstIndex { $0.id == selection } ?? -1)
    self.isEnabled = isEnabled && !hosts.isEmpty
    target = self
    action = #selector(pickHost(_:))
    setAccessibilityLabel("Host")
  } // End of func configure(hosts:selection:isEnabled:)

  /// All native menu selections (keyboard, mouse and accessibility) use the same binding.
  @objc private func pickHost(_ sender: NSPopUpButton) {
    guard isEnabled, hosts.indices.contains(indexOfSelectedItem) else { return }
    onSelection?(hosts[indexOfSelectedItem].id)
  }
}
