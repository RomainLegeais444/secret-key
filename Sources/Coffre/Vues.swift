import CoffreCore
import SwiftUI

enum Feuille: Identifiable {
    case ajouter
    case modifier(String)

    var id: String {
        switch self {
        case .ajouter: return "ajouter"
        case .modifier(let nom): return "modifier-\(nom)"
        }
    }
}

struct RacineView: View {
    @Environment(CoffreModele.self) private var modele

    var body: some View {
        Group {
            if modele.verrouille {
                VerrouView()
            } else {
                PrincipalView()
            }
        }
        .frame(minWidth: 820, minHeight: 540)
        .task {
            modele.charger()
            if modele.verrouille {
                await modele.deverrouiller()
            }
        }
        .alert(modele.message ?? "", isPresented: Binding(
            get: { modele.message != nil },
            set: { if !$0 { modele.message = nil } }
        )) {
            Button("OK") {}
        }
    }
}

struct VerrouView: View {
    @Environment(CoffreModele.self) private var modele

    var body: some View {
        ContentUnavailableView {
            Label("Secret Key est verrouillé", systemImage: "lock.fill")
        } description: {
            Text("Touch ID ou le mot de passe du Mac pour voir tes clés.")
        } actions: {
            Button("Déverrouiller") {
                Task { await modele.deverrouiller() }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
    }
}

struct PrincipalView: View {
    @Environment(CoffreModele.self) private var modele
    @State private var feuille: Feuille?

    var body: some View {
        @Bindable var modele = modele
        NavigationSplitView {
            BarreLaterale()
                .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } content: {
            ListeCles()
                .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 340)
        } detail: {
            if let nom = modele.selection, let cle = modele.cles.first(where: { $0.name == nom }) {
                DetailCle(cle: cle, feuille: $feuille)
            } else {
                ContentUnavailableView("Aucune clé sélectionnée", systemImage: "key", description: Text("Choisis une clé dans la liste."))
            }
        }
        .searchable(text: $modele.recherche, placement: .toolbar, prompt: "Rechercher")
        .toolbar {
            ToolbarItem {
                Button {
                    feuille = .ajouter
                } label: {
                    Label("Nouvelle clé", systemImage: "plus")
                }
                .keyboardShortcut("n")
                .help("Nouvelle clé (⌘N)")
            }
            ToolbarItem {
                Button {
                    modele.verrouiller()
                } label: {
                    Label("Verrouiller", systemImage: "lock")
                }
                .keyboardShortcut("l")
                .help("Verrouiller (⌘L)")
            }
        }
        .sheet(item: $feuille) { cible in
            FormulaireCle(cible: cible)
        }
        .onAppear { modele.charger() }
    }
}

struct BarreLaterale: View {
    @Environment(CoffreModele.self) private var modele

    var body: some View {
        @Bindable var modele = modele
        List(selection: $modele.categorie) {
            Section("Clés") {
                Label("Toutes", systemImage: "key")
                    .badge(modele.nombre(dans: nil))
                    .tag(Optional<String>.none)
            }
            Section("Catégories") {
                ForEach(modele.categories, id: \.self) { categorie in
                    Label(categorie, systemImage: "folder")
                        .badge(modele.nombre(dans: categorie))
                        .tag(Optional(categorie))
                        .dropDestination(for: String.self) { noms, _ in
                            modele.classer(noms, dans: categorie)
                        }
                }
            }
        }
        .listStyle(.sidebar)
    }
}

struct ListeCles: View {
    @Environment(CoffreModele.self) private var modele

    var body: some View {
        @Bindable var modele = modele
        Group {
            if modele.clesAffichees.isEmpty {
                ContentUnavailableView(
                    modele.recherche.isEmpty ? "Aucune clé" : "Aucun résultat",
                    systemImage: "key",
                    description: Text(modele.recherche.isEmpty ? "Ajoute ta première clé avec le bouton +." : "Essaie un autre mot.")
                )
            } else {
                List(modele.clesAffichees, selection: $modele.selection) { cle in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(cle.name)
                        Text(cle.category)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                    .tag(cle.name)
                    .draggable(cle.name)
                }
                .listStyle(.inset)
            }
        }
        .navigationTitle(modele.categorie ?? "Toutes")
    }
}

struct DetailCle: View {
    @Environment(CoffreModele.self) private var modele
    let cle: CleItem
    @Binding var feuille: Feuille?

    @State private var affichee: String?
    @State private var confirmerSuppression = false

    var body: some View {
        Form {
            Section {
                LabeledContent("Nom", value: cle.name)
                LabeledContent("Catégorie", value: cle.category)
            }

            Section {
                LabeledContent("Valeur") {
                    Text(affichee ?? "••••••••••••••••")
                        .font(.body.monospaced())
                        .textSelection(.enabled)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                HStack {
                    Button {
                        modele.copier(cle.name)
                    } label: {
                        Label(modele.copiee == cle.name ? "Copiée" : "Copier", systemImage: modele.copiee == cle.name ? "checkmark" : "doc.on.doc")
                    }
                    .keyboardShortcut("c", modifiers: [.command, .shift])

                    Button {
                        if affichee == nil {
                            affichee = modele.valeur(de: cle.name)
                        } else {
                            affichee = nil
                        }
                    } label: {
                        Label(affichee == nil ? "Afficher 5 s" : "Masquer", systemImage: affichee == nil ? "eye" : "eye.slash")
                    }
                }
            } footer: {
                Text("Effacée du presse-papier après 30 secondes.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                Button("Modifier…") {
                    feuille = .modifier(cle.name)
                }
                Button("Supprimer…", role: .destructive) {
                    confirmerSuppression = true
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(cle.name)
        .task(id: affichee) {
            guard affichee != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            affichee = nil
        }
        .onChange(of: cle.name) { affichee = nil }
        .confirmationDialog("Supprimer « \(cle.name) » ?", isPresented: $confirmerSuppression, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) {
                modele.supprimer(cle.name)
            }
        } message: {
            Text("Cette action est définitive.")
        }
    }
}

struct FormulaireCle: View {
    @Environment(CoffreModele.self) private var modele
    @Environment(\.dismiss) private var fermer
    let cible: Feuille

    @State private var nom = ""
    @State private var categorie = ""
    @State private var valeur = ""

    private var estAjout: Bool {
        if case .ajouter = cible { return true }
        return false
    }

    private var peutEnregistrer: Bool {
        estAjout ? !nom.trimmingCharacters(in: .whitespaces).isEmpty && !valeur.isEmpty : true
    }

    var body: some View {
        Form {
            Section {
                if estAjout {
                    TextField("Nom", text: $nom)
                    SecureField("Valeur", text: $valeur)
                } else {
                    LabeledContent("Nom", value: nom)
                }
                TextField("Catégorie", text: $categorie, prompt: Text("Divers"))
            } footer: {
                if !estAjout {
                    Text("Laisse la valeur vide pour garder l'actuelle.")
                }
            }
            if !estAjout {
                Section {
                    SecureField("Nouvelle valeur", text: $valeur)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .navigationTitle(estAjout ? "Nouvelle clé" : "Modifier la clé")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Annuler") { fermer() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Enregistrer") {
                    enregistrer()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!peutEnregistrer)
            }
        }
        .onAppear {
            if case .modifier(let nomExistant) = cible {
                nom = nomExistant
                categorie = modele.cles.first(where: { $0.name == nomExistant })?.category ?? ""
            }
        }
    }

    private func enregistrer() {
        let cat = categorie.trimmingCharacters(in: .whitespaces)
        let succes: Bool
        if estAjout {
            succes = modele.ajouter(nom: nom, valeur: valeur, categorie: cat)
        } else {
            succes = modele.modifier(nom: nom, valeur: valeur.isEmpty ? nil : valeur, categorie: cat)
        }
        if succes { fermer() }
    }
}
