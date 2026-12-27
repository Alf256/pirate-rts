<img src="assets/icon.png" alt="Blaireau pirate, emblème du jeu" width="160" align="right">

# Les Frères de la Côte

![Navire pirate et navire français devant un port des Caraïbes](docs/style/reference.jpg)

**Les Frères de la Côte** est un jeu de stratégie en temps réel (RTS) multijoueur en ligne, dans les Caraïbes au temps de la piraterie. Chaque joueur part d'un port, d'un navire et d'un explorateur. Il fonde des ports, agrandit sa flotte et fait traverser l'océan à ses cargaisons, pendant que les pirates cherchent à s'en emparer.

| | |
| --- | --- |
| **Genre** | Stratégie en temps réel, navale |
| **Joueurs** | 2 à 8 en ligne, 3 dans la première version |
| **Plateforme** | PC Windows, jeu installé |
| **Vue** | 3D isométrique |
| **Moteur** | Godot 4 |
| **État** | Règles de la première version fixées, code pas encore commencé |

L'univers est original : navires, ports, îles et personnages sont créés pour ce jeu.

> Les règles détaillées et les chiffres sont dans [docs/SPEC.md](docs/SPEC.md), qui fait référence. Ils ont été décidés avec Nurtal le 24/12/2026, restent **à confirmer par Alf** et changeront après les premiers essais.

## Le but du jeu

Le premier joueur qui atteint le score fixé avant la partie gagne. Score proposé : 2 000 points.

## Les quatre civilisations

![Les navires anglais, français, espagnol et pirate](docs/style/planche-navires.jpg)

| Civilisation | Comment elle marque des points | Comment on la reconnaît |
| --- | --- | --- |
| **Anglais** | Exporte ses récoltes vers l'Europe | Coque brune, bande bleu nuit, croix rouge |
| **Français** | Exporte ses récoltes vers l'Europe | Coque claire, bande bleu roi, fleur de lys |
| **Espagnols** | Exporte ses récoltes vers l'Europe | Coque brune très dorée, rouge et or |
| **Pirates** | Aborde les navires et vole leur cargaison | Coque noire, voiles rayées et trouées, pavillon noir |

### Leurs ports

![Les ports anglais, français, espagnol et pirate](docs/style/planche-ports.jpg)

- **Anglais** : maisons à colombages, toits rouges, tour carrée en pierre.
- **Français** : façades claires, toits bleus, dôme et tour ronde.
- **Espagnols** : arcades, crépi clair, toits de tuiles orangées, clocher.
- **Pirates** : cabanes de bois rafistolées, palissade et tour de guet.

### Leurs hommes

![Officier, marin, soldat et porteur de chaque civilisation](docs/style/planche-personnages.jpg)

Un officier, un marin, un soldat et un porteur par civilisation, et un équipage armé pour les pirates. Ces personnages donnent l'ambiance : le navire reste la seule unité du jeu.

## Comment se déroule une partie

1. **Départ.** Chaque joueur a un port, un navire et un explorateur.
2. **Production.** Le port bâtit des exploitations sur les gisements proches, avec des charrettes qui y portent les ressources : or, épices, fourrures, nourriture ou pierre. Chacune travaille ensuite seule et envoie une charrette toutes les 4 minutes. Le bois vient d'une scierie, qui abat les arbres autour d'elle.
3. **Export.** Un navire charge de l'or, des épices ou des fourrures et part vers l'Europe, située au bord de la carte. Les points sont marqués à la sortie de la carte.
4. **Retour.** Le navire revient après 60 secondes, à l'endroit choisi par le joueur, avec un nouvel explorateur à bord.
5. **Expansion.** L'explorateur fonde un nouveau port, qui produit à son tour et construit des navires.
6. **Affrontement.** Les navires de civilisations différentes peuvent se battre. Il faut donc choisir entre escorter ses convois, attaquer ceux des autres et s'étendre.

**Personne n'est éliminé.** Un joueur qui n'a plus aucun navire en reçoit un d'Europe, avec un explorateur à bord.

## Les points

Les points servent à gagner, mais aussi à grandir : plus on en a, plus on peut avoir de navires et de ports.

**Les points ne se dépensent pas.** Atteindre un palier augmente les limites, et le score ne redescend jamais.

| Score atteint | Navires maximum | Ports maximum |
| --- | --- | --- |
| 0 | 2 | 2 |
| 100 | 3 | 2 |
| 200 | 4 | 3 |
| 400 | 6 | 4 |
| 600 | 8 | 5 |
| 800 | 10 | 6 |

| Action | Points |
| --- | --- |
| Cargaison livrée en Europe | 50 |
| Navire abordé par les pirates | 50 |
| Cargaison volée à bord de ce navire | 50 de plus |

Avec ces valeurs, une partie sans attaque dure environ 32 minutes entre joueurs simulés, pour 30 visées. Reste à le vérifier entre vrais joueurs.

## Combat et abordage

- **Canons.** Un navire tire par ses flancs. Sa position compte donc autant que sa puissance. Chaque boulet touche ou manque : la chance dépend du niveau du navire, de la distance et du canon.
- **Navire coulé.** Un navire sans points de coque coule, et sa cargaison est perdue.
- **Abordage.** Réservé aux pirates. Ils n'ont pas intérêt à couler leur cible : ils la capturent et l'ajoutent à leur flotte.
- **Réussir un abordage.** Affaiblir la cible sous la moitié de sa coque, puis rester collé à elle pendant 5 secondes.
- **Flotte pirate pleine.** Les points sont marqués, mais le navire capturé est sabordé.

## Jouer les pirates

- Ils ont des ports, où ils construisent leurs navires.
- Leurs ports ne produisent pas de cargaison : tous leurs points viennent des abordages.
- Capturer un navire qui revient d'Europe donne aussi l'explorateur à bord. C'est ainsi que les pirates s'étendent.

## Style visuel

Un rendu un peu réaliste, avec des proportions de dessin animé : bois, tuiles et pierre détaillés, lumière dorée de fin de journée, mer sombre au large et turquoise près des plages, voiles gonflées et usées.

![Bataille navale au coucher du soleil](docs/style/ambiance-bataille.jpg)

Ces images sont des références. Les modèles 3D sont fabriqués pour le jeu, ou viennent de [Poly Haven](https://polyhaven.com), dans le domaine public : navires, forts, pontons, marchandises, rochers et une partie des plantes. Les aras, les blaireaux, les mouettes, les baleines, la baleinière, la mule, sa charrette, le maïs et les personnages viennent de Sketchfab (licence CC BY 4.0). Leur liste et leurs auteurs sont dans [`tools/models/README.md`](tools/models/README.md). Les ressources et leurs exploitations réutilisent deux objets et deux roches du même site : Wicker Basket 01 (Kuutti Siitonen), Wooden Crate 01 (James Ray Cock), Marble Cliff 01 et Marble Cliff 04 (Amal Kumar). Le détail est dans [`assets/v3/models/SOURCES.md`](assets/v3/models/SOURCES.md).

Les neuf scènes du livre de bord sont des planches fournies par Alf ; ses autres images sont des rendus faits pour le jeu, avec des modèles libres. Les auteurs sont dans [`assets/skills/SOURCES.md`](assets/skills/SOURCES.md).

Le titre et les boutons de l'écran de lancement utilisent la police IM Fell English SC d'Igino Marini, d'après des caractères du XVIIe siècle ([licence OFL](assets/fonts/im_fell_english_sc_LICENSE.txt)). Les parchemins utilisent IM Fell English, du même auteur ([licence OFL](assets/fonts/im_fell_english_LICENSE.txt)), et l'écriture à la main Homemade Apple de Font Diner ([licence Apache 2.0](assets/fonts/homemade_apple_LICENSE.txt)).

## Première version jouable

**3 joueurs en ligne, une seule carte : Français, Espagnols et Pirates.** Deux civilisations marchandes et un pirate suffisent pour tester toutes les règles.

**Dedans**

- Une carte avec des îles, des emplacements de ports et le bord « Europe »
- Port, navire, explorateur, et une cargaison toutes les 4 minutes
- Export, retour avec explorateur, fondation de ports
- Canons, abordage, navire de secours
- Score, paliers et écran de victoire
- Créer une partie et la rejoindre

**Plus tard**

- Les Anglais, puis les parties jusqu'à 8 joueurs
- Plusieurs types de navires et plusieurs cartes
- L'attaque des ports
- Le vent
- Des adversaires contrôlés par l'ordinateur
- La musique et les sons définitifs

### Étapes

Le travail est découpé en [issues GitHub](https://github.com/Alf256/pirate-rts/issues). Le jeu en ligne est présent dès le début, et les modèles 3D dans le style final attendent que le prototype soit amusant.

## Technique

- **Moteur** : Godot 4, gratuit et open source.
- **En ligne** : un joueur héberge la partie et les autres le rejoignent, sans serveur payant. Si l'hôte quitte, la partie s'arrête.
- **Connexion entre joueurs** : par adresse IP, avec Tailscale (gratuit, à installer par chaque joueur).
- **Distribution** : un fichier `.exe` pour Windows. Voir [Jouer entre amis](docs/JOUER.md).

## Équipe

| Qui | Rôle |
| --- | --- |
| Alf | Idée du jeu, décisions, essais |
| Claude | Conception, documents et code |
| ChatGPT | Illustrations de référence |
| Instinct | Retours de joueurs sur les jeux du même genre |

Le journal des décisions est dans [docs/PROJET.md](docs/PROJET.md).
