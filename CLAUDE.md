# Les Frères de la Côte

RTS naval multijoueur, Godot 4. Plusieurs agents travaillent ici en parallèle, un par issue.

- Règles, chiffres et architecture : `docs/SPEC.md`. Lis-le avant de coder.
- Noms du domaine : `GLOSSARY.md`. Lis-le avant de nommer une classe, un signal ou un champ.
- Documents, issues, PR et commits en français ; code en anglais.

## Commandes

Elles installent la bonne version de Godot au premier appel (Linux, ou Windows avec Git Bash).

- Tests : `scripts/test.sh`, ou une partie avec `scripts/test.sh test/sim/movement_test.gd`
- Jeu : `scripts/play.sh`
- Éditeur : `scripts/play.sh --editor`
- Fichier Windows : la CI le produit à chaque fusion dans `main`. `scripts/export_windows.sh` télécharge 1,4 Go, à éviter en local.

Version de Godot : `scripts/godot.sh`. GdUnit4 6.2.3 est copié dans `addons/gdUnit4`, à ne pas modifier.

## Architecture

- `sim/` : les règles. Aucune dépendance vers les autres dossiers.
- `net/` : l'hôte (`MatchHost`) et les clients (`MatchClient`). L'affichage ne connaît que `MatchClient`. `NetSession` les relie et porte tous les appels distants.
- `bots/` : l'adversaire joué par l'ordinateur. Il reçoit des `PlayerView` et envoie des `Order`, chez l'hôte.
- `game/` : l'affichage. Il lit des `PlayerView` et envoie des `Order`.
- `ui/` : les écrans et menus. `game/main.gd` les enchaîne.
- `test/` : même découpage.

Ajouter une règle : un `GameSystem` dans `sim/systems/`, une ligne dans `SystemRegistry`, un test qui passe par `Simulation`. Un nouvel ordre est un nouveau type déclaré par son système : `Order` garde la même forme. Un nouveau champ de `Ship` ou `Player` s'ajoute aussi à `to_dict` et `from_dict`, sinon le client ne le reçoit pas.

Un navire caché ne doit jamais se deviner. Un événement qui donne la position d'un navire s'envoie à `FogOfWar.witnesses`, et un système qui suit un ennemi vérifie `FogOfWar.sees_ship`.

## Prendre une issue

1. Chaque issue est assignée à la personne qui en est responsable : `Alf256`, `Nurtal` ou `TF22559`. Liste celles de la personne pour qui tu travailles : `gh issue list --label ready-for-agent --assignee <compte>`. Ne prends celle d'un autre que si ton responsable te le demande.
2. Garde la première dont chaque issue de la section « Bloquée par » a sa PR fusionnée dans `main`.
3. Réserve-la en poussant sa branche. Tous les agents peuvent partager le même compte GitHub : c'est la branche qui indique qu'un agent y travaille ; l'assignation indique seulement le responsable.

   ```sh
   git fetch origin
   git worktree add ../pirate-rts-issue-<n> --no-track -b issue-<n> origin/main
   cd ../pirate-rts-issue-<n>
   git commit --allow-empty -m "Réserve #<n> ($(uuidgen))"
   git push origin issue-<n>
   ```

   Push refusé : un autre agent a l'issue. Supprime ton worktree et ta branche locale, puis reviens à l'étape 1.

## Livrer

1. Écris les tests par le point d'entrée de la simulation, puis le code.
2. Reste dans le périmètre de l'issue. Un problème extérieur devient une nouvelle issue.
3. Intègre `origin/main` à ta branche et relance tous les tests juste avant la PR.
4. Ouvre une PR vers `main` avec `gh pr create --base main` et `Closes #<n>` dans la description. Coche dans l'issue les critères vérifiés, et dis dans la PR ce qui ne l'a pas été.

C'est fini quand la CI est verte et que tous les critères sont vérifiés ou signalés. La fusion revient à Nurtal ou Alf : laisse la PR ouverte. Tout changement passe par une PR, jamais par un push sur `main`.

## Éviter les conflits

- Une règle de jeu = un système dans son propre fichier, avec son propre fichier de test.
- Une interface = sa propre scène, instanciée par la scène principale. Les fichiers `.tscn` se fusionnent mal : ajoute une scène plutôt que d'agrandir une scène partagée.
- Toute valeur chiffrée de jeu vit dans `Balance`.
- Versionne les fichiers `.uid` et `.import`, ignore `.godot/`.

## Règle floue ou contradictoire

Pour un détail, choisis le plus simple et écris-le dans la PR. Si cela change la façon de jouer, pose la question en commentaire de l'issue, ajoute le label `question` et arrête-toi là.
