#if DEBUG
import AppKit
import CoffreCore

/// Captures de contrôle seulement (compilées hors de la version livrée) :
/// `--capture=chemin.png` écrit la fenêtre telle qu'elle est, puis quitte ;
/// `--apparence=sombre|clair` fixe l'apparence ;
/// `--demo` montre des clés inventées, sans lire le Trousseau.
@MainActor
enum Capture {
    static let demo = CommandLine.arguments.contains("--demo")
    static let clesInventees = [
        CleItem(name: "ANTHROPIC_API_KEY", category: "IA"),
        CleItem(name: "OPENAI_API_KEY", category: "IA"),
        CleItem(name: "OPENROUTER_API_KEY", category: "IA"),
        CleItem(name: "STRIPE_TEST_KEY", category: "Paiement"),
        CleItem(name: "CLOUDFLARE_API_TOKEN", category: "Site web"),
        CleItem(name: "GITHUB_TOKEN", category: "Site web"),
    ]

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
            // La vue parente du contenu : la barre de titre et ses boutons sont dans l'image.
            guard let contenu = NSApp.windows.first(where: { $0.isVisible })?.contentView,
                  let vue = contenu.superview,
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
