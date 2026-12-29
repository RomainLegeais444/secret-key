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
    static let delaiVerrouillage: TimeInterval = 120

    let trousseau = Trousseau()
    private let lecteur = Lecteur()

    var cles: [CleItem] = []
    var categorie: String?
    var recherche = ""
    var selection: String?
    var verrouille = true
    var message: String?

    /// Nom de la dernière clé copiée, pour la confirmation dans la fiche.
    var copiee: String?

    private var copieEnAttente: Int?
    private var inactifDepuis: Date?
    private var minuterieVerrou: Task<Void, Never>?
    private var observateurs: [NSObjectProtocol] = []

    init() {
        #if DEBUG
        // Pour les captures d'écran seulement : compilé hors de la version livrée.
        if CommandLine.arguments.contains("--sans-verrou") || Capture.demo {
            verrouille = false
        }
        if let argument = CommandLine.arguments.first(where: { $0.hasPrefix("--selection=") }) {
            selection = String(argument.dropFirst("--selection=".count))
        }
        #endif
        let centre = NotificationCenter.default
        observateurs.append(centre.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.inactifDepuis = Date()
                self?.minuterieVerrou = Task {
                    try? await Task.sleep(for: .seconds(CoffreModele.delaiVerrouillage))
                    if !Task.isCancelled { self?.verrouiller() }
                }
            }
        })
        observateurs.append(centre.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.minuterieVerrou?.cancel()
                if let depuis = self.inactifDepuis, Date().timeIntervalSince(depuis) > CoffreModele.delaiVerrouillage {
                    self.verrouiller()
                }
                self.inactifDepuis = nil
            }
        })
        // Quitter avant les 30 secondes ne doit pas laisser la clé dans le presse-papier.
        observateurs.append(centre.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if let compteur = self?.copieEnAttente { Outils.effacerSiInchange(compteur: compteur) }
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

    /// Touch ID seul quand il est disponible ; mot de passe du Mac seulement sinon
    /// (écran fermé, empreinte bloquée après plusieurs échecs, Mac sans Touch ID).
    func deverrouiller() async {
        let contexte = LAContext()
        contexte.localizedFallbackTitle = ""
        var erreur: NSError?
        let regle: LAPolicy = contexte.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &erreur)
            ? .deviceOwnerAuthenticationWithBiometrics : .deviceOwnerAuthentication
        guard contexte.canEvaluatePolicy(regle, error: &erreur) else {
            message = "Ce Mac ne peut pas vérifier ton identité. Secret Key reste verrouillé."
            return
        }
        do {
            let ok = try await contexte.evaluatePolicy(regle, localizedReason: "Ouvrir Secret Key")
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
        #if DEBUG
        if Capture.demo {
            cles = Capture.clesInventees
            return
        }
        #endif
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
            return try lecteur.valeur(de: nom)
        } catch {
            message = messageErreur(error)
            return nil
        }
    }

    /// Copie masquée, effacée après 30 s si rien d'autre n'a été copié entre-temps.
    func copier(_ nom: String) {
        guard let texte = valeur(de: nom) else { return }
        let compteur = Outils.copierMasque(texte)
        copieEnAttente = compteur
        copiee = nom
        Task {
            try? await Task.sleep(for: CoffreModele.delaiPressePapier)
            Outils.effacerSiInchange(compteur: compteur)
            // Une copie plus récente garde son propre délai.
            if copieEnAttente == compteur {
                copieEnAttente = nil
                copiee = nil
            }
        }
    }

    @discardableResult
    func ajouter(nom: String, valeur: String, categorie: String) -> Bool {
        do {
            try lecteur.ajouter(nom: nom, valeur: valeur, categorie: categorie)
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
            try lecteur.modifier(nom: nom, valeur: valeur, categorie: categorie)
            charger()
            return true
        } catch {
            message = messageErreur(error)
            return false
        }
    }

    /// Glisser une clé sur une catégorie. Refuse un texte qui n'est pas une clé connue.
    func classer(_ noms: [String], dans categorie: String) -> Bool {
        guard let nom = noms.first, cles.contains(where: { $0.name == nom }) else { return false }
        return modifier(nom: nom, valeur: nil, categorie: categorie)
    }

    func supprimer(_ nom: String) {
        do {
            try lecteur.supprimer(nom: nom)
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
        case .trousseau?: return "Le Trousseau du Mac n'a pas donné accès. Réessaie et choisis « Toujours autoriser »."
        default: return "Une erreur est survenue."
        }
    }
}
