import Foundation

enum SiriSettings {
    static let lightTargetKey = "domoHomeSiriLightTarget"
    static let allLights = "all"

    static func target(in groups: [LightGroup], selection: String) throws -> String? {
        guard !groups.isEmpty else { throw SiriCommandError.noLights }
        if selection == allLights { return nil }
        guard let group = groups.first(where: { $0.shortcutActionID == selection }) else {
            throw SiriCommandError.missingGroup
        }
        return group.id
    }
}

enum SiriCommandError: LocalizedError {
    case noLights, missingGroup, busy, noRequest, failed

    var errorDescription: String? {
        switch self {
        case .noLights: L10n.text("No hay luces disponibles. Revisá los dispositivos en DomoHome.")
        case .missingGroup: L10n.text("Volvé a elegir las luces en Siri y Atajos.")
        case .busy: L10n.text("DomoHome está ocupado. Probá de nuevo.")
        case .noRequest: L10n.text("No hay una solicitud vigente o la sesión de macOS no está disponible.")
        case .failed: L10n.text("DomoHome no pudo confirmar la operación.")
        }
    }
}
