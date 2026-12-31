import AppKit
import AVFoundation
import Speech
import SwiftUI

@MainActor
final class VoiceCommandManager {
    private weak var controller: HomeController?
    private let session = MacSessionAvailability()
    private var requestID: UUID?
    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognition: SFSpeechRecognitionTask?
    private var timeout: Task<Void, Never>?
    private var silence: Task<Void, Never>?
    private var panel: NSPanel?

    var isActive: Bool { requestID != nil }

    init(controller: HomeController) {
        self.controller = controller
        session.onUnavailable = { [weak self] in self?.cancel() }
    }

    func toggle() {
        let wasActive = isActive
        cancel()
        guard !wasActive, let controller, !controller.lightGroups.isEmpty, session.beginInteraction() else { return }
        guard !controller.isBusy, !controller.isLaunching else {
            finish("DomoHome está ocupado. Probá de nuevo.")
            return
        }
        let id = UUID()
        requestID = id
        show("Preparando el micrófono…")
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            Task { @MainActor [weak self] in
                guard let self, requestID == id else { return }
                guard status == .authorized else {
                    finish("Permití el reconocimiento de voz en Ajustes del Sistema.")
                    return
                }
                let allowed = await AVCaptureDevice.requestAccess(for: .audio)
                guard requestID == id else { return }
                guard allowed else {
                    finish("Permití el micrófono en Ajustes del Sistema.")
                    return
                }
                listen(id: id, language: AppLanguage.current)
            }
        }
    }

    private func listen(id: UUID, language: AppLanguage) {
        guard session.isAvailable(), let controller else { cancel(); return }
        let locales = language == .spanish ? ["es-AR", "es-MX", "es-ES"] : ["en-US", "en-GB"]
        guard let recognizer = locales.lazy.compactMap({ SFSpeechRecognizer(locale: Locale(identifier: $0)) })
            .first(where: { $0.supportsOnDeviceRecognition && $0.isAvailable }) else {
            finish("El reconocimiento local no está disponible para este idioma.")
            return
        }

        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            finish("No se pudo iniciar el micrófono.")
            return
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.contextualStrings = controller.lightGroups.prefix(50).map(\.title)
        self.engine = engine
        self.request = request
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        do {
            engine.prepare()
            try engine.start()
        } catch {
            finish("No se pudo iniciar el micrófono.")
            return
        }

        show("Escuchando…")
        recognition = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal == true
            Task { @MainActor [weak self] in
                guard let self, requestID == id else { return }
                guard error == nil, let text else {
                    finish("No reconocí el comando de luces.")
                    return
                }
                if isFinal {
                    perform(text, language: language)
                } else if self.engine != nil {
                    silence?.cancel()
                    silence = Task { [weak self] in
                        try? await Task.sleep(for: .milliseconds(1400))
                        guard !Task.isCancelled, self?.requestID == id else { return }
                        self?.endListening()
                    }
                }
            }
        }
        timeout = Task {
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled, requestID == id else { return }
            endListening()
        }
    }

    private func endListening() {
        stopAudio()
        show("Procesando…")
        timeout?.cancel()
        timeout = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            finish("No reconocí el comando de luces.")
        }
    }

    private func perform(_ text: String, language: AppLanguage) {
        guard session.isAvailable(), let controller else { cancel(); return }
        guard let command = LightVoiceCommand.parse(text, groups: controller.lightGroups, language: language) else {
            finish("No reconocí el comando de luces.")
            return
        }
        let action: HomeController.Action
        switch (command.target, command.operation) {
        case (.all, .toggle): action = .toggleAllLights
        case (.all, let operation): action = .setAllLights(operation == .turnOn)
        case (.group(let id), .toggle): action = .toggleGroup(id)
        case (.group(let id), let operation): action = .setGroup(id, operation == .turnOn)
        }
        finish(controller.run(action) ? "Comando de luces enviado." : "DomoHome está ocupado. Probá de nuevo.")
    }

    private func stopAudio() {
        silence?.cancel()
        silence = nil
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        engine = nil
        request?.endAudio()
        request = nil
    }

    func cancel() {
        requestID = nil
        timeout?.cancel()
        timeout = nil
        stopAudio()
        recognition?.cancel()
        recognition = nil
        panel?.orderOut(nil)
        panel = nil
    }

    private func finish(_ message: String) {
        cancel()
        show(message)
        timeout = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            cancel()
        }
    }

    private func show(_ message: String) {
        let panel = panel ?? NSPanel(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless],
                                     backing: .buffered, defer: false)
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let view = NSHostingView(rootView: HStack(spacing: 12) {
            Image(systemName: "mic.fill").foregroundStyle(.cyan)
            Text(L10n.text(message)).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button { [weak self] in self?.cancel() } label: {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("Cancelar"))
        }
        .padding(16)
        .frame(width: 340)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)))
        panel.contentView = view
        panel.setContentSize(view.fittingSize)
        panel.center()
        panel.orderFrontRegardless()
        self.panel = panel
    }
}
