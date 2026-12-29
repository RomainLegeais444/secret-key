import CoffreCore
import Foundation

/// Lit et écrit les valeurs en passant par la commande `cle`, rangée à côté de l'appli.
/// macOS autorise un programme précis à lire une clé : avec un seul programme, qui ne change pas
/// quand l'appli change (écran, icône), « Toujours autoriser » reste valable après une mise à jour.
/// La valeur passe par un tube entre les deux programmes, jamais par les arguments ni un fichier.
struct Lecteur {
    private let trousseau = Trousseau()
    /// Le programme `cle` livré à côté de l'appli.
    var programme = Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("cle")

    func valeur(de nom: String) throws -> String {
        guard trousseau.existe(nom) else { throw CoffreError.introuvable(nom) }
        var texte = try lancer(["voir", nom])
        if texte.hasSuffix("\n") { texte.removeLast() }
        return texte
    }

    func ajouter(nom: String, valeur: String, categorie: String) throws {
        let propre = try Trousseau.nomValide(nom)
        guard !valeur.isEmpty else { throw CoffreError.valeurVide }
        guard !trousseau.existe(propre) else { throw CoffreError.existe(propre) }
        _ = try lancer(["ajouter", propre, Trousseau.categorie(categorie)], entree: valeur)
    }

    func modifier(nom: String, valeur: String?, categorie: String) throws {
        guard let valeur else { return try trousseau.modifier(nom: nom, categorie: categorie) }
        guard !valeur.isEmpty else { throw CoffreError.valeurVide }
        guard trousseau.existe(nom) else { throw CoffreError.introuvable(nom) }
        _ = try lancer(["ajouter", nom, Trousseau.categorie(categorie)], entree: valeur)
    }

    /// macOS réserve la suppression au programme qui a créé la clé : c'est donc `cle` qui supprime.
    func supprimer(nom: String) throws {
        guard trousseau.existe(nom) else { throw CoffreError.introuvable(nom) }
        _ = try lancer(["supprimer", nom], entree: "oui")
    }

    private func lancer(_ arguments: [String], entree: String? = nil) throws -> String {
        guard let programme else {
            throw CoffreError.trousseau(errSecNotAvailable)
        }
        let processus = Process()
        processus.executableURL = programme
        processus.arguments = arguments
        let sortie = Pipe()
        let source = Pipe()
        processus.standardOutput = sortie
        processus.standardError = FileHandle.nullDevice
        processus.standardInput = source
        try processus.run()
        if let entree { try source.fileHandleForWriting.write(contentsOf: Data((entree + "\n").utf8)) }
        try source.fileHandleForWriting.close()
        let donnees = sortie.fileHandleForReading.readDataToEndOfFile()
        processus.waitUntilExit()
        guard processus.terminationStatus == 0, let texte = String(data: donnees, encoding: .utf8) else {
            throw CoffreError.trousseau(errSecAuthFailed)
        }
        return texte
    }
}
