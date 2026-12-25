# Refonte des effets marins et météo — lot 4

Après synchronisation de la branche graphique avec le travail récent de main
(vagues et écume animées, gerbes marines, faune), sans fusion vers main.

## Tempêtes — lot 5 : front orageux irrégulier (25 décembre 2026)

À la demande d'Alf : abandon du disque arcade, de son anneau lumineux et de la spirale artificielle. Le rayon de ralentissement, la simulation, la position, la vitesse, le rattrapage réseau et les fondus restent inchangés. Le bord visible des nuages ne correspond donc plus exactement à la limite du ralentissement : il faudra valider la lisibilité en partie.

- `storm_clouds.webp` (768 × 768 RGBA sans perte) : deux projections originales de volumes nuageux. R/B = opacité optique des deux bancs, G/A = luminance avec extinction directionnelle. Plusieurs groupes asymétriques, dizaines de lobes, érosion 3D multiscalaire ; contours adoucis. Ce sont des volumes précalculés hors ligne, pas du raymarching temps réel.
- `storm_rain.webp` (512 × 512 RGB sans perte) : deux densités de traits effilés périodiques, indépendamment advectées et modulées par les masses nuageuses.
- `storm_lightning.webp` (512 × 512 RGBA sans perte) : quatre tracés ramifiés indépendants, halo et illumination localisés, choix et phase pseudo-aléatoires par tempête.
- `storm_weather.webp` reste inchangée : son canal de turbulence anime les volutes ; la liaison au brouillard de guerre est préservée.
- `storm_node.tscn` lie les trois nouvelles ressources au shader. Orientation stable propre à chaque tempête ; bancs déplacés et déformés, pluie défilante et éclairs brefs espacés. Le plane 2 × 2 transparent, la hauteur, l'ordre de rendu sous les coques et la logique de déplacement existante sont conservés. La nouvelle frontière est esthétique et non un indicateur exact de la simulation. Les textures sont des données linéaires : mipmaps actives, pas de correction de bord alpha (canaux indépendants).
- [Aperçu numérique hors jeu (pluie et phase d'éclair forcée)](previews/storm_clouds_preview.jpg) : calcul à partir des textures, approximation CPU du shader sur une mer illustrative, pas une capture de Godot.
- Génération déterministe : `python3 tools/generate_storm_clouds.py` (NumPy, SciPy, Pillow). Aucune image externe. Le générateur des effets du lot 4 reste intact.
- Test GdUnit complété pour les dimensions, l'affectation des trois textures et la transparence des coins optiques. Vérifier également l'animation et la lisibilité des navires à différents zooms. Comparer les coûts GPU au fonctionnement précédent.

## Tempêtes — lot 6 : nuages plus naturels (25 décembre 2026)

- Recalcul de `storm_clouds.webp` (768 × 768, format de canaux conservé). Deux bancs composés de cellules convectives asymétriques, avec des dizaines de volutes de tailles variées et des couches de densité érodées par du bruit cohérent tridimensionnel. Projection de 64 couches de densité avec extinction directionnelle, ombrage doux et approximation de diffusion multiple. Transitions progressives et légères traînes de vapeur.
- Correction du principal défaut du shader du lot 5 : la turbulence fine déformait fortement les contours. Échantillonnage à un niveau de mipmap plus grossier, déplacement différentiel plus doux, palette gris-ardoise avec contraste des sommets et des creux. La pluie reste visible, mais plus intégrée sous les masses nuageuses, sans hachures blanches dominantes. Les textures de pluie et d'éclairs restent identiques.
- [Comparatif avant/après et phase d'éclair](previews/storm_clouds_natural_comparison.jpg) : simulation numérique hors jeu, éclair forcé sur la troisième vue ; ce n'est pas une capture du moteur.
- Aucun changement des règles météo, du mouvement de la zone, du rayon de simulation, de la fréquence des éclairs, des ressources marines ou du brouillard de guerre. Pas de disque ni d'anneau graphique.
- Validation locale : générateur exécuté sans erreur ; import Godot 4.8 headless de la scène météo isolée (stubs locaux pour la simulation) et contrôles des quatre textures, dimensions, mipmaps, liaisons, coins transparents et géométrie d'origine réussis. Les deux fichiers pluie/éclairs sont vérifiés inchangés par SHA-256. Test visuel GPU dans le jeu complet et CI à confirmer avant validation définitive.

## Mer et effets
- Le shader de sillage utilise la même texture d'écume que la mer et les gerbes marines, pour une dentelle et des bulles cohérentes. La vitesse, la courbure et la portée du sillage restent identiques.
- Le brouillard de guerre utilise une modulation chromatique très discrète ancrée à la carte, sans modifier son opacité, les sources de vision ni ce que l'hôte transmet.
- `assets/effects/puff.png` : nouvelle fumée RGBA 512 × 512 (au lieu de 128), constituée de dizaines de volutes translucides et de détails fins ; elle remplace le sprite partagé par les cheminées, les tirs et les naufrages. Les émetteurs et leur dynamique ne changent pas.
- `tools/generate_weather.py` produit ces deux textures de manière déterministe, sans lire d'image externe. L'ancien générateur `tools/models/world_textures.py` appelle le nouveau générateur de fumée.

## Contrôles
- Lot 5 : import Godot 4.8 headless de la scène météo isolée (classes de simulation remplacées uniquement par des stubs locaux) : textures, mipmaps, uniformes, liaisons, coins transparents et plane de taille originale vérifiés. Pas de rendu GPU ni de CI complète confirmés.
- Import des textures et compilation des trois shaders en mode Godot 4.8 headless.
- GdUnit vérifie les dimensions et les liaisons des scènes de tempête, de brouillard, de sillage et de particules.
- Un contrôle visuel GPU en situation réelle reste nécessaire, notamment pour l'animation et la lisibilité de l'interface stratégique. Ne rien fusionner dans main avant le feu vert d'Alf.

