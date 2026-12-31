import AppKit
import SwiftUI

@main
struct DomoHomeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let controller = HomeController.shared
    private let shortcutManager = GlobalShortcutManager()
    private var statusItem: NSStatusItem?
    private var controlPanel: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        shortcutManager.configure(controller: controller)
        controller.onDoorbellInteraction = { [weak self] in self?.openControlPanel() }
        controller.startDoorbellService()
        DomoHomeShortcuts.updateAppShortcutParameters()
        configureStatusItem()
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = icon
        }
        Task { await controller.bootstrapIfNeeded() }
        if LaunchPresentation.shouldShowPanel {
            openControlPanel()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        false
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
        false
    }

    private func openControlPanel() {
        let window: NSWindow
        if let controlPanel {
            window = controlPanel
        } else {
            let content = ContentView(appDelegate: self)
                .environmentObject(controller)
                .environmentObject(shortcutManager)
            window = NSWindow(contentViewController: NSHostingController(rootView: content))
            window.title = "DomoHome"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isRestorable = false
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.setContentSize(NSSize(width: 780, height: 520))
            window.center()
            controlPanel = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        shortcutManager.cancelRecording()
        controlPanel = nil
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller.voiceCommands.cancel()
        controller.doorbell.stop()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if menu === statusItem?.menu {
            menu.addItem(MenuBarHeader.menuItem())
            menu.addItem(.separator())
        }

        let ready = !controller.isBusy && !controller.isLaunching
        let lightsReady = ready && !controller.lightGroups.isEmpty
        let lockReady = ready && controller.lockConfigurationLoaded
        let listening = controller.voiceCommands.isActive
        menu.addItem(menuItem(L10n.text(listening ? "Cancelar comando de voz" : "Comando de voz"),
                              symbol: listening ? "mic.slash" : "mic.fill", action: #selector(toggleVoiceCommand(_:)),
                              shortcuts: ["lights.voice"], enabled: listening || lightsReady))
        menu.addItem(menuItem(L10n.text("Siri y Atajos…"), symbol: "waveform", action: #selector(showSiri(_:))))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem.sectionHeader(title: L10n.text("Todas las luces")))
        menu.addItem(menuItem(L10n.text("Alternar todas"), symbol: "power", action: #selector(toggleAllLights(_:)),
                              shortcuts: ["lights.toggle"], enabled: lightsReady))
        menu.addItem(menuItem(L10n.text("Encender todas"), symbol: "sun.max.fill",
                              action: #selector(turnAllLightsOn(_:)), enabled: lightsReady))
        menu.addItem(menuItem(L10n.text("Apagar todas"), symbol: "moon.fill",
                              action: #selector(turnAllLightsOff(_:)), enabled: lightsReady))

        for group in controller.menuLightGroups {
            menu.addItem(.separator())
            menu.addItem(NSMenuItem.sectionHeader(title: group.title))
            menu.addItem(menuItem(L10n.text("Alternar"), symbol: "sun.max.fill",
                                  action: #selector(toggleLightGroup(_:)), representedObject: group.id,
                                  shortcuts: [group.shortcutID], enabled: lightsReady))
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem.sectionHeader(title: L10n.text("Cerradura")))
        menu.addItem(menuItem(L10n.text("Abrir"), symbol: "lock.open.fill", action: #selector(unlockDoor(_:)),
                              shortcuts: ["door.unlock", "door.wait"], enabled: lockReady && controller.doorbell.canUnlock))
        menu.addItem(menuItem(L10n.text("Consultar"), symbol: "info.circle",
                              action: #selector(checkDoor(_:)), enabled: lockReady))
        menu.addItem(.separator())
        menu.addItem(menuItem(
            L10n.text("Mostrar"),
            symbol: "house",
            action: #selector(showHome(_:))
        ))
        menu.addItem(menuItem(
            L10n.text("Ajustes"),
            symbol: "slider.horizontal.3",
            action: #selector(showSettings(_:))
        ))
        menu.addItem(menuItem(
            L10n.text("Salir"),
            symbol: "xmark",
            action: #selector(quit(_:))
        ))
    }

    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
        for entry in menu.items {
            (entry.view as? MenuItemRowView)?.setHighlighted(entry === item)
        }
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(named: NSImage.Name("MenuBarMark"))
                ?? NSImage(systemSymbolName: "house.fill", accessibilityDescription: "DomoHome")
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageOnly
            button.toolTip = "DomoHome"
        }

        item.menu = makeActionMenu()
        statusItem = item
    }

    func makeActionMenu() -> NSMenu {
        let menu = NSMenu(title: "DomoHome")
        menu.autoenablesItems = false
        menu.showsStateColumn = false
        menu.delegate = self
        return menu
    }

    private func menuItem(
        _ title: String,
        symbol: String,
        action: Selector,
        representedObject: Any? = nil,
        shortcuts: [String] = [],
        enabled: Bool = true
    ) -> NSMenuItem {
        let item = ActionMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.representedObject = representedObject
        item.isEnabled = enabled
        let keys = shortcuts.compactMap { shortcutManager.binding(for: $0)?.displayName }.joined(separator: "  /  ")
        item.view = MenuItemRowView(title: title, symbol: symbol, shortcut: keys)
        return item
    }

    @objc private func showSiri(_ sender: NSMenuItem) {
        controller.showSiriSettings = true
        showSettings(sender)
    }

    @objc private func toggleAllLights(_ sender: NSMenuItem) {
        controller.run(.toggleAllLights)
    }

    @objc private func checkDoor(_ sender: NSMenuItem) {
        controller.run(.doorStatus)
    }

    @objc private func toggleVoiceCommand(_ sender: NSMenuItem) {
        controller.voiceCommands.toggle()
    }

    @objc private func toggleLightGroup(_ sender: NSMenuItem) {
        guard let groupID = sender.representedObject as? String else { return }
        controller.run(.toggleGroup(groupID))
    }

    @objc private func turnAllLightsOn(_ sender: NSMenuItem) {
        controller.run(.setAllLights(true))
    }

    @objc private func turnAllLightsOff(_ sender: NSMenuItem) {
        controller.run(.setAllLights(false))
    }

    @objc private func unlockDoor(_ sender: NSMenuItem) {
        controller.run(.doorUnlock)
    }

    @objc private func showHome(_ sender: NSMenuItem) {
        controller.page = .home
        openControlPanel()
    }

    @objc private func showSettings(_ sender: NSMenuItem) {
        controller.page = .settings
        openControlPanel()
    }

    @objc private func quit(_ sender: NSMenuItem) {
        NSApplication.shared.terminate(nil)
    }
}

extension Bundle {
    var appVersion: String {
        "v" + (object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0")
    }
}
