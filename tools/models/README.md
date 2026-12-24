# Modèles et textures du jeu

Tout est fabriqué par ces scripts, d'après les planches de `docs/style/`, sauf les coques, les gréements et les textures des navires. Ils viennent de quatre modèles historiques de [Poly Haven](https://polyhaven.com), libres de droits ([CC0](https://polyhaven.com/license)) : aucune licence à suivre.

| Civilisation | Modèle d'origine |
|---|---|
| Anglais | [Ship Pinnace](https://polyhaven.com/a/ship_pinnace) |
| Français | [Dutch Ship Large 02](https://polyhaven.com/a/dutch_ship_large_02) |
| Espagnols | [Dutch Ship Large 01](https://polyhaven.com/a/dutch_ship_large_01) |
| Pirates | [Dutch Ship Medium](https://polyhaven.com/a/dutch_ship_medium) |

Auteurs : James Ray Cock, Nicolò Zubbini et Rico Cilliers, avec Yann Kervran pour le gréement de la pinasse.

- **Modèles** (`assets/models/*.glb`) : `npm install`, `npx playwright install chromium`, puis `npm run build`. Pour un seul modèle : `node build.js palm`.
- **Navires** (`ship_*.glb`, `galleon*.jpg`, `pinnace*.jpg`) : `sources.js` télécharge les modèles d'origine dans `sources/`, sans les versionner ; `historic.js` les allège ; `ships.js` y pose voiles, pavillons, canons et marins. `ship.gdshader` repeint les moulures rouges d'origine aux couleurs de chaque civilisation.
- **Textures des ports et des étoffes** (`assets/models/atlas.jpg`, son relief `atlas_normal.jpg`, et `cloth.png`) : dessinées par `textures.js`, refaites à chaque `npm run build`. Tous les modèles partagent ces images ; `FactionModels` leur donne les matériaux `.tres` du même nom.
- **Feuillages** (`assets/models/foliage.png`) : peints par `foliage.js` à chaque `npm run build`, partagés par toutes les plantes.
- **Sols** (`assets/world/ground.webp`) : `python3 tools/models/ground_textures.py`, six images empilées : sable, herbe, sous-bois, herbe sèche, roche, terre. L'ordre est celui de `island.gdshader`.
- **Textures de la mer et de la fumée** (`assets/world/`, `assets/effects/`) : `python3 tools/models/world_textures.py` depuis la racine du dépôt, avec `numpy` et `pillow`.

| Fichier | Contenu |
|---|---|
| `foliage.js` | Feuilles, palmes, écorces et herbes peintes |
| `nature.js` | Arbres, plantes basses et rochers ; `_far` : la version simple, vue de loin |
| `deposits.js` | Gisements, et la souche qui marque un terrain libre |
| `ships.js` | Un navire par civilisation ; l'avant regarde +X |
| `sources.js`, `historic.js` | Navires de Poly Haven : téléchargement, lecture et allègement |
| `ports.js` | Un port par civilisation et l'emplacement libre ; le ponton regarde +X |
| `buildings.js` | Entrepôt, chantier naval, tour et maisons de chaque civilisation, et l'échafaudage d'une construction |
| `houses.js`, `roofs.js`, `towers.js` | Murs, baies, toits et tours, dans le style de chaque civilisation |
| `props.js` | Objets posés dans les ports : caisses, canons, étals, barques… |
| `yards.js` | Abords des maisons et des quais : clôtures, potagers, linge, bûches, poissons, filets, enseignes |
| `people.js` | Colons, marins et habitants des ports ; chaque pièce porte le numéro du membre que `people.gdshader` anime |
| `builder.js` | Assemblage des pièces et coordonnées de texture |
| `occlusion.js` | Ombre des recoins, calculée d'avance dans UV2 |
| `relief.js` | Grain, usure et relief des matières |
| `pictures.js`, `emblems.js` | Portes, fenêtres, volets, bannières et pavillons |

`Builder.mark` et `Builder.route` posent des repères dans un modèle (`smoke_0`, `stand_guard_2`, `walk_docker_1_6`). `game/ports/town_life.gd` y met la fumée et les habitants.

Une nouvelle matière décale les autres dans `atlas.jpg` : refais alors tous les modèles avec `npm run build`.

Les fichiers produits sont versionnés : il n'y a rien à lancer pour jouer.
