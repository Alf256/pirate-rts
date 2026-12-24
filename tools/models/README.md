# Modèles et textures du jeu

Tout est fabriqué par ces scripts, d'après les planches de `docs/style/`. Aucun élément extérieur, donc aucune licence à suivre.

- **Modèles** (`assets/models/*.glb`) : `npm install`, `npx playwright install chromium`, puis `npm run build`. Pour un seul modèle : `node build.js palm`.
- **Textures de la mer et du sol** (`assets/world/`) : `python3 tools/models/world_textures.py` depuis la racine du dépôt, avec `numpy` et `pillow`.

Les fichiers produits sont versionnés : il n'y a rien à lancer pour jouer.
