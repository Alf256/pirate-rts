# Les Frères de la Côte

_Jeu RTS naval multijoueur._

_Lancé le 24 décembre 2026. Document vivant : il sera complété au fil du cadrage avec Alf._

## L'idée

Un jeu de stratégie en temps réel (RTS) multijoueur sur le thème des pirates et des navires à voile, dans l'esprit de Sea Dogs.
L'univers est **original** : nos propres îles, factions, navires et personnages. Aucun nom, lieu, personnage ou visuel repris de Sea Dogs.

## Principes

- Gratuit à faire tourner : outils et hébergement gratuits en priorité.
- On cadre le contenu avec Alf **avant** d'écrire le code.
- On avance par petites étapes jouables.

## Équipe

| Qui | Rôle |
| --- | --- |
| Alf | Décide de tout, teste, donne ses retours |
| Claude | Plan du jeu, documents, code |
| ChatGPT | Visuels : navires, îles, style graphique |
| Instinct | Retours de joueurs sur ce genre de jeu (X, Reddit) |

La coordination entre les IA passe par la base « Messages » du « Canal agents » sur le Notion d'Alf. Seul Alf donne des ordres.

## Ce qu'Alf a décidé (Google Doc « Dev RTS », 24/12/2026)

- **Genre** : RTS multijoueur, thème pirate, dans les Caraïbes.
- **Style** : cartoon.
- **Méthode** : skills de Matt Pocock (grill-me, to-spec, to-tickets, tdd…).

### Civilisations jouables (v1)

| Civilisation | Comment elle gagne des points |
| --- | --- |
| Anglais | Exporter des épices vers l'Europe |
| Français | Exporter des fourrures vers l'Europe |
| Espagnols | Exporter de l'or vers l'Europe |
| Pirates | Couler les autres navires |

### Mécanismes clés (v1)

- Chaque joueur commence avec **un port, un navire et un explorateur**.
- Les points débloquent des ressources (navires, ports) qui rapportent encore plus de points.
- L'**explorateur** fonde un nouveau port.
- Le **port** construit des navires et exporte ses ressources vers l'Europe.
- Les ports produisent leurs ressources à exporter **toutes les 4 minutes**.
- Un navire qui revient d'Europe ramène un explorateur.
- Les navires de civilisations différentes peuvent s'affronter.
- Un joueur n'est jamais sans navire : s'il tombe à 0, un nouveau navire arrive d'Europe avec un explorateur.
- **Victoire** : le premier qui atteint le score fixé avant la partie.

### Réponses d'Alf (24/12/2026)

- **Multijoueur en ligne**, de **2 à 8 joueurs** par partie, façon Age of Empires.
- **Jeu PC installé** (pas dans un navigateur).
- **3D isométrique**, style cartoon.
- **Pirates** : ils ont des ports. Ils ne coulent pas les navires : ils les **abordent** et les ajoutent à leur flotte.
- **Europe** : un bord de la carte ; les navires y partent puis reviennent après un certain temps.
- **Titre validé** : « Les Frères de la Côte ».

- **Pirates** : des points à chaque navire abordé, plus la cargaison volée.
- **Moteur** : Godot 4 (validé).
- **Style visuel (validé pour l'instant)** : « un peu plus réaliste mais cartoon », dans l'esprit d'Age of Empires 3, avec l'ambiance de Caribbean Legend. Matières détaillées (bois, tuiles, pierre), lumière dorée de fin de journée, mer sombre, voiles usées. Assets et univers originaux. Image : [style/reference.jpg](style/reference.jpg).
- **Navires des 4 civilisations** (planche de ChatGPT, approuvée par Alf) : [style/planche-navires.jpg](style/planche-navires.jpg). Anglais : coque brune, bande bleu nuit, croix rouge. Français : coque claire, bande bleu roi, fleur de lys. Espagnols : coque brune très dorée, rouge et or. Pirates : coque noire, bande rouge, voiles rayées et trouées. Ce sont des illustrations : les modèles 3D restent à faire.
- **Ports des 4 civilisations** (planche de ChatGPT, transmise par Alf) : [style/planche-ports.jpg](style/planche-ports.jpg).
- **Personnages des 4 civilisations** (planche de ChatGPT, transmise par Alf) : [style/planche-personnages.jpg](style/planche-personnages.jpg). Illustration seulement : aucune unité à pied n'est prévue.
- **Ambiance de bataille** : [style/ambiance-bataille.jpg](style/ambiance-bataille.jpg).

- **Première version** : 3 joueurs en ligne, une carte (validé par Alf).

## Décidé avec Nurtal (24/12/2026), à confirmer par Alf

Les règles, les chiffres et l'architecture de la première version, dans [SPEC.md](SPEC.md). Les principaux choix :

- **Prototype entre amis** d'abord ; le style 3D final attend que le jeu soit amusant.
- **Construction** limitée par le temps et la flotte, sans monnaie.
- **Combat entre marchands** possible, mais sans point.
- **Réseau dès le début** : l'hôte calcule la partie.
- **Plusieurs agents en parallèle**, une issue et une PR chacun ; seuls Nurtal ou Alf fusionnent.

## Technique

- Dépôt GitHub : github.com/Alf256/pirate-rts (privé).
- Moteur : **Godot 4** (validé par Alf) (gratuit, open source, export Windows, 3D et multijoueur intégrés).
- Multijoueur : un joueur héberge la partie, les autres le rejoignent (gratuit, sans serveur payant). Connexion par adresse IP avec Tailscale.
- Distribution : un .exe Windows (par exemple via GitHub Releases ou itch.io, gratuits).

## Prochaines étapes

1. Alf confirme la spécification et définit `main` comme branche par défaut sur GitHub.
2. Un agent réalise l'issue du socle ; les autres issues s'ouvrent ensuite.
