<img src="docs/presentation.png" alt="Une touche, toutes tes clés. Secret Key range tes clés API dans ton Mac, avec Touch ID. Photo d'un clavier jaune avec une seule touche noire percée d'une serrure.">

# Secret Key

Range tes clés API dans le Trousseau de ton Mac, retrouve-les avec Touch ID et utilise-les dans le terminal sans les écrire dans un fichier.

*A small native Mac app and command-line tool that keep your API keys in the macOS Keychain. The interface is in French.*

## Ce que fait l'appli

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/appli-sombre.png">
  <img src="docs/appli-clair.png" alt="La fenêtre de Secret Key : les catégories, la liste des clés et la fiche d'une clé, valeur masquée">
</picture>

- Elle s'ouvre avec Touch ID. Le mot de passe du Mac sert de secours quand l'empreinte n'est pas disponible.
- Elle classe les clés par catégorie, avec une recherche.
- Elle copie une clé, puis l'efface du presse-papier après 30 secondes.
- Elle affiche une clé 5 secondes, puis la masque.
- Elle se verrouille quand l'écran s'éteint, ou 2 minutes après que tu es passé à une autre appli.

Elle n'a ni compte, ni serveur, ni statistiques : son code ne fait aucune connexion à internet.

## Installer

Il faut macOS 14 ou plus récent, sur un Mac à puce Apple ou Intel.

### Avec Claude Code ou Codex

Colle cette phrase dans Claude Code ou Codex, sur ton Mac :

```text
Installe Secret Key sur mon Mac depuis https://github.com/RomainLegeais444/secret-key en suivant son fichier AGENTS.md.
```

L'IA installe l'appli et la commande `cle`, puis ouvre Secret Key. Ajoute tes clés dans l'appli, jamais dans la conversation.

### À la main

1. Télécharge [Secret-Key.dmg](https://github.com/RomainLegeais444/secret-key/releases/latest/download/Secret-Key.dmg) et ouvre-le.
2. Glisse Secret Key dans Applications.
3. Ouvre l'appli. macOS la bloque la première fois, parce qu'elle n'est pas validée par Apple. Va dans Réglages Système, « Confidentialité et sécurité », et clique sur « Ouvrir quand même ».

Cette façon installe l'appli seule. Pour avoir aussi la commande `cle`, passe par Claude Code ou Codex.

### Au premier usage

Si macOS demande l'accès au Trousseau, tape le mot de passe de ta session et choisis « Toujours autoriser ». Il peut le redemander après une mise à jour qui modifie la commande `cle`.

## La commande `cle`

| Commande | Effet |
|---|---|
| `cle liste` | Affiche les noms et les catégories, jamais les valeurs |
| `cle ajouter NOM [catégorie]` | Ajoute une clé, ou remplace sa valeur (saisie invisible) |
| `cle copier NOM` | Copie la clé, effacée après 30 secondes |
| `cle voir NOM` | Affiche la valeur |
| `cle classer NOM catégorie` | Change la catégorie |
| `cle supprimer NOM` | Supprime la clé, après confirmation |
| `cle env NOM...` | Écrit les lignes `export` pour le terminal |
| `cle lancer NOM... -- commande` | Lance une commande avec ces clés |
| `cle ouvrir` | Ouvre l'appli |

Lancer un script avec une clé, sans fichier `.env` :

```bash
cle lancer OPENAI_API_KEY -- python3 mon_script.py
```

## Sécurité : ce qui est protégé, ce qui ne l'est pas

Les valeurs sont dans le Trousseau de macOS, qui les chiffre. Secret Key ne les écrit dans aucun autre fichier.

Touch ID protège l'appli, pas la commande `cle`. Une fois que tu as choisi « Toujours autoriser », un programme lancé dans ta session peut appeler `cle` et lire tes clés, sans Touch ID. C'est ce qui permet de l'utiliser dans des scripts. Si tu préfères confirmer chaque lecture, choisis « Autoriser » au lieu de « Toujours autoriser ».

L'appli n'est pas validée par Apple (pas de notarisation), et aucun audit de sécurité externe n'a été fait.

## Développer

Il faut Xcode.

```bash
swift test               # les tests
scripts/installer.sh     # compile et installe sur ce Mac
scripts/paquet.sh        # fabrique les fichiers à télécharger
```

Les tests créent des clés jetables dans le Trousseau et les suppriment à la fin.

## Licence

[MIT](LICENSE)
