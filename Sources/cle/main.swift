import CoffreCore
import Darwin
import Foundation

// La commande `cle` : mêmes sous-commandes que l'ancienne appli MDP.
// Une valeur n'est jamais écrite dans un journal ; elle sort seulement sur stdout (voir, env)
// ou dans le presse-papier masqué (copier).

let trousseau = Trousseau()

func erreur(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func trouveErreur(_ e: Error) -> String {
    switch e as? CoffreError {
    case .introuvable(let nom)?: return "clé « \(nom) » introuvable."
    case .existe(let nom)?: return "« \(nom) » existe déjà."
    case .nomInvalide?: return "nom vide ou trop long."
    case .valeurVide?: return "valeur vide, rien enregistré."
    case .trousseau(let statut)?: return "erreur du Trousseau (\(statut))."
    default: return "erreur : \(e)"
    }
}

func lire(_ invite: String) -> String {
    if isatty(STDIN_FILENO) == 1, let brut = getpass(invite) {
        return String(cString: brut)
    }
    return readLine() ?? ""
}

func aide() {
    print("""
    cle : tes clés API, dans le Trousseau du Mac.

      cle liste                        noms et catégories (jamais les valeurs)
      cle voir NOM                     affiche la valeur (pour un script : $(cle voir NOM))
      cle copier NOM                   copie, effacée après 30 s
      cle ajouter NOM [catégorie]      saisie invisible (ou : pbpaste | cle ajouter NOM)
      cle classer NOM catégorie        change la catégorie
      cle supprimer NOM                supprime (demande confirmation)
      cle env NOM...                   lignes export (usage : eval "$(cle env OPENAI_API_KEY)")
      cle lancer NOM... -- commande    lance une commande avec ces clés
      cle ouvrir                       ouvre l'interface Secret Key
    """)
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard let commande = arguments.first else {
    aide()
    exit(0)
}
let reste = Array(arguments.dropFirst())

do {
    switch commande {
    case "liste", "ls":
        let cles = try trousseau.liste()
        if cles.isEmpty {
            print("Aucune clé. Ajoute-en une : cle ajouter NOM")
        }
        var categorieCourante: String?
        for cle in cles {
            if cle.category != categorieCourante {
                print(cle.category)
                categorieCourante = cle.category
            }
            print("  \(cle.name)")
        }

    case "voir":
        guard reste.count == 1 else { erreur("usage : cle voir NOM") }
        print(try trousseau.valeur(de: reste[0]))

    case "copier":
        guard reste.count == 1 else { erreur("usage : cle copier NOM") }
        let valeur = try trousseau.valeur(de: reste[0])
        let compteur = Outils.copierMasque(valeur)
        print("« \(reste[0]) » copiée. Effacée du presse-papier dans \(Outils.delaiPressePapier) s.")
        sleep(Outils.delaiPressePapier)
        Outils.effacerSiInchange(compteur: compteur)

    case "ajouter":
        guard let nom = reste.first else { erreur("usage : cle ajouter NOM [catégorie]") }
        let propre = try Trousseau.nomValide(nom)
        if trousseau.existe(propre) {
            print("« \(propre) » existe : sa valeur sera remplacée.")
            let nouvelle = lire("Nouvelle valeur de « \(propre) » (saisie invisible) : ")
            try trousseau.modifier(nom: propre, valeur: nouvelle, categorie: reste.count > 1 ? reste[1] : nil)
            print("« \(propre) » remplacée.")
            break
        }
        let categorie = reste.count > 1 ? reste[1] : Trousseau.categorieParDefaut
        let valeur = lire("Valeur de « \(nom) » (saisie invisible) : ")
        try trousseau.ajouter(nom: nom, valeur: valeur, categorie: categorie)
        print("« \(nom) » rangée dans « \(categorie) ».")

    case "classer":
        guard reste.count == 2 else { erreur("usage : cle classer NOM catégorie") }
        try trousseau.modifier(nom: reste[0], categorie: reste[1])
        print("« \(reste[0]) » rangée dans « \(reste[1]) ».")

    case "supprimer":
        guard reste.count == 1 else { erreur("usage : cle supprimer NOM") }
        print("Supprimer « \(reste[0]) » du Trousseau ? Impossible d'annuler. Tape oui : ", terminator: "")
        guard readLine() == "oui" else { erreur("annulé.") }
        try trousseau.supprimer(nom: reste[0])
        print("« \(reste[0]) » supprimée.")

    case "env":
        guard !reste.isEmpty else { erreur("usage : cle env NOM...") }
        for nom in reste {
            guard Outils.nomDeVariableValide(nom) else { erreur("« \(nom) » n'est pas un nom de variable valide.") }
            print("export \(nom)=\(Outils.quoteShell(try trousseau.valeur(de: nom)))")
        }

    case "lancer":
        guard let separateur = reste.firstIndex(of: "--"), separateur > 0, separateur + 1 < reste.count else {
            erreur("usage : cle lancer NOM... -- commande [arguments]")
        }
        let noms = Array(reste[..<separateur])
        let commandeLancee = Array(reste[(separateur + 1)...])
        var environnement = ProcessInfo.processInfo.environment
        for nom in noms {
            guard Outils.nomDeVariableValide(nom) else { erreur("« \(nom) » n'est pas un nom de variable valide.") }
            environnement[nom] = try trousseau.valeur(de: nom)
        }
        let processus = Process()
        processus.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        processus.arguments = commandeLancee
        processus.environment = environnement
        try processus.run()
        processus.waitUntilExit()
        exit(processus.terminationStatus)

    case "ouvrir":
        let processus = Process()
        processus.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        // L'appli qui contient cette commande, sinon celle que le Mac connaît.
        let appli = Bundle.main.executableURL?.resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        if let appli, appli.pathExtension == "app" {
            processus.arguments = [appli.path]
        } else {
            processus.arguments = ["-b", "app.secretkey.mac"]
        }
        try processus.run()
        processus.waitUntilExit()

    case "aide", "-h", "--help":
        aide()

    default:
        erreur("commande inconnue : « \(commande) ». Voir : cle aide")
    }
} catch {
    erreur(trouveErreur(error))
}
