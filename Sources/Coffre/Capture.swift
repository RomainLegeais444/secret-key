#if DEBUG
import AppKit

/// Captures de contrôle seulement (compilées hors de la version livrée) :
/// `--capture=chemin.png` écrit la fenêtre telle qu'elle est, puis quitte ;
/// `--apparence=sombre|clair` fixe l'apparence.
@MainActor
enum Capture {
    static func appliquerApparence() {
        for argument in CommandLine.arguments {
            if argument == "--apparence=sombre" { NSApp.appearance = NSAppearance(named: .darkAqua) }
            if argument == "--apparence=clair" { NSApp.appearance = NSAppearance(named: .aqua) }
        }
    }

    static func demanderCapture() {
        guard let argument = CommandLine.arguments.first(where: { $0.hasPrefix("--capture=") }) else { return }
        let chemin = String(argument.dropFirst("--capture=".count))
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard let vue = NSApp.windows.first(where: { $0.isVisible })?.contentView,
                  let image = vue.bitmapImageRepForCachingDisplay(in: vue.bounds) else {
                NSApp.terminate(nil)
                return
            }
            vue.cacheDisplay(in: vue.bounds, to: image)
            if let png = image.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: chemin))
            }
            NSApp.terminate(nil)
        }
    }
}
#endif
