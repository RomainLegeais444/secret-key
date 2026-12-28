import XCTest
@testable import CoffreCore

final class OutilsTests: XCTestCase {
    func testNomDeVariable() {
        XCTAssertTrue(Outils.nomDeVariableValide("OPENAI_API_KEY"))
        XCTAssertTrue(Outils.nomDeVariableValide("_x1"))
        XCTAssertFalse(Outils.nomDeVariableValide("1X"))
        XCTAssertFalse(Outils.nomDeVariableValide("MA-CLE"))
        XCTAssertFalse(Outils.nomDeVariableValide(""))
    }

    func testQuoteShellEchappeLesApostrophes() {
        XCTAssertEqual(Outils.quoteShell("abc"), "'abc'")
        XCTAssertEqual(Outils.quoteShell("a'b"), "'a'\\''b'")
        XCTAssertEqual(Outils.quoteShell("$(rm -rf ~)"), "'$(rm -rf ~)'")
    }

    func testNomEtCategorie() throws {
        XCTAssertEqual(try Trousseau.nomValide("  Jarvis  "), "Jarvis")
        XCTAssertThrowsError(try Trousseau.nomValide("   "))
        XCTAssertThrowsError(try Trousseau.nomValide(String(repeating: "a", count: 101)))
        XCTAssertEqual(Trousseau.categorie(" "), "Divers")
        XCTAssertEqual(Trousseau.categorie("IA"), "IA")
    }
}

/// Test d'intégration sur un service Trousseau jetable : ne touche jamais aux vraies clés.
final class TrousseauTests: XCTestCase {
    private var trousseau: Trousseau!

    override func setUp() {
        trousseau = Trousseau(service: "coffre.cle.test-\(UUID().uuidString)")
    }

    override func tearDown() {
        for cle in (try? trousseau.liste()) ?? [] {
            try? trousseau.supprimer(nom: cle.name)
        }
    }

    func testAjouterLireClasserSupprimer() throws {
        try trousseau.ajouter(nom: "Essai", valeur: "valeur-test-1", categorie: "IA")
        XCTAssertTrue(trousseau.existe("Essai"))
        XCTAssertEqual(try trousseau.valeur(de: "Essai"), "valeur-test-1")
        XCTAssertEqual(try trousseau.liste(), [CleItem(name: "Essai", category: "IA")])

        try trousseau.modifier(nom: "Essai", categorie: "Mails")
        XCTAssertEqual(try trousseau.liste(), [CleItem(name: "Essai", category: "Mails")])

        try trousseau.modifier(nom: "Essai", valeur: "valeur-test-2")
        XCTAssertEqual(try trousseau.valeur(de: "Essai"), "valeur-test-2")

        XCTAssertThrowsError(try trousseau.ajouter(nom: "Essai", valeur: "x", categorie: "IA")) { error in
            XCTAssertEqual(error as? CoffreError, .existe("Essai"))
        }

        try trousseau.supprimer(nom: "Essai")
        XCTAssertFalse(trousseau.existe("Essai"))
        XCTAssertThrowsError(try trousseau.valeur(de: "Essai")) { error in
            XCTAssertEqual(error as? CoffreError, .introuvable("Essai"))
        }
    }

    func testValeurVideRefusee() {
        XCTAssertThrowsError(try trousseau.ajouter(nom: "Vide", valeur: "", categorie: "IA")) { error in
            XCTAssertEqual(error as? CoffreError, .valeurVide)
        }
    }
}
