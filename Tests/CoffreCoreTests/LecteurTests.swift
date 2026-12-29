import CoffreCore
import XCTest
@testable import Coffre

/// L'appli passe par la commande `cle` : aller-retour réel avec une clé jetable, supprimée à la fin.
final class LecteurTests: XCTestCase {
    func testAllerRetourParLaCommande() throws {
        let nom = "ESSAI_\(UUID().uuidString)"
        let dossier = Bundle(for: LecteurTests.self).bundleURL.deletingLastPathComponent()
        let lecteur = Lecteur(programme: dossier.appendingPathComponent("cle"))
        defer { try? lecteur.supprimer(nom: nom) }

        try lecteur.ajouter(nom: nom, valeur: "a'b $x é", categorie: "Test")
        XCTAssertEqual(try lecteur.valeur(de: nom), "a'b $x é")
        XCTAssertThrowsError(try lecteur.ajouter(nom: nom, valeur: "x", categorie: "Test"))

        try lecteur.modifier(nom: nom, valeur: "nouvelle", categorie: "Autre")
        XCTAssertEqual(try lecteur.valeur(de: nom), "nouvelle")
        XCTAssertEqual(try Trousseau().liste().first { $0.name == nom }?.category, "Autre")

        try lecteur.modifier(nom: nom, valeur: nil, categorie: "Test")
        XCTAssertEqual(try lecteur.valeur(de: nom), "nouvelle")
        XCTAssertThrowsError(try lecteur.valeur(de: nom + "_absente"))

        try lecteur.supprimer(nom: nom)
        XCTAssertFalse(Trousseau().existe(nom))
    }
}
