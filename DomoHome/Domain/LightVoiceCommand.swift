import Foundation

struct LightVoiceCommand: Equatable {
    enum Operation: Equatable {
        case turnOn, turnOff, toggle
    }

    enum Target: Hashable {
        case all
        case group(String)
    }

    let operation: Operation
    let target: Target

    static func parse(_ transcript: String, groups: [LightGroup], language: AppLanguage) -> Self? {
        guard !groups.isEmpty else { return nil }
        let phrase = normalize(transcript)
        let verbs: [String: Operation]
        let all: [String]
        let prefixes: [String]
        switch language {
        case .spanish:
            verbs = ["prende": .turnOn, "prender": .turnOn, "enciende": .turnOn,
                     "encende": .turnOn, "encender": .turnOn, "apaga": .turnOff,
                     "apagar": .turnOff, "alterna": .toggle, "alternar": .toggle]
            all = ["todas las luces", "todas", "las luces"]
            prefixes = ["la ", "el ", "las ", "luz de ", "la luz de ", "la luz del ",
                        "la luz de la ", "las luces de ", "las luces del ", "las luces de la "]
        case .english:
            verbs = ["turn on": .turnOn, "turn off": .turnOff, "toggle": .toggle]
            all = ["all lights", "all the lights", "the lights"]
            prefixes = ["the "]
        }
        guard let (verb, operation) = verbs.first(where: { phrase.hasPrefix($0.key + " ") }) else { return nil }
        let name = String(phrase.dropFirst(verb.count + 1))
        var matches: Set<Target> = all.contains(name) ? [.all] : []
        for group in groups {
            let title = normalize(group.title)
            guard !title.isEmpty else { continue }
            var names = [title] + prefixes.map { $0 + title }
            if language == .english {
                names += names.flatMap { [$0 + " light", $0 + " lights"] }
            }
            if names.contains(name) { matches.insert(.group(group.id)) }
        }
        guard matches.count == 1, let target = matches.first else { return nil }
        return Self(operation: operation, target: target)
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }
}
