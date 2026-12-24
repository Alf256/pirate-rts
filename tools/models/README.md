# Modèles et textures du jeu

Tout est fabriqué par ces scripts, d'après les planches de `docs/style/`, sauf les navires, les forts, les pontons, les objets des quais, les falaises, les rochers, une partie des plantes et la boussole de l'accueil. Ils viennent de [Poly Haven](https://polyhaven.com), libres de droits ([CC0](https://polyhaven.com/license)) : aucune licence à suivre.

| Civilisation | Modèle d'origine |
|---|---|
| Anglais | [Ship Pinnace](https://polyhaven.com/a/ship_pinnace) |
| Français | [Dutch Ship Large 02](https://polyhaven.com/a/dutch_ship_large_02) |
| Espagnols | [Dutch Ship Large 01](https://polyhaven.com/a/dutch_ship_large_01) |
| Pirates | [Dutch Ship Medium](https://polyhaven.com/a/dutch_ship_medium) |

Auteurs : James Ray Cock, Nicolò Zubbini et Rico Cilliers, avec Yann Kervran pour le gréement de la pinasse.

| Décor des ports | Modèle d'origine | Auteurs |
|---|---|---|
| Tour, rempart | [Modular Fort 01](https://polyhaven.com/a/modular_fort_01) | Rico Cilliers |
| Porte du rempart | [Large Castle Door](https://polyhaven.com/a/large_castle_door), ou [Large Iron Gate](https://polyhaven.com/a/large_iron_gate) chez les Français | Tina, Josh Dean |
| Ponton | [Modular Wooden Pier](https://polyhaven.com/a/modular_wooden_pier) | Rico Cilliers |
| Canon | [Cannon 01](https://polyhaven.com/a/cannon_01) | Yann Kervran, James Ray Cock |
| Coffre | [Treasure Chest](https://polyhaven.com/a/treasure_chest) | Rico Cilliers |
| Tonneau, seau, lanterne | [Wine Barrel 01](https://polyhaven.com/a/wine_barrel_01), [Wooden Bucket 01](https://polyhaven.com/a/wooden_bucket_01), [Wooden Lantern 01](https://polyhaven.com/a/wooden_lantern_01) | James Ray Cock |
| Caisses | [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01), [Wooden Crate 02](https://polyhaven.com/a/wooden_crate_02) | James Ray Cock, Jurita Burger |
| Panier | [Wicker Basket 01](https://polyhaven.com/a/wicker_basket_01) | Kuutti Siitonen |

| Décor des îles et de l'accueil | Modèle d'origine | Auteurs |
|---|---|---|
| Falaise | [Coastal Cliff 02](https://polyhaven.com/a/coastal_cliff_02) | Rob Tuytel |
| Blocs des grèves | [Coast Rocks 05](https://polyhaven.com/a/coast_rocks_05) | Rob Tuytel |
| Rochers et éperons | [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen |
| Bois flotté | [Dead Tree Trunk 02](https://polyhaven.com/a/dead_tree_trunk_02) | Jenelle van Heerden, Rico Cilliers |
| Fougère, anthurium, calathéa, pachira | [Fern 02](https://polyhaven.com/a/fern_02), [Anthurium Botany 01](https://polyhaven.com/a/anthurium_botany_01), [Calathea Orbifolia 01](https://polyhaven.com/a/calathea_orbifolia_01), [Pachira Aquatica 01](https://polyhaven.com/a/pachira_aquatica_01) | Rob Tuytel, Rico Cilliers |
| Arbre des îles | [Island Tree 02](https://polyhaven.com/a/island_tree_02) | Rob Tuytel, Rico Cilliers |
| Boussole | [Seadogs Compass](https://polyhaven.com/a/seadogs_compass) | Benny Weimer |

- **Modèles** (`assets/models/*.glb`) : `npm install`, `npx playwright install chromium`, puis `npm run build`. Pour un seul modèle : `node build.js palm`.
- **Navires** (`ship_*.glb`, `galleon*.jpg`, `pinnace*.jpg`) : `sources.js` télécharge les modèles d'origine dans `sources/`, sans les versionner ; `historic.js` les allège ; `ships.js` y pose voiles, pavillons, canons et marins. `ship.gdshader` repeint les moulures rouges d'origine aux couleurs de chaque civilisation.
- **Forts, pontons et objets des quais** (`fort.jpg`, `goods.jpg` et leurs reliefs) : `scans.js` allège les modèles d'origine et range leurs images dans deux images communes. Les matériaux `fort_*.tres` donnent à chaque civilisation sa couleur de pierre.
- **Textures des ports et des étoffes** (`assets/models/atlas.jpg`, son relief `atlas_normal.jpg`, et `cloth.png`) : dessinées par `textures.js`, refaites à chaque `npm run build`. Tous les modèles partagent ces images ; `FactionModels` leur donne les matériaux `.tres` du même nom.
- **Sols** (`assets/world/ground.webp`) : `python3 tools/models/ground_textures.py` (numpy, scipy, Pillow), six images empilées dans `ground.webp` et six couches de données hauteur/rugosité/occlusion dans `ground_surface.webp`. Ordre : sable, herbe, sous-bois, herbe sèche, roche, terre ; identique à `island.gdshader`.
- **Textures de la mer et de la fumée** (`assets/world/`, `assets/effects/`) : `python3 tools/models/world_textures.py` depuis la racine du dépôt, avec `numpy`, `scipy` et `pillow`.
- **Matières détaillées** : `python3 tools/generate_model_surfaces.py` et `python3 tools/generate_architecture.py` : textures de détail et quinze matières de base architecturales. Les motifs de faction et l’atlas de couleurs restent inchangés.
- **Feuillages** (`assets/models/foliage.webp`) : peints par `foliage.js` à chaque `npm run build`, partagés par toutes les plantes. La moitié basse vient de Poly Haven : `wilds.js` y range la matière de chaque falaise, rocher et plante allégés, et photographie un rameau de l'arbre des îles pour en couvrir la couronne.
- **Boussole de l'accueil** (`assets/models/compass.webp`) : photographiée par `compass.js` sur fond transparent.
- **Sols** (`assets/world/ground.webp`) : `python3 tools/models/ground_textures.py`, six images empilées : sable, herbe, sous-bois, herbe sèche, roche, terre. L'ordre est celui de `island.gdshader`.
- **Vagues et écume** (`assets/world/waves.webp`, `foam.webp`) : calculées par `python3 tools/models/sea_textures.py`, avec `numpy` et `pillow`. Rien n'est téléchargé. Les vagues sont 32 images empilées d'une houle qui boucle en 8 secondes ; les constantes du début du script sont aussi dans `sea.gdshader`.
- **Textures de la mer et de la fumée** (`assets/world/`, `assets/effects/`) : `python3 tools/models/world_textures.py` depuis la racine du dépôt, avec `numpy` et `pillow`.

| Fichier | Contenu |
|---|---|
| `foliage.js` | Feuilles, palmes, écorces et herbes peintes |
| `nature.js` | Arbres, plantes basses et rochers ; `_far` : la version simple, vue de loin |
| `wilds.js` | Falaises, rochers et plantes de Poly Haven, allégés, de près et de loin |
| `compass.js` | Image de la boussole de l'accueil |
| `deposits.js` | Gisements : mine, gibier et plantation de canne |
| `ships.js` | Un navire par civilisation ; l'avant regarde +X |
| `sources.js` | Téléchargement des modèles de Poly Haven |
| `historic.js` | Navires de Poly Haven : lecture et allègement, qui sert aussi aux autres modèles |
| `scans.js` | Fort, ponton et objets de Poly Haven ; `scan` et `fortPiece` les posent dans un modèle |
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
