# Modèles et textures du jeu

Tout est fabriqué par ces scripts, d'après les planches de `docs/style/`, sauf les navires, les forts, les pontons, les objets des quais, les falaises, les rochers, une partie des plantes, la boussole de l'accueil, les aras, le blaireau, la mouette, les baleines, la baleinière et le corps des soldats. Tout est libre de droits (CC0), sauf ces animaux et la baleinière, dont il faut citer les auteurs (CC BY 4.0) : voir plus bas. Le corps vient de MakeHuman, le reste de [Poly Haven](https://polyhaven.com) ([licence](https://polyhaven.com/license)).

| Navire | Modèle d'origine |
|---|---|
| Frégate, vaisseau de ligne | [Ship Pinnace](https://polyhaven.com/a/ship_pinnace) |
| Galion | [Dutch Ship Large 01](https://polyhaven.com/a/dutch_ship_large_01) |
| Baleinier | [Dutch Ship Large 02](https://polyhaven.com/a/dutch_ship_large_02) |
| Brigantin | [Dutch Ship Medium](https://polyhaven.com/a/dutch_ship_medium) |
| Goélette, chébec, patache, aviso | coque de [Dutch Ship Medium](https://polyhaven.com/a/dutch_ship_medium), gréement fait pour le jeu |

Le deuxième pont du vaisseau de ligne et l'équipement du baleinier sont faits pour le jeu.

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

| Soldats | Modèle d'origine | Auteurs |
|---|---|---|
| Corps, visage et mains | [MakeHuman](http://www.makehumancommunity.org), libre de droits ([CC0](https://creativecommons.org/publicdomain/zero/1.0/)) depuis septembre 2020, lu dans le paquet npm [`ara3d-data`](https://www.npmjs.com/package/ara3d-data) 1.4.0 | Data Collection AB, Joel Palmius, Jonas Hauquier |

Leurs vêtements, coiffes, barbes et armes sont faits pour le jeu.

- **Modèles** (`assets/models/*.glb`) : `npm install`, `npx playwright install chromium`, puis `npm run build`. Pour un seul modèle : `node build.js palm`.
- **Navires** (`ship_*.glb`, `galleon*.jpg`, `pinnace*.jpg`) : `sources.js` télécharge les modèles d'origine dans `sources/`, sans les versionner ; `historic.js` les allège ; `hulls.js` en refaçonne la coque selon les plans de `ship_plans.js`, et `ships.js` y pose voiles, pavillons, canons et marins. Il y a un seul modèle par navire : dans le jeu, `ShipModels` lui donne les couleurs d'un camp ; `ship.gdshader` repeint les moulures de la coque et `cloth.gdshader` choisit la colonne du camp dans l'image des voiles.
- **Soldats** (`soldiers_*.glb`, `gunners.glb`, `pikemen.glb`, `bombers.glb`) : `human.js` choisit une carrure, met le corps en pose et le mesure ; `tailor.js` tend chaque vêtement à quelques millimètres de la peau, puis retire ce qu'un autre cache ; `soldiers.js` compose les tenues. Sous les vêtements, il n'y a pas de corps. `UV2.y` porte le numéro du membre et, après la virgule, l'avancée le long du membre : `soldiers.gdshader` s'en sert pour plier coudes et genoux. S'il faut changer la pose, reporter les articulations en tête de ce shader.
- **Forts, pontons et objets des quais** (`fort.jpg`, `goods.jpg` et leurs reliefs) : `scans.js` allège les modèles d'origine et range leurs images dans deux images communes. Les matériaux `fort_*.tres` donnent à chaque civilisation sa couleur de pierre.
- **Textures des ports et des étoffes** (`assets/models/atlas.jpg`, son relief `atlas_normal.jpg`, et `cloth.png`) : dessinées par `textures.js`, refaites à chaque `npm run build`. Tous les modèles partagent ces images ; `FactionModels` leur donne les matériaux `.tres` du même nom.
- **Matières des modèles** (`assets/models/surface_detail.webp`) : `python3 tools/models/detail_textures.py`. Dix grains répétables, posés par-dessus les images d'origine des modèles : bois, calcaire, crépi, terre cuite, lin, métal, chanvre, feuille, cuir, fourrure. Rouge et vert portent le relief, bleu la rugosité, alpha la patine. `surface_detail.gdshaderinc` choisit le grain.
- **Murs, toits et planches** (`assets/models/architecture_albedo.webp`, `architecture_surface.webp`) : `python3 tools/models/architecture_textures.py`. Quinze matières qui remplacent, à l'affichage, les quinze premières cases de `atlas.jpg`. Les couleurs unies, portes, fenêtres et bannières viennent toujours de l'atlas. À la distance de jeu, un pixel couvre plusieurs points du dessin : garder de grands motifs et des joints sombres, sinon la matière disparaît.
- **Sols** (`assets/world/ground.webp`, `ground_surface.webp`) : `python3 tools/models/ground_textures.py`. Six couleurs empilées, et leurs hauteur, rugosité et ombre des creux : sable, herbe, sous-bois, herbe sèche, roche, terre. L'ordre est celui de `island.gdshader`.
- **Fumée** (`assets/effects/puff.png`) : `python3 tools/models/smoke_texture.py`, pour les cheminées, les tirs et les naufrages.
- Les quatre scripts ci-dessus demandent `numpy`, `scipy` et `pillow`, et ne téléchargent rien.
- **Feuillages** (`assets/models/foliage.webp`) : peints par `foliage.js` à chaque `npm run build`, partagés par toutes les plantes. La moitié basse vient de Poly Haven : `wilds.js` y range la matière de chaque falaise, rocher et plante allégés, et photographie un rameau de l'arbre des îles pour en couvrir la couronne.
- **Boussole** (`assets/models/compass.webp`) : plus affichée depuis l'écran de lancement animé, gardée pour resservir ; photographiée par `compass.js` sur fond transparent.
- **Vagues et écume** (`assets/world/waves.webp`, `foam.webp`) : calculées par `python3 tools/models/sea_textures.py`, avec `numpy` et `pillow`. Rien n'est téléchargé. Les vagues sont 32 images empilées d'une houle qui boucle en 8 secondes ; les constantes du début du script sont aussi dans `sea.gdshader`.
- **Carte au trésor du brouillard** (`assets/world/chart.webp`, `chart_marks.webp`) : dessinée par `python3 tools/models/chart_textures.py`, avec `numpy`, `scipy` et `pillow`, à partir de l'icône et de la police du jeu. Rien n'est téléchargé.
- **Coups de pinceau** (`assets/world/strokes.webp`) : calculés par `python3 tools/models/stroke_textures.py`, avec `numpy`, `scipy` et `pillow`. Rien n'est téléchargé. Neuf images empilées : huit directions, puis les touches ondulées de la mer ; les constantes du début du script sont aussi dans `game/paint/paint.gdshaderinc`.
- **Nuages, pluie et éclairs des tempêtes** (`assets/world/storm_clouds.webp`, `storm_rain.webp`, `storm_lightning.webp`) : calculés par `python3 tools/models/storm_textures.py`, avec `numpy`, `scipy` et `pillow`. Rien n'est téléchargé. Deux bancs de nuages (rouge et bleu : opacité ; vert et alpha : lumière), deux rideaux de pluie (rouge et vert) et quatre éclairs, un par canal. Ce sont des données, pas des couleurs : importer sans compression ni correction de bord. La mer démontée reprend les vagues et l'écume ci-dessus.
- **Aras, blaireau et mouette** (`assets/models/parrot_*.glb`, `badger.glb`, `gull.glb`) : `python3 tools/models/free_animals.py dossier_des_modeles` depuis la racine du dépôt, avec le module `bpy` de Blender 5, `numpy`, `scipy` et `pillow`. Ce sont des modèles libres (CC BY 4.0), allégés et repeints : [Scarlet Macaw](https://sketchfab.com/3d-models/0bb61160866b4811bd79b6d11e3d8907) de Mateus Schwaab pour l'ara en vol, [Parrot](https://sketchfab.com/3d-models/92e36afa506e492eabc12b6fd34c45c9) de fakepad pour l'ara posé, [Badger](https://sketchfab.com/3d-models/0e3e6cf6a7ee41e9af1f398da518c5ef) d'AIUM2 et [seagull v1](https://sketchfab.com/3d-models/f3fa166ff6bd4ffe8133f6f6eed74d64) de Julian Johnson-Mortimer. La queue de l'ara en vol, les espèces et les couleurs sont faites pour le jeu.
- **Baleines** (`assets/models/whale_*.glb`) et **baleinière** (`whaleboat.glb`) : `python3 tools/models/free_whales.py dossier_des_modeles` et `python3 tools/models/free_whaleboat.py dossier_des_modeles`, avec les mêmes modules. Ce sont aussi des modèles libres (CC BY 4.0), remodelés et repeints : [Game-ready Humpback Whale](https://sketchfab.com/3d-models/da07e3ff73914ff28d2b8cf9da794036) d'Allie2k, [Blue Whale - Textured](https://sketchfab.com/3d-models/d24d19021c724c3a9134eebcb76b0e0f) de Bohdan Lvov, [Sperm Whale](https://sketchfab.com/3d-models/68ae06c65d65410f87b0c50347c7898d) de Christian Gentry et [Victorian Row Boat](https://sketchfab.com/3d-models/3e9093b6f0ce474da4d8cfea7e01f420) d'Ashley Aslett. Les longues nageoires, la peau du cachalot, les cicatrices, les vieux harpons, la poupe en pointe et le matériel de chasse sont faits pour le jeu.
- **Bruit et relief de l'eau** (`assets/world/noise.png`, `water_normal.png`) : `python3 tools/models/world_textures.py` depuis la racine du dépôt, avec `numpy` et `pillow`.
- **Routes** (`assets/roads/`) : `python3 tools/models/road_paving.py dossier_des_images` depuis la racine du dépôt, avec `numpy` et `pillow`, pour les trois revêtements ; `road_pieces.py dossier_des_images`, avec le module `bpy` de Blender 5, pour la bordure, les galets, les planches, les bornes et les lanternes (`roadside.glb`). Les images viennent de Poly Haven (CC0) : [Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08) (Rob Tuytel), [Rock Tile Floor](https://polyhaven.com/a/rock_tile_floor) (Charlotte Baglioni), [Coast Land Rocks 02](https://polyhaven.com/a/coast_land_rocks_02) (Rob Tuytel et Rico Cilliers) et [Old Planks 02](https://polyhaven.com/a/old_planks_02) (Rob Tuytel). La terre est celle de `assets/world/ground.webp`.
- **Pierre et montagnes** (`assets/v3/models/stone_*.glb`, roche de `assets/world/ground.webp`) : `python3 tools/models/quarry.py modeles_de_chatgpt dossier_des_images` depuis la racine du dépôt, avec `numpy` et `pillow`. Les images sont Marble Cliff 01 et 04, d'Amal Kumar (CC0), sur [Poly Haven](https://polyhaven.com/a/marble_cliff_01). Les autres modèles de `assets/v3/models/` viennent de ChatGPT : voir leur `SOURCES.md`.

| Fichier | Contenu |
|---|---|
| `foliage.js` | Feuilles, palmes, écorces et herbes peintes |
| `farms.js` | Champs de maïs et plantations d'épices, sauvages et exploités, à la taille des colons |
| `nature.js` | Arbres, plantes basses et rochers ; `_far` : la version simple, vue de loin |
| `wilds.js` | Falaises, rochers et plantes de Poly Haven, allégés, de près et de loin |
| `compass.js` | Image de la boussole de l'accueil |
| `ships.js` | Assemble un navire d'après son plan ; l'avant regarde +X. Il y laisse des repères que le jeu lit par leur nom : postes, lanternes, voiles renforcées, caisses, fanion, fumée |
| `ship_plans.js` | Plan de chaque navire : coque d'origine, proportions, mâts, voiles, canons, lanternes |
| `hulls.js` | Coques : lecture, étirement, gaillards abaissés ou relevés |
| `rigs.js` | Mâts, vergues, haubans, voiles et pavillons |
| `whaling.js` | Chaloupes, fourneaux, canon à harpon et barils du baleinier |
| `sources.js` | Téléchargement des modèles de Poly Haven |
| `historic.js` | Navires de Poly Haven : lecture et allègement, qui sert aussi aux autres modèles |
| `scans.js` | Fort, ponton et objets de Poly Haven ; `scan` et `fortPiece` les posent dans un modèle |
| `ports.js` | Un port par civilisation et l'emplacement libre ; le ponton regarde +X |
| `buildings.js` | Entrepôt, chantier naval, tour, distillerie, atelier de toile, poudrière, comptoir commercial et maisons de chaque civilisation. `HALLS` donne le corps de logis de chacune |
| `slipways.js`, `magazines.js` | Outillage du chantier naval et magasin de la poudrière, selon la civilisation |
| `landmarks.js` | Bâtiments uniques : maison des fourrures française, mission espagnole |
| `arsenal.js`, `mint.js`, `wreckers_light.js` | Arsenal royal, hôtel des monnaies et phare des naufrageurs. Ce qui y porte `Shell` ou `Tower` monte pendant le chantier |
| `musketeers_hall.js`, `presidio.js`, `tavern.js` | Là où chaque camp recrute : hôtel des mousquetaires, fort espagnol et taverne des pirates. Ce qui y porte `Shell` ou `Top` monte pendant le chantier |
| `counting_house.js` | Comptoir commercial : tour de guet, guichet, coffre et marchandises |
| `worksites.js` | Chantier de chaque bâtiment, en couches : fondations, charpente, murs, toit |
| `slips.js` | Quille et membrures de chaque petit navire sur sa cale, relevées sur sa vraie coque |
| `upgrades.js`, `late_upgrades.js` | Détails ajoutés aux bâtiments et au port aux niveaux 2 et 3, puis 4 et 5, les mêmes pour toutes les civilisations. Pièces communes : `upgrade_parts.js` |
| `houses.js`, `roofs.js`, `towers.js` | Murs, baies, toits et tours, dans le style de chaque civilisation |
| `props.js` | Objets posés dans les ports : caisses, canons, étals, barques… |
| `yards.js` | Abords des maisons et des quais : clôtures, potagers, linge, bûches, poissons, filets, enseignes |
| `sailors.js` | Marins de chaque camp, avec tous les outils du bord, animés par `sailors.gdshader` |
| `decks.js` | Tracé du pont d'un navire et postes de l'équipage, calculés sur la coque et rangés dans son modèle |
| `people.js` | Colons et habitants des ports ; chaque pièce porte le numéro du membre que `people.gdshader` anime |
| `soldiers.js` | Unités de soldats de chaque camp, tenue par tenue, montrées et animées par `soldiers.gdshader` |
| `specialists.js` | Unités spéciales : canonniers, piquiers et artificiers ; leur canon, dont le jeu fait tourner les roues, et leur baril de poudre |
| `human.js` | Corps de MakeHuman : carrure, pose, articulations et mesures |
| `tailor.js` | Coupe des vêtements : étoffes, basques, manches, ceintures, boutons, chaussures |
| `headgear.js` | Tricornes, feutres, morions, foulards, plumes, cheveux, barbes et yeux |
| `weapons.js` | Fusils, épées, sabres, pistolets et grenades |
| `builder.js` | Assemblage des pièces et coordonnées de texture |
| `occlusion.js` | Ombre des recoins, calculée d'avance dans UV2 |
| `relief.js` | Grain, usure et relief des matières |
| `pictures.js`, `emblems.js` | Portes, fenêtres, volets, bannières et pavillons |

`Builder.mark` et `Builder.route` posent des repères dans un modèle (`smoke_0`, `stand_guard_2`, `walk_docker_1_6`). `game/ports/town_life.gd` y met la fumée et les habitants, et `game/storms/lantern_glow.gd` le halo des lanternes (`lantern_3`).

Les toiles réagissent aux tempêtes : `Builder.raw('cloth', …, { mast })` ou `{ yard }` dit où un drapeau ou une voile est tenu, et `Builder.hang` marque le linge et les volets. Ces repères vont dans UV2, que lisent `cloth.gdshader` et `solid.gdshader`.

Une nouvelle matière décale les autres dans `atlas.jpg` : refais alors tous les modèles avec `npm run build`.

Les fichiers produits sont versionnés : il n'y a rien à lancer pour jouer.
