# Refonte graphique — branche de travail

## Demande
Alf souhaite un rendu PC plus naturel et moins jeu mobile, en retravaillant les textures réellement utilisées. Aucun changement de règles, de coordonnées, de géométrie des îles ou de ports. Ne pas fusionner dans main sans son accord.

## Inventaire et première étape
- `assets/world/ground.webp` : six couches originales (1024 chacun, ordre conservé) : sable, herbe, sous-bois tropical, savane, roche calcaire et terre battue.
- `assets/world/ground_surface.webp` : six couches de données linéaires HRA (hauteur, rugosité, occlusion), 512 par couche, sans perte, mipmaps ; la normale de terrain est calculée à partir de la hauteur par le shader. Le shader existant conserve cartes d'humidité, pente, marques et ressac.
- `assets/world/water_normal.png` : normale originale périodique 1024 px ; palette et rugosité de la mer revues, distance à la côte et mécanique inchangées.
- Atlas UV du bois, pierre, crépi, tuiles, accessoires, navires et personnages : conservés (ne pas remplacer un atlas par une texture répétable). Les shaders solid, ship, people font varier la rugosité en fonction du matériau existant. Les voiles et drapeaux gardent leurs dessins et transparence, ajout de tissage discret et atténué à distance. Le feuillage conserve ses découpes et son mouvement, saturation et brillance légèrement ajustées.
- Les cartes de bruit, icônes HUD, portraits, atlas de gréement et d'animaux, modèles GLB et leurs UV ne sont pas remplacés dans ce premier lot. Une véritable refonte de ces atlas exige de travailler sur les cellules/UV exactes et de vérifier leur rendu en jeu, pas de coller des images de concept.

## Génération
`python3 tools/models/ground_textures.py` (numpy, scipy, Pillow) régénère les six couleurs et HRA ; `python3 tools/models/world_textures.py` produit le bruit, la nouvelle normale de mer et la fumée. Aucun téléchargement requis pour générer les nouveaux sols et normales.

## Vérification
- Import partiel de la branche dans une copie minimale Godot 4.8 headless : OK (dimensions et 6 couches de chaque array, ShaderMaterial chargé, normale 1024 et sept ressources shader chargées).
- Test GdUnit ajouté pour vérifier ce contrat au sein du projet. CI du dépôt et rendu GPU à contrôler ; le chargement headless n'établit pas à lui seul que le rendu est satisfaisant ni que tous les shaders compilent sur GPU.
- Pas de fusion ni publication de version principale.

## Essai avant décision
Cloner cette branche séparément, ouvrir project.godot dans Godot 4.8, lancer F5 et jouer une partie d'essai. Observer terrain près/loin, côte et écume, lisibilité des navires/ports et performance à hauteur de caméra. Sur GitHub Actions, lancer manuellement le workflow Windows sur cette branche pour récupérer l'artefact de test (ne remplace pas la version principale).
