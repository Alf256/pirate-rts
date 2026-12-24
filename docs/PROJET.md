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

## Décisions prises

- Genre : RTS naval multijoueur, thème pirates.
- Univers original.
- Méthode de travail : skills de Matt Pocock (grill-me, to-spec, to-tickets, tdd…).

## Questions ouvertes (à trancher avec Alf)

1. Multijoueur en ligne (chacun chez soi) ou local (même écran / même réseau) ?
2. Nombre de joueurs : 2, jusqu'à 4, plus ?
3. Plateforme : navigateur PC, téléphone, les deux ?
4. Type de jeu : bataille de flottes (on dirige plusieurs navires) ou un navire par joueur avec commerce, ports et abordages ?
5. Vue : 2D vue du dessus, ou vraie 3D ?
6. Nom du jeu : « Les Frères de la Côte » à confirmer.

## Technique (à décider après le cadrage)

- Dépôt GitHub : github.com/Alf256/pirate-rts (privé).
- Hébergement : probablement Cloudflare Workers, comme ses autres projets (déploiement auto depuis `main`).
- Moteur et serveur multijoueur : à choisir selon les réponses ci-dessus.

## Prochaines étapes

1. Alf répond aux questions ouvertes.
2. Aperçus visuels de style à choisir.
3. Spécification détaillée du premier prototype jouable.
