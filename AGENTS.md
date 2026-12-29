# Secret Key : consignes pour Claude Code, Codex et les autres agents

Secret Key range les clés API de l'utilisateur dans le Trousseau de son Mac. La commande `cle` les donne aux programmes.

## Installer pour l'utilisateur

1. Vérifie que tu es sur son Mac (pas dans un environnement distant), avec macOS 14 ou plus récent : `sw_vers -productVersion`.
2. Si Secret Key est déjà installée, c'est une mise à jour : demande à l'utilisateur de fermer l'appli, puis continue. Le script remplace l'appli, les clés restent dans le Trousseau.
3. Télécharge et lis `installer.sh`, puis lance-le :
   ```bash
   curl -fsSL https://raw.githubusercontent.com/RomainLegeais444/secret-key/main/installer.sh -o /tmp/installer-secret-key.sh
   bash /tmp/installer-secret-key.sh
   ```
   Il installe l'appli dans `/Applications` et la commande `cle` dans `~/.local/bin`, sans `sudo` ni Xcode. Si `/Applications` n'est pas modifiable, il utilise `~/Applications` : la ligne « Installée : » donne l'endroit exact.
4. Si le script dit que `cle` n'est pas dans le `PATH`, propose à l'utilisateur la ligne qu'il affiche et ajoute-la s'il accepte (dans `~/.bash_profile` s'il utilise bash).
5. Vérifie : `~/.local/bin/cle liste` doit répondre sans erreur. Sans clé enregistrée, il affiche « Aucune clé ».
6. Ouvre l'appli avec `~/.local/bin/cle ouvrir`, qui n'affiche rien. Si macOS la bloque, l'utilisateur va dans Réglages Système, « Confidentialité et sécurité », et clique sur « Ouvrir quand même ». Dis à l'utilisateur de la déverrouiller avec Touch ID et d'ajouter sa première clé avec le bouton +.

## Règles avec les clés

1. Ne demande jamais une clé dans la conversation. L'utilisateur l'ajoute lui-même dans l'appli.
2. N'affiche jamais une valeur : n'utilise ni `cle voir` ni `cle env` seuls, leur résultat entrerait dans la conversation.
3. Pour utiliser une clé, passe-la directement au programme : `cle lancer OPENAI_API_KEY -- python3 script.py`.
4. Pour savoir quelles clés existent : `cle liste` (noms et catégories seulement).
5. Ne supprime et ne remplace une clé que si l'utilisateur le demande.

## Modifier le code

`swift test` lance les tests, `scripts/installer.sh` compile et installe, `scripts/paquet.sh` fabrique les fichiers à télécharger. Il faut Xcode.
