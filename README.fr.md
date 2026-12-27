<p align="center">
  <img src="Branding/app-icon-source.png" alt="Icône de l’app NeoShuttle" width="148">
</p>

<h1 align="center">NeoShuttle</h1>

<p align="center"><strong>Vos serveurs et vos commandes habituelles, en un clic depuis la barre des menus.</strong></p>

<p align="center">
  Une réécriture native de <a href="https://github.com/fitztrev/shuttle">Shuttle</a> qui conserve votre fichier <code>~/.shuttle.json</code>,<br>
  prend en charge Ghostty, Seedmux, Warp, kitty, WezTerm et d’autres terminaux, et ajoute une fenêtre de réglages.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-1E1E1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.0">
  <img src="https://img.shields.io/github/v/release/shaun17/NeoShuttle?style=flat-square&color=007AFF" alt="Latest release">
  <img src="https://img.shields.io/badge/license-MIT-34C759?style=flat-square" alt="MIT License">
</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.en.md">English</a> · <a href="README.ja.md">日本語</a> · <strong>Français</strong>
</p>

<p align="center">
  <a href="https://github.com/shaun17/NeoShuttle/releases/latest">Télécharger</a> ·
  <a href="#démarrage-rapide">Démarrage rapide</a> ·
  <a href="#référence-de-configuration">Configuration</a> ·
  <a href="#compiler-depuis-les-sources">Compiler depuis les sources</a>
</p>

## Qu’est-ce que NeoShuttle ?

NeoShuttle est une app pour la barre des menus de macOS. Ajoutez vos connexions SSH, scripts et commandes habituels à sa configuration : ils apparaissent dans un menu, organisés en groupes. Un clic suffit pour lancer une commande dans le terminal de votre choix, dans une nouvelle fenêtre, un nouvel onglet ou un volet scindé.

C’est une réécriture native de [fitztrev/shuttle](https://github.com/fitztrev/shuttle), qui n’a pas été mis à jour depuis des années, n’existe que pour Intel et ne prend en charge que Terminal et iTerm. NeoShuttle lit le fichier de configuration d’origine tel quel : vous pouvez l’adopter sans rien modifier.

<p align="center">
  <img src="Branding/screenshot-settings.fr.png" alt="Fenêtre de réglages de NeoShuttle" width="720">
</p>

## Fonctionnalités

- **Compatible avec la configuration de Shuttle** : lit directement `~/.shuttle.json`. Les groupes, les préfixes de tri `[aaa]`, les séparateurs `[---]`, `~/.shuttle.path` et `~/.shuttle-alt.json` fonctionnent comme dans l’app d’origine.
- **Huit terminaux intégrés** : Terminal, iTerm, Ghostty, Seedmux, Warp, kitty, WezTerm et Alacritty. Vous pouvez en ajouter d’autres avec un modèle de lancement ou la simulation de frappes.
- **Ouverture personnalisée pour chaque élément** : chaque élément peut avoir son propre terminal et s’ouvrir dans une nouvelle fenêtre, un nouvel onglet, la fenêtre actuelle ou un volet scindé.
- **Réorganisation par glisser-déposer** : faites glisser les éléments, les groupes et les hôtes SSH dans la fenêtre de réglages pour changer l’ordre du menu ou les placer dans un autre groupe, ou gardez le tri par nom.
- **Valeurs saisies à l’exécution** : écrivez `{input:service}` dans une commande et NeoShuttle demande la valeur quand vous choisissez l’élément. Un seul élément suffit ainsi pour plusieurs services.
- **Fenêtre de réglages** : gérez les éléments et les groupes dans une arborescence, modifiez-les dans un formulaire et utilisez **Lancer le test** pour essayer vos modifications avant de les enregistrer. Les champs que la fenêtre ne reconnaît pas sont conservés à l’enregistrement.
- **Hôtes SSH** : ajoutez au menu les hôtes de `~/.ssh/config`, consultez leurs détails de connexion et masquez ceux dont vous n’avez pas besoin.
- **Native sur Apple Silicon** : un binaire universel, sans Rosetta.
- **Mises à jour intégrées** : l’app recherche une nouvelle version une fois par jour, ou quand vous choisissez **Rechercher les mises à jour…** dans le menu. La recherche automatique peut être désactivée dans les réglages.
- **Discrète dans la barre des menus** : l’icône permanente dans le Dock est facultative.

## Installation

1. Téléchargez la dernière version de `NeoShuttle-<version>.dmg` depuis [Releases](https://github.com/shaun17/NeoShuttle/releases/latest).
2. Ouvrez le fichier DMG et faites glisser NeoShuttle dans le dossier Applications.
3. Lancez NeoShuttle. Une icône de fusée apparaît dans la barre des menus.

Les fichiers DMG publiés sont signés avec un certificat Developer ID et notariés par Apple. macOS 14 ou une version ultérieure est nécessaire.

L’interface est disponible en français, anglais, chinois simplifié, chinois traditionnel et japonais. Elle suit les préférences de langue de macOS et s’affiche en anglais si aucune de vos langues préférées n’est prise en charge. Pour choisir une langue uniquement pour NeoShuttle, ouvrez Réglages Système › Général › Langue et région › Applications, puis relancez l’app.

## Démarrage rapide

1. Cliquez sur l’icône de fusée dans la barre des menus. Si `~/.shuttle.json` n’existe pas, NeoShuttle crée un exemple. Un fichier existant n’est jamais modifié à cette étape.
2. Choisissez **Réglages…** (⌘,). Dans **Éléments du menu**, cliquez sur **+** en bas à gauche pour ajouter un élément, puis saisissez un nom et une commande, par exemple `ssh user@example.com`.
3. Dans **Général**, choisissez le terminal par défaut et l’emplacement d’ouverture des commandes, puis cliquez sur **Enregistrer**.
4. Revenez au menu et cliquez sur l’élément. La commande s’exécute dans votre terminal.

macOS demande une autorisation la première fois que NeoShuttle contrôle un terminal. Consultez la section [Autorisations](#autorisations).

## Fenêtre de réglages

Les réglages comportent trois pages. Les modifications de la configuration ne sont écrites dans le fichier que lorsque vous cliquez sur **Enregistrer** (⌘S) ; **Abandonner les modifications** les annule. Les options de la section **Système** prennent effet immédiatement.

| Page | Contenu |
|---|---|
| Éléments du menu | Une arborescence dans le même ordre que le menu. Faites glisser les éléments pour les réordonner ou les placer dans un autre groupe. Le menu est trié par nom, les groupes en premier, jusqu’au premier glisser-déposer, qui active l’ordre manuel ; le bouton de tri en bas à gauche permet de revenir en arrière. Modifiez le nom, la commande, le terminal, l’emplacement d’ouverture, le thème, le titre de la fenêtre, le groupe, la clé de tri et le séparateur. Faites un clic droit pour exécuter, dupliquer, déplacer ou supprimer. Les hôtes de `~/.ssh/config` sont affichés en lecture seule. |
| Général | Terminal, emplacement d’ouverture et thème par défaut ; fichier de configuration et éditeur ; activation, liste et règles d’exclusion des hôtes SSH ; lancement à l’ouverture de session, icône du Dock et mises à jour automatiques. |
| Terminaux personnalisés | Créez et testez des terminaux personnalisés. Si vous en renommez un, les éléments qui l’utilisent sont aussi mis à jour. |

Votre fichier est protégé lors de l’enregistrement :

- Avant le premier enregistrement qui suit l’ouverture de la fenêtre, le fichier d’origine est sauvegardé dans `~/.shuttle.json.bak`.
- Si le fichier a été modifié ailleurs, NeoShuttle demande confirmation avant de l’écraser.
- Si le fichier ne peut pas être analysé, la modification est désactivée pour éviter d’écraser l’original.
- L’enregistrement reformate le fichier. Les commentaires JSON5 `//` ne sont pas conservés.

## Référence de configuration

Le fichier de configuration est par défaut `~/.shuttle.json`. Il est relu à chaque ouverture du menu : inutile de relancer l’app après une modification. En cas de problème, un message ⚠️ apparaît en haut du menu.

```json
{
  "terminal": "Ghostty",
  "open_in": "tab",
  "default_theme": "",
  "editor": "default",
  "show_ssh_config_hosts": true,
  "hosts": [
    {
      "Work": [
        { "name": "db-primary", "cmd": "ssh db-primary" },
        { "name": "staging", "cmd": "ssh staging", "inTerminal": "split" }
      ]
    },
    { "name": "api-prod", "cmd": "ssh deploy@api.example.com", "terminal": "iTerm", "inTerminal": "new" },
    { "name": "Docs", "cmd": "https://github.com/shaun17/NeoShuttle" }
  ]
}
```

| Clé | Valeur | Description |
|---|---|---|
| `terminal` | Nom du terminal | Le terminal par défaut : un terminal intégré (la casse et le suffixe `.app` n’ont pas d’importance) ou un nom défini dans `custom_terminals`. |
| `open_in` | `tab` / `new` | L’emplacement où les commandes s’ouvrent par défaut. |
| `menu_order` | `name` / `manual` | Ordre du menu. `name` (par défaut) trie par nom, les groupes en premier ; `manual` suit l’ordre de `hosts`, avec à la fin les hôtes de `~/.ssh/config` que vous n’avez pas déplacés. |
| `default_theme` | Nom du profil | L’apparence par défaut. Ne s’applique qu’aux profils de Terminal et d’iTerm. |
| `editor` | `default` / nom d’app / commande | Ce que **Modifier…** utilise pour ouvrir le fichier de configuration. `default` utilise l’app par défaut du système, un nom d’app comme `Zed` ou `Cursor` utilise cette app, et `vi` ou `nano` s’ouvre dans le terminal. |
| `show_ssh_config_hosts` | `true` / `false` | Indique s’il faut ajouter les hôtes de `~/.ssh/config`. |
| `ssh_config_ignore_hosts` | Tableau de chaînes | Hôtes à masquer (correspondance exacte). |
| `ssh_config_ignore_keywords` | Tableau de chaînes | Masque les hôtes dont le nom contient l’un de ces mots. |
| `custom_terminals` | Objet | Voir [Terminaux personnalisés](#terminaux-personnalisés). |
| `hosts` | Tableau | Le contenu du menu. `{ "Nom du groupe": [...] }` est un groupe, et les groupes peuvent être imbriqués. |

Champs d’un élément :

| Clé | Description |
|---|---|
| `name` | Le nom affiché dans le menu. Un préfixe `[abc]` définit l’ordre du tri par nom et reste masqué ; `[---]` ajoute un séparateur après l’élément. |
| `cmd` | La commande à exécuter. Un lien tel que `https://…` est ouvert directement. Peut contenir des [valeurs à saisir](#valeurs-à-saisir). |
| `terminal` | Le terminal de cet élément, à la place du terminal par défaut. |
| `inTerminal` | `new` / `tab` / `current` / `split`, pour cet élément uniquement. |
| `theme` / `title` | Apparence et titre de la fenêtre. |

Les champs `terminal` et `inTerminal` d’un élément ont priorité sur les réglages par défaut. Lorsque des éléments ont leur propre emplacement d’ouverture, la page **Général** le signale et permet de tous les ramener au réglage par défaut.

### Valeurs à saisir

Écrivez `{input:nom}` dans `cmd` : quand vous choisissez l’élément, un panneau demande d’abord la valeur et affiche un aperçu de la commande qui sera exécutée. `{input:nom=valeur}` préremplit une valeur par défaut :

```json
{ "name": "Journaux", "cmd": "tail -n {input:lignes=200} -f /var/log/{input:service}.log" }
```

- Un nom utilisé plusieurs fois n’est demandé qu’une fois, et sa valeur est reprise partout. Toutes les valeurs sont obligatoires.
- Les valeurs sont transmises telles quelles : elles sont mises entre guillemets si elles contiennent des espaces ou des caractères spéciaux, et vous pouvez aussi placer `{input:nom}` entre guillemets. Écrivez les jokers et les pipes dans la commande elle-même.
- Si `cmd` est un lien, les valeurs sont encodées pour les URL.

### Hôtes SSH

Lorsque `show_ssh_config_hosts` est activé, chaque `Host` de `~/.ssh/config`, y compris dans les fichiers ajoutés avec `Include`, devient un élément qui exécute `ssh <Host>`. Les règles avec caractères génériques comme `Host *` et les noms commençant par `.` sont ignorés. Un `/` dans un nom crée un sous-menu. Pour changer uniquement le nom affiché dans le menu, ajoutez cette ligne sous `Host` :

```
Host db1
    HostName 10.0.0.12
    # shuttle.name Work/Base de données
```

Les hôtes SSH peuvent aussi être déplacés dans la fenêtre de réglages. `~/.ssh/config` n’est pas modifié ; leur place est conservée dans `hosts` sous forme de référence :

```json
{ "name": "db1", "cmd": "ssh db1", "ssh_host": "db1" }
```

`ssh_host` est le nom `Host`. Le nom affiché et la connexion proviennent toujours de `~/.ssh/config`, et la référence n’est plus affichée si l’hôte y est supprimé ou s’il est masqué.

## Terminaux pris en charge

| Terminal | Méthode | Nouvelle fenêtre | Nouvel onglet | Fenêtre actuelle | Volet scindé |
|---|---|---|---|---|---|
| Terminal | AppleScript | ✓ | ✓ ¹ | ✓ | Comme un nouvel onglet |
| iTerm | AppleScript | ✓ | ✓ | ✓ | ✓ |
| Ghostty 1.3+ | AppleScript | ✓ | ✓ | ✓ | ✓ |
| Seedmux | Interface de contrôle local | Nouvel onglet | ✓ ¹ | ✓ | ✓ |
| Warp | Launch Configuration | ✓ | Nouvelle fenêtre | Nouvelle fenêtre | Nouvelle fenêtre |
| kitty | Contrôle à distance `kitty @` ² | ✓ | ✓ | ✓ | ✓ |
| WezTerm | `wezterm cli` | ✓ | ✓ | ✓ | ✓ |
| Alacritty | `alacritty msg` | ✓ | Nouvelle fenêtre | Nouvelle fenêtre | Nouvelle fenêtre |

¹ Fonctionne en simulant ⌘T, ce qui nécessite l’autorisation Accessibilité. Sans elle, Terminal ouvre une nouvelle fenêtre et Seedmux un volet scindé.<br>
² Nécessite `allow_remote_control` et `listen_on` dans `kitty.conf`. Sinon, chaque commande ouvre une nouvelle fenêtre.

kitty, WezTerm et Alacritty exécutent la commande dans un shell de connexion et restent ensuite dans le shell, comme si vous l’aviez saisie dans le terminal.

### Terminaux personnalisés

Définissez dans `custom_terminals` un terminal qui n’est pas intégré, puis indiquez son nom dans `terminal` comme pour n’importe quel autre :

```json
"custom_terminals": {
  "Rio":   { "launch": "open -na Rio --args -e /bin/zsh -lic {cmd}" },
  "Hyper": { "app": "Hyper", "keystroke": true, "delay": 1.0 }
}
```

- **`launch`** : une commande de lancement, exécutée dans un shell de connexion. `{cmd}` et `{title}` sont remplacés par des arguments déjà entre guillemets : n’en ajoutez pas dans le modèle.
- **`keystroke`** : pour les terminaux sans aucune interface de contrôle. NeoShuttle place `app` au premier plan, appuie sur ⌘N ou ⌘T, attend `delay` secondes, puis saisit la commande et appuie sur Retour. L’autorisation Accessibilité est nécessaire. Si le focus change pendant l’attente, la commande n’est pas envoyée.

Un terminal personnalisé portant le même nom qu’un terminal intégré est prioritaire.

## Autorisations

| Autorisation | Quand elle est nécessaire | Où l’accorder |
|---|---|---|
| Automatisation | Exécution de commandes dans Terminal, iTerm et Ghostty | Réglages Système › Confidentialité et sécurité › Automatisation |
| Accessibilité | Nouveaux onglets dans Terminal et Seedmux, et terminaux personnalisés utilisant la simulation de frappes | Réglages Système › Confidentialité et sécurité › Accessibilité |

NeoShuttle ne contacte GitHub que pour rechercher et télécharger les mises à jour ; la recherche automatique peut être désactivée dans **Général**. Seedmux est contrôlé par une interface locale, sur votre Mac. L’app ne collecte aucune donnée.

## Compiler depuis les sources

Vous avez besoin de Xcode et de [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). Le projet Xcode est généré à partir de `project.yml` et n’est pas conservé dans le dépôt.

```sh
git clone https://github.com/shaun17/NeoShuttle.git
cd NeoShuttle
xcodegen generate
open NeoShuttle.xcodeproj
```

### Signature

Par défaut, l’app reçoit une signature ad hoc : vous pouvez la compiler et la lancer sans compte développeur. Cette signature change toutefois à chaque compilation, et macOS redemande donc sans cesse les autorisations Automatisation et Accessibilité. Utiliser votre propre certificat évite ce problème :

```sh
cp Config/Signing.local.xcconfig.example Config/Signing.local.xcconfig
# Renseignez votre Team ID et le préfixe de Bundle ID. Ce fichier n’est jamais commité.
```

### Tests

```sh
xcodebuild -project NeoShuttle.xcodeproj -scheme NeoShuttle test
```

Après avoir généré le projet, exécutez `Scripts/test_localization_fallback.sh` pour vérifier le choix de la langue et le repli sur l’anglais sans lancer l’app.

`NeoShuttleCore` contient toute la logique pure (lecture et écriture de la configuration, ssh_config, échappement et modèles, détection de l’invite) et est couvert par des tests unitaires. `NeoShuttle` regroupe l’app de la barre des menus, la fenêtre de réglages et les lanceurs de terminaux.

### Créer un DMG

```sh
Scripts/build_dmg.sh
```

Cette commande crée `NeoShuttle-<version>-development.dmg` et son fichier `.sha256` dans `dist/`, pour une installation sur vos propres Mac. Pour distribuer l’app à d’autres personnes, il vous faut un certificat Developer ID et un profil de trousseau `notarytool` :

```sh
RELEASE_MODE=developer-id NOTARY_KEYCHAIN_PROFILE=<profil> Scripts/build_dmg.sh
```

Le script signe l’app, la soumet à Apple pour notarisation et y agrafe le ticket. Il s’arrête dès qu’une étape échoue.

### Mises à jour intégrées

Les mises à jour intégrées reposent sur [Sparkle](https://sparkle-project.org). Une compilation de publication crée aussi un flux de mise à jour signé, `dist/appcast.xml`. Ajoutez-le à chaque fois à la release GitHub avec le DMG, sinon les copies installées ne pourront plus rechercher les mises à jour. Chaque publication doit aussi augmenter `CURRENT_PROJECT_VERSION` dans `project.yml`, que Sparkle utilise pour déterminer quelle version est la plus récente.

La clé privée de signature se trouve dans le trousseau de session de l’éditeur de l’app, et la clé publique correspondante est `SUPublicEDKey` dans `project.yml`. Les compilations Debug ne recherchent pas les mises à jour.

### Icônes

L’icône de l’app et celle de la barre des menus sont générées à partir des images sources de `Branding/` :

```sh
python3 Scripts/make-app-icon.py         # nécessite Pillow et numpy
python3 Scripts/make-menu-bar-icon.py    # nécessite Pillow
```

## Limites actuelles

- Ghostty, Seedmux et certains autres terminaux ne permettent pas de choisir l’apparence par son nom : `theme` ne fonctionne donc qu’avec Terminal et iTerm. Avec un autre terminal, les réglages n’affichent pas le thème.
- Seedmux n’a pas d’interface externe publique. NeoShuttle utilise l’interface de contrôle local que Seedmux fournit pour la collaboration entre agents ; cette partie peut donc nécessiter des adaptations après une mise à jour de Seedmux.
- Warp ne peut exécuter des commandes que par une Launch Configuration : il ouvre donc toujours une nouvelle fenêtre.
- L’enregistrement depuis la fenêtre de réglages reformate le fichier de configuration et ne conserve pas les commentaires JSON5.

## Remerciements

L’idée et le format de configuration viennent de [Shuttle](https://github.com/fitztrev/shuttle), de Trevor Fitzgerald. Les traductions anglaise et française de l’app ont été réalisées par [@leto1210](https://github.com/leto1210).

## Licence

[MIT](LICENSE)
