import Foundation
import Security

/// Une clé rangée dans le Trousseau : son nom et sa catégorie (jamais sa valeur).
public struct CleItem: Equatable, Sendable, Identifiable {
    public let name: String
    public let category: String

    public var id: String { name }

    public init(name: String, category: String) {
        self.name = name
        self.category = category
    }
}

public enum CoffreError: Error, Equatable {
    case trousseau(OSStatus)
    case introuvable(String)
    case existe(String)
    case nomInvalide
    case valeurVide
}

/// Lit et écrit les clés dans le Trousseau macOS.
/// Format identique à l'ancienne appli MDP : une entrée « mot de passe générique »
/// par clé, service `coffre.cle`, compte = nom de la clé, commentaire = catégorie.
public final class Trousseau {
    public static let serviceParDefaut = "coffre.cle"
    public static let categorieParDefaut = "Divers"

    public let service: String

    public init(service: String = Trousseau.serviceParDefaut) {
        self.service = service
    }

    // MARK: - Lecture

    public func liste() throws -> [CleItem] {
        let requete: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecMatchLimit as String: kSecMatchLimitAll,
            kSecReturnAttributes as String: true,
        ]
        var resultat: AnyObject?
        let statut = SecItemCopyMatching(requete as CFDictionary, &resultat)
        if statut == errSecItemNotFound { return [] }
        guard statut == errSecSuccess else { throw CoffreError.trousseau(statut) }
        let entrees = resultat as? [[String: Any]] ?? []
        return entrees
            .compactMap { entree -> CleItem? in
                guard let nom = entree[kSecAttrAccount as String] as? String else { return nil }
                let categorie = entree[kSecAttrComment as String] as? String ?? ""
                return CleItem(name: nom, category: categorie.isEmpty ? Trousseau.categorieParDefaut : categorie)
            }
            .sorted { ($0.category.lowercased(), $0.name.lowercased()) < ($1.category.lowercased(), $1.name.lowercased()) }
    }

    public func valeur(de nom: String) throws -> String {
        var requete = requeteDeBase(nom)
        requete[kSecMatchLimit as String] = kSecMatchLimitOne
        requete[kSecReturnData as String] = true
        var resultat: AnyObject?
        let statut = SecItemCopyMatching(requete as CFDictionary, &resultat)
        if statut == errSecItemNotFound { throw CoffreError.introuvable(nom) }
        guard statut == errSecSuccess, let donnees = resultat as? Data,
              let texte = String(data: donnees, encoding: .utf8) else {
            throw CoffreError.trousseau(statut)
        }
        return texte
    }

    public func existe(_ nom: String) -> Bool {
        var requete = requeteDeBase(nom)
        requete[kSecMatchLimit as String] = kSecMatchLimitOne
        return SecItemCopyMatching(requete as CFDictionary, nil) == errSecSuccess
    }

    // MARK: - Écriture

    public func ajouter(nom: String, valeur: String, categorie: String) throws {
        let propre = try Trousseau.nomValide(nom)
        guard !valeur.isEmpty else { throw CoffreError.valeurVide }
        let attributs: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: propre,
            kSecAttrLabel as String: "Secret Key : \(propre)",
            kSecAttrDescription as String: "Clé API (Secret Key)",
            kSecAttrComment as String: Trousseau.categorie(categorie),
            kSecValueData as String: Data(valeur.utf8),
            // Accessible seulement quand le Mac est déverrouillé, jamais copié vers un autre appareil.
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let statut = SecItemAdd(attributs as CFDictionary, nil)
        if statut == errSecDuplicateItem { throw CoffreError.existe(propre) }
        guard statut == errSecSuccess else { throw CoffreError.trousseau(statut) }
    }

    public func modifier(nom: String, valeur: String? = nil, categorie: String? = nil) throws {
        var attributs: [String: Any] = [:]
        if let valeur {
            guard !valeur.isEmpty else { throw CoffreError.valeurVide }
            attributs[kSecValueData as String] = Data(valeur.utf8)
        }
        if let categorie {
            attributs[kSecAttrComment as String] = Trousseau.categorie(categorie)
        }
        guard !attributs.isEmpty else { return }
        let statut = SecItemUpdate(requeteDeBase(nom) as CFDictionary, attributs as CFDictionary)
        if statut == errSecItemNotFound { throw CoffreError.introuvable(nom) }
        guard statut == errSecSuccess else { throw CoffreError.trousseau(statut) }
    }

    public func supprimer(nom: String) throws {
        let statut = SecItemDelete(requeteDeBase(nom) as CFDictionary)
        if statut == errSecItemNotFound { throw CoffreError.introuvable(nom) }
        guard statut == errSecSuccess else { throw CoffreError.trousseau(statut) }
    }

    // MARK: - Aides

    private func requeteDeBase(_ nom: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: nom,
        ]
    }

    public static func nomValide(_ nom: String) throws -> String {
        let propre = nom.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !propre.isEmpty, propre.count <= 100 else { throw CoffreError.nomInvalide }
        return propre
    }

    public static func categorie(_ texte: String) -> String {
        let propre = texte.trimmingCharacters(in: .whitespacesAndNewlines)
        return propre.isEmpty ? categorieParDefaut : propre
    }
}
