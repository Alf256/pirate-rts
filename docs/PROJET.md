# Les Frères de la Côte (nom provisoire)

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

## Questions ouvertes (à trancher avec Alf)

1. Multijoueur en ligne (chacun chez soi) ou local (même écran / même réseau) ?
2. Nombre de joueurs par partie : 2 à 4 (une civilisation chacun) ?
3. Plateforme : navigateur PC, téléphone, les deux ?
4. Vue : 2D vue du dessus, ou 3D cartoon ?
5. Pirates : ont-ils des ports ? Comment obtiennent-ils de nouveaux navires ?
6. L'Europe : un bord de la carte où les navires partent et reviennent après un temps ?
7. Le titre « Les Frères de la Côte » est-il validé ?

## Technique (à décider après le cadrage)

- Dépôt GitHub : github.com/Alf256/pirate-rts (privé).
- Hébergement : probablement Cloudflare Workers, comme ses autres projets (déploiement auto depuis `main`).
- Moteur et serveur multijoueur : à choisir selon les réponses ci-dessus.

## Prochaines étapes

1. Alf répond aux questions ouvertes (source : Google Doc « Dev RTS » sur son Drive, lié dans Notion page « DEV RTS »).
2. Aperçus visuels de style à choisir.
3. Spécification détaillée du premier prototype jouable.
