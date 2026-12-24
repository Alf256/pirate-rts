# Refonte des effets marins et météo — lot 4

Après synchronisation de la branche graphique avec le travail récent de main
(vagues et écume animées, gerbes marines, faune), sans fusion vers main.

## Tempêtes
- `assets/world/storm_weather.webp` : texture RGBA 1024 × 1024 originale et répétable. R = masse nuageuse, G = turbulences, B = traits de pluie effilés, A = filaments d'éclairs.
- `storm.gdshader` combine plusieurs échelles, des bandes en spirale et des différences de densité ; pluie advectée obliquement, éclairs espacés à montée/descente progressive, différentes phases pour chaque tempête. Le contour marque toujours exactement le rayon de ralentissement. Le code de simulation, la position, le rayon, la transparence à l'entrée/sortie et l'ordre de rendu ne sont pas modifiés.
- La texture n'est pas un décor : `storm_node.tscn` la lie directement au matériau de la scène réelle.

## Mer et effets
- Le shader de sillage utilise la même texture d'écume que la mer et les gerbes marines, pour une dentelle et des bulles cohérentes. La vitesse, la courbure et la portée du sillage restent identiques.
- Le brouillard de guerre utilise une modulation chromatique très discrète ancrée à la carte, sans modifier son opacité, les sources de vision ni ce que l'hôte transmet.
- `assets/effects/puff.png` : nouvelle fumée RGBA 512 × 512 (au lieu de 128), constituée de dizaines de volutes translucides et de détails fins ; elle remplace le sprite partagé par les cheminées, les tirs et les naufrages. Les émetteurs et leur dynamique ne changent pas.
- `tools/generate_weather.py` produit ces deux textures de manière déterministe, sans lire d'image externe. L'ancien générateur `tools/models/world_textures.py` appelle le nouveau générateur de fumée.

## Contrôles
- Import des textures et compilation des trois shaders en mode Godot 4.8 headless.
- GdUnit vérifie les dimensions et les liaisons des scènes de tempête, de brouillard, de sillage et de particules.
- Un contrôle visuel GPU en situation réelle reste nécessaire, notamment pour l'animation et la lisibilité de l'interface stratégique. Ne rien fusionner dans main avant le feu vert d'Alf.
