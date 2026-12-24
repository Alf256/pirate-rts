# Modèles et textures du jeu

Tout est fabriqué par ces scripts, d'après les planches de `docs/style/`. Aucun élément extérieur, donc aucune licence à suivre.

- **Modèles** (`assets/models/*.glb`) : `npm install`, `npx playwright install chromium`, puis `npm run build`. Pour un seul modèle : `node build.js palm`.
- **Textures des navires et des ports** (`assets/models/{atlas,hulls}.jpg`, `cloth.png`) : dessinées par `textures.js`, refaites à chaque `npm run build`. Tous les modèles partagent ces trois images ; `FactionModels` leur donne les matériaux `.tres` du même nom.
- **Feuillages** (`assets/models/foliage.png`) : peints par `foliage.js` à chaque `npm run build`, partagés par toutes les plantes.
- **Sols** (`assets/world/ground.webp`) : `python3 tools/models/ground_textures.py`, six images empilées : sable, herbe, sous-bois, herbe sèche, roche, terre. L'ordre est celui de `island.gdshader`.
- **Textures de la mer et de la fumée** (`assets/world/`, `assets/effects/`) : `python3 tools/models/world_textures.py` depuis la racine du dépôt, avec `numpy` et `pillow`.

| Fichier | Contenu |
|---|---|
| `foliage.js` | Feuilles, palmes, écorces et herbes peintes |
| `nature.js` | Arbres, plantes basses et rochers ; `_far` : la version simple, vue de loin |
| `deposits.js` | Gisements, et la souche qui marque un terrain libre |
| `ships.js` | Un navire par civilisation ; l'avant regarde +X |
| `ports.js` | Un port par civilisation et l'emplacement libre ; le ponton regarde +X |
| `buildings.js` | Entrepôt, chantier naval et tour de chaque civilisation ; +X regarde la mer |
| `builder.js` | Assemblage des pièces et coordonnées de texture |

Les fichiers produits sont versionnés : il n'y a rien à lancer pour jouer.
