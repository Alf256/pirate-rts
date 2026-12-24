# Refonte des matières des modèles — lot 2

Branche de travail : `bernard/refonte-textures-pbr`. Aucun changement de jouabilité, géométrie, collision, animations ni UV.

Après le lot sols/océan, le rendu des objets utilise un tableau de dix textures de détail originales 512 × 512, avec mipmaps et filtrage anisotrope. Elles sont répétables sans joint et générées par `tools/generate_model_surfaces.py` (NumPy, SciPy, Pillow), sans image externe. Les quatre canaux stockent la normale tangentielle XY, la rugosité et une variation de pigment centrée sur 0,5. Le WebP est sans perte. Les textures d'origine des modèles restent en place afin de préserver leurs détails et coordonnées UV ; aucun nouveau modèle GLB n'est nécessaire.

| Couche | Matière | Détails |
|---|---|---|
| 0 | Bois | Veines, fibres, pores et usure |
| 1 | Calcaire | Pores, fissures courtes, granulation |
| 2 | Crépi | Granulats et légers éclats |
| 3 | Terre cuite | Grains, stries et micro-piqûres |
| 4 | Lin | Trame, fils irréguliers et patine |
| 5 | Métal | Micro-rayures et oxydation |
| 6 | Chanvre | Torsades et filaments |
| 7 | Feuille | Nervures fines et nuances |
| 8 | Cuir / peau | Micro-pores |
| 9 | Fourrure | Fibres courtes |

## Intégration
- L'atlas commun sélectionne les matières par case UV : toitures, volets, murs, quais, pavés, toiles et objets. Les échantillons de couleurs utilisent des coordonnées locales aux modèles.
- Les galions / pinasses utilisent le bois ; les forts, la pierre ; le gréement, le chanvre. La couche est ajoutée au relief existant, sans recalculer la teinte de faction. Les marchandises reçoivent une patine plus modérée.
- Les voiles conservent les motifs et le découpage alpha, et reçoivent la trame du lin avec relief léger.
- Les plantes, troncs, rochers et falaises sélectionnent leur détail selon les rectangles de l'atlas de végétation. Leur transparence et leur balancement ne changent pas.
- Les colons et la faune reçoivent une variation de pigment et de rugosité stable dans le repère du modèle, sans toucher à l'animation. Les mammifères marins évitent la trame de fourrure.
- Les six shaders partagent un unique tableau ; un seul nouvel échantillonnage de texture par fragment. L'interface, les portraits, les icônes et les illustrations ne sont pas des matières 3D et restent inchangés.

## Validation
- Import Godot 4.8, dimensions et compilation des six shaders vérifiés en mode headless.
- Le test GdUnit vérifie les dix couches, les liaisons de 14 matériaux et l'uniforme des six shaders.
- Contrôle visuel en partie et mesure des performances sur une vraie carte restent nécessaires avant une fusion.
