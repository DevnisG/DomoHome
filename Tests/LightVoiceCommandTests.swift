import XCTest

final class LightVoiceCommandTests: XCTestCase {
    private let groups = [
        LightGroup(id: "kitchen", title: "Cocina", lights: []),
        LightGroup(id: "living", title: "Living", lights: []),
        LightGroup(id: "hall", title: "Recibidor", lights: [])
    ]

    func testSpanishCommands() {
        for phrase in ["¡Prendé la luz de la cocina!", "Encendé cocina", "Enciende las luces de cocina."] {
            XCTAssertEqual(LightVoiceCommand.parse(phrase, groups: groups, language: .spanish),
                           LightVoiceCommand(operation: .turnOn, target: .group("kitchen")))
        }
        XCTAssertEqual(LightVoiceCommand.parse("Apagá la luz del living", groups: groups, language: .spanish),
                       LightVoiceCommand(operation: .turnOff, target: .group("living")))
        XCTAssertEqual(LightVoiceCommand.parse("Alterná todas las luces", groups: groups, language: .spanish),
                       LightVoiceCommand(operation: .toggle, target: .all))
    }

    func testEnglishCommands() {
        XCTAssertEqual(LightVoiceCommand.parse("Turn off the living lights", groups: groups, language: .english),
                       LightVoiceCommand(operation: .turnOff, target: .group("living")))
        XCTAssertEqual(LightVoiceCommand.parse("Turn on all the lights", groups: groups, language: .english),
                       LightVoiceCommand(operation: .turnOn, target: .all))
        XCTAssertEqual(LightVoiceCommand.parse("Toggle living", groups: groups, language: .english),
                       LightVoiceCommand(operation: .toggle, target: .group("living")))
    }

    func testAmbiguousOrUnknownCommandsDoNothing() {
        let duplicates = groups + [LightGroup(id: "other", title: "COCÍNA", lights: []),
                                   LightGroup(id: "alias", title: "Todas", lights: [])]
        for phrase in ["Apaga cocina", "Encendé todas", "Apaga el patio", "Abrí la cerradura",
                       "No apagues el living", "Apagar", "Apagá living y prendé cocina", "Toggle living", ""] {
            XCTAssertNil(LightVoiceCommand.parse(phrase, groups: duplicates, language: .spanish))
        }
        XCTAssertNil(LightVoiceCommand.parse("Turn on all lights", groups: [], language: .english))
        XCTAssertNil(LightVoiceCommand.parse("Unlock the door", groups: groups, language: .english))
    }
}

final class SiriSettingsTests: XCTestCase {
    private func light(_ id: String, group: String) -> LightConfiguration {
        LightConfiguration(name: id, deviceID: id, ip: "", localKey: "", version: 3.3, displayName: id, group: group)
    }

    func testSiriUsesOnlySelectedGroupAndFailsIfItDisappears() throws {
        let first = LightGroup(id: "first", title: "First", lights: [light("fixture-a", group: "First")])
        let second = LightGroup(id: "second", title: "Second", lights: [light("fixture-b", group: "Second")])
        XCTAssertNil(try SiriSettings.target(in: [first, second], selection: SiriSettings.allLights))
        XCTAssertEqual(try SiriSettings.target(in: [first, second], selection: second.shortcutActionID), second.id)
        XCTAssertThrowsError(try SiriSettings.target(in: [first], selection: second.shortcutActionID))
        XCTAssertThrowsError(try SiriSettings.target(in: [], selection: SiriSettings.allLights))
    }

    func testUnavailableLightsKeepTheirMenuNamesAndBindings() {
        let lights = [light("fixture-a", group: "Hall"), light("fixture-b", group: "Hall")]
        let document = ConfigurationDocument(lights: lights.reversed().map {
            StoredLight(deviceID: $0.id, ip: "", version: 3.3, displayName: $0.name, group: "Hall", credentialReference: "")
        })
        XCTAssertEqual(document.menuGroups.count, 1)
        XCTAssertEqual(document.menuGroups.first?.title, "Hall")
        XCTAssertEqual(document.menuGroups.first?.shortcutID, LightGroup(id: "group:hall", title: "Hall", lights: lights).shortcutActionID)
    }
}
