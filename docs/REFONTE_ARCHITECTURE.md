# Refonte architecturale — lot 3

Branche dédiée `bernard/refonte-textures-pbr`, sans fusion avec main.

Le lot 2 ajoutait du micro-relief à l'atlas d'origine. Le lot 3 remplace les **matières de base** de quinze cases architecturales par des matériaux originaux, plus naturels : maçonnerie à joints irréguliers, bois aux veines et nœuds, tuiles patinées, ardoises, bardeaux, crépis salis et écaillés, chaume et caisses. Les modèles et leur géométrie restent identiques.

## Ressources
- `assets/models/architecture_albedo.webp` : 15 couches RGB de 512 × 512 pixels, texture couleur.
- `assets/models/architecture_surface.webp` : 15 couches RGBA de 512 × 512 ; RG = XY de normale tangentielle, B = rugosité, A = occlusion ambiante. Sans perte.
- `tools/generate_architecture.py` : générateur déterministe original (NumPy, SciPy, Pillow). Aucun fichier image n'est lu par le générateur. Les motifs et les dérivées de hauteur sont périodiques.
- `solid.gdshader` et `atlas.tres` utilisent les deux arrays, avec mipmaps et filtrage anisotrope. Les UV sont converties localement : cellules 0 à 15 hors palette (12), sans changer la géométrie. Pour les images de portes, fenêtres, volets, bannières de faction et les échantillons de couleurs, le matériau utilise l'atlas original. Les forces de micro-détail du lot 2 sont réduites sur les nouvelles couches pour éviter la suraccentuation.

## Validation
- Godot 4.8 headless : import des 15 albedos et 15 surfaces, compilation du shader, liaison des deux arrays au matériau et des ressources existantes vérifiés.
- Test GdUnit vérifie les nouvelles dimensions et les liaisons.
- Le shader effectue toujours deux lectures pour la matière de base et une pour le détail ; les arrays supplémentaires occupent de la mémoire. L'effet visuel et les performances de la vraie partie doivent être validés sur un GPU.
- Ni la carte ni les règles de jeu ne changent ; les textures de base des navires, de la végétation et des marchandises photographiques restent celles d'origine avec les améliorations du lot 2. Les emblèmes et l'interface restent inchangés.

Après le premier aperçu : ajustement du profil des tuiles canal (dos arrondi
alternant avec des creux), de leur occlusion et des recouvrements, afin de garder
le volume des toitures d'origine tout en utilisant la nouvelle patine.
