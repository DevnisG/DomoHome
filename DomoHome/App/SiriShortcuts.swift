import AppIntents
import Foundation

@MainActor
private func setSiriLights(_ on: Bool) async throws -> String {
    let controller = HomeController.shared
    await controller.bootstrapIfNeeded()
    let selection = UserDefaults.standard.string(forKey: SiriSettings.lightTargetKey) ?? SiriSettings.allLights
    let group = try SiriSettings.target(in: controller.lightGroups, selection: selection)
    return try await controller.performShortcut(group.map { .setGroup($0, on) } ?? .setAllLights(on))
}

struct TurnLightOnIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn on the light"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = try await setSiriLights(true)
        return .result(dialog: "\(message)")
    }
}

struct TurnLightOffIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn off the light"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = try await setSiriLights(false)
        return .result(dialog: "\(message)")
    }
}

struct OpenDoorIntent: AppIntent {
    static let title: LocalizedStringResource = "Open the door"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let controller = HomeController.shared
        let doorbell = controller.doorbell
        guard controller.lockConfigurationLoaded, doorbell.canUnlock,
              doorbell.macSession.sessionIsOnConsole(), let id = doorbell.snapshot.sessionID else {
            throw SiriCommandError.noRequest
        }
        if #available(macOS 15, *) {
            try await requestConfirmation(dialog: "Open the door for this doorbell request?")
        } else {
            try await requestConfirmation()
        }
        try Task.checkCancellation()
        guard doorbell.snapshot.sessionID == id, doorbell.canUnlock, doorbell.macSession.sessionIsOnConsole() else {
            throw SiriCommandError.noRequest
        }
        let message = try await controller.performShortcut(.doorUnlock, sessionID: id)
        return .result(dialog: "\(message)")
    }
}

struct DomoHomeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TurnLightOnIntent(), phrases: ["Turn on the light with \(.applicationName)"],
                    shortTitle: "Turn on the light", systemImageName: "lightbulb.fill")
        AppShortcut(intent: TurnLightOffIntent(), phrases: ["Turn off the light with \(.applicationName)"],
                    shortTitle: "Turn off the light", systemImageName: "lightbulb.slash")
        AppShortcut(intent: OpenDoorIntent(), phrases: ["Open the door with \(.applicationName)"],
                    shortTitle: "Open the door", systemImageName: "lock.open.fill")
    }
}
