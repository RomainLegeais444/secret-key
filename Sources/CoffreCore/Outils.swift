import AppKit
import Foundation

/// Fonctions partagées par la CLI `cle` et l'appli.
public enum Outils {
    /// Un nom utilisable comme variable d'environnement (OPENAI_API_KEY, par exemple).
    public static func nomDeVariableValide(_ nom: String) -> Bool {
        nom.range(of: #"^[A-Za-z_][A-Za-z0-9_]*$"#, options: .regularExpression) != nil
    }

    /// Valeur entre apostrophes, prête pour un shell : `export NOM='valeur'`.
    public static func quoteShell(_ valeur: String) -> String {
        "'" + valeur.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Copie dans le presse-papier, marquée « masquée » pour que les gestionnaires
    /// de presse-papier ne l'archivent pas. Renvoie le compteur pour ne pas effacer
    /// une copie faite entre-temps.
    @discardableResult
    public static func copierMasque(_ texte: String) -> Int {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(texte, forType: .string)
        pasteboard.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
        return pasteboard.changeCount
    }

    /// Efface le presse-papier seulement si rien d'autre n'y a été copié depuis.
    public static func effacerSiInchange(compteur: Int) {
        let pasteboard = NSPasteboard.general
        if pasteboard.changeCount == compteur {
            pasteboard.clearContents()
        }
    }

    /// Délai avant effacement du presse-papier, en secondes.
    public static let delaiPressePapier: UInt32 = 30
}
