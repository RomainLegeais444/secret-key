import AppKit
import CoffreCore
import Foundation
import LocalAuthentication
import Observation

/// État de l'appli : les clés (noms et catégories), le verrou et les actions.
/// Une valeur n'est lue que lorsqu'on la demande, jamais gardée en mémoire.
@MainActor
@Observable
final class CoffreModele {
    static let delaiPressePapier: Duration = .seconds(30)
    static let delaiVerrouillage: TimeInterval = 300

    let trousseau = Trousseau()

    var cles: [CleItem] = []
    var categorie: String?
    var recherche = ""
    var selection: String?
    var verrouille = true
    var message: String?

    private var inactifDepuis: Date?
    private var observateurs: [NSObjectProtocol] = []

    init() {
        #if DEBUG
        // Pour les captures d'écran seulement : compilé hors de la version livrée.
        if CommandLine.arguments.contains("--sans-verrou") {
            verrouille = false
        }
        if let argument = CommandLine.arguments.first(where: { $0.hasPrefix("--selection=") }) {
            selection = String(argument.dropFirst("--selection=".count))
        }
        #endif
        let centre = NotificationCenter.default
        observateurs.append(centre.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.inactifDepuis = Date() }
        })
        observateurs.append(centre.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let depuis = self.inactifDepuis, Date().timeIntervalSince(depuis) > CoffreModele.delaiVerrouillage {
                    self.verrouiller()
                }
                self.inactifDepuis = nil
            }
        })
        observateurs.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.verrouiller() }
        })
    }

    // MARK: - Verrou

    func verrouiller() {
        verrouille = true
        selection = nil
    }

    /// Touch ID ou mot de passe du Mac.
    func deverrouiller() async {
        let contexte = LAContext()
        var erreur: NSError?
        guard contexte.canEvaluatePolicy(.deviceOwnerAuthentication, error: &erreur) else {
            message = "Ce Mac ne peut pas vérifier votre identité. Secret Key reste verrouillé."
            return
        }
        do {
            let ok = try await contexte.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Ouvrir Secret Key")
            if ok {
                verrouille = false
                charger()
            }
        } catch {
            // Annulé ou échoué : l'écran de verrouillage reste, avec son bouton.
        }
    }

    // MARK: - Clés

    func charger() {
        do {
            cles = try trousseau.liste()
        } catch {
            message = messageErreur(error)
        }
    }

    var categories: [String] {
        Array(Set(cles.map(\.category))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    func nombre(dans categorie: String?) -> Int {
        guard let categorie else { return cles.count }
        return cles.filter { $0.category == categorie }.count
    }

    var clesAffichees: [CleItem] {
        cles
            .filter { categorie == nil || $0.category == categorie }
            .filter { recherche.isEmpty || $0.name.localizedCaseInsensitiveContains(recherche) }
    }

    func valeur(de nom: String) -> String? {
        do {
            return try trousseau.valeur(de: nom)
        } catch {
            message = messageErreur(error)
            return nil
        }
    }

    /// Copie masquée, effacée après 30 s si rien d'autre n'a été copié entre-temps.
    func copier(_ nom: String) {
        guard let texte = valeur(de: nom) else { return }
        let compteur = Outils.copierMasque(texte)
        message = "« \(nom) » copiée. Elle sera effacée du presse-papier dans 30 secondes."
        Task {
            try? await Task.sleep(for: CoffreModele.delaiPressePapier)
            Outils.effacerSiInchange(compteur: compteur)
        }
    }

    @discardableResult
    func ajouter(nom: String, valeur: String, categorie: String) -> Bool {
        do {
            try trousseau.ajouter(nom: nom, valeur: valeur, categorie: categorie)
            charger()
            selection = try? Trousseau.nomValide(nom)
            return true
        } catch {
            message = messageErreur(error)
            return false
        }
    }

    @discardableResult
    func modifier(nom: String, valeur: String?, categorie: String) -> Bool {
        do {
            try trousseau.modifier(nom: nom, valeur: valeur, categorie: categorie)
            charger()
            return true
        } catch {
            message = messageErreur(error)
            return false
        }
    }

    func supprimer(_ nom: String) {
        do {
            try trousseau.supprimer(nom: nom)
            if selection == nom { selection = nil }
            charger()
        } catch {
            message = messageErreur(error)
        }
    }

    private func messageErreur(_ error: Error) -> String {
        switch error as? CoffreError {
        case .introuvable(let nom)?: return "« \(nom) » n'existe plus."
        case .existe(let nom)?: return "« \(nom) » existe déjà."
        case .nomInvalide?: return "Donne un nom (100 caractères au plus)."
        case .valeurVide?: return "La valeur ne peut pas être vide."
        case .trousseau?: return "Le Trousseau du Mac n'a pas répondu. Réessaie."
        default: return "Une erreur est survenue."
        }
    }
}
