# Sources et intégration — ressources 3D

Ces modèles originaux de **Les Frères de la Côte** représentent des îlots de ressources caribéennes vers 1660. Les scènes assemblées et leur géométrie (végétation, champs, constructions, outils, carrières, mines, camps, terrain et autres accessoires) ont été créées pour ce projet. Aucun modèle extrait d'un autre jeu ou film n'est inclus.

## Scans externes réemployés

| Ressource source | Auteur / crédit | Licence et page du modèle | Modifications et utilisation |
|---|---|---|---|
| Marble Cliff 01 | Amal Kumar | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) — [Poly Haven](https://polyhaven.com/a/marble_cliff_01) | Matière 1K, couleur adoucie. Rochers et éboulis de `stone_wild`, et roche des montagnes du jeu (`assets/world/ground.webp`). |
| Marble Cliff 04 | Amal Kumar | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) — [Poly Haven](https://polyhaven.com/a/marble_cliff_04) | Matière 1K, couleur adoucie. Gradins et blocs taillés de `stone_built`. |
| Wicker Basket 01 | Kuutti Siitonen | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) — [Poly Haven](https://polyhaven.com/a/wicker_basket_01) | Décimation à environ 560 triangles, UV remappées dans un atlas 1K et panier redimensionné ; accessoires de `food_built` et `spices_built`. |
| Wooden Crate 01 | James Ray Cock | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) — [Poly Haven](https://polyhaven.com/a/wooden_crate_01) | Décimation à environ 540 triangles, UV remappées dans un atlas 1K, variation de l'échelle et de la rotation ; caisses des exploitations et du chantier. |

Les licences ont été vérifiées sur les fiches des modèles individuels. Les éléments photographiques ont été récupérés via les liens de téléchargement de Poly Haven ; les empreintes MD5 des fichiers sources ont été vérifiées. Les crédits sont conservés par transparence même si CC0 n'impose pas d'attribution.

## Champs et épices refaits par Claude

À la demande d'Alf (25/12/2026), les modèles `food_*` et `spices_*`, trop grands pour les colons, sont remplacés par ceux de `tools/models/farms.js`.

## Pierre refaite par Claude

À la demande d'Alf (25/12/2026), `stone_built` et `stone_wild` ne gardent de la livraison que le sol, la grue, les outils et l'herbe. Leur roche est refaite par `tools/models/quarry.py`, qui part des fichiers de la [PR 158](https://github.com/Alf256/pirate-rts/pull/158) : une paroi taillée bloc par bloc et des rochers éboulés, à poser contre la montagne.

## Secondes dispositions

`stone_mirrored` et `gold_mirrored` sont `stone_built` et `gold_built` vus dans un miroir par `tools/models/mirror.py`, avec les mêmes images. `assets/models/stone_scaffold.tscn` et `gold_sluice.tscn` y posent les ouvrages de `tools/models/camps.js`, faits pour le projet.

## Matières du projet

Les textures originales du projet proposées dans la [PR 149](https://github.com/Alf256/pirate-rts/pull/149) ont servi de base (terre labourée, roche, gravats, minerai, toile de jute, feuilles). Elles ont été combinées à de nouvelles matières et géométries pour constituer des atlas PBR compacts. Les feuillages de maïs, manioc, poivre et piment sont majoritairement de vraies surfaces en volume ; les quelques cartes complémentaires de feuillage utilisent un alpha MASK, sans transparence progressive.

## Contrat d'intégration

- Un GLB autonome par ressource : base color, normal et propriétés de matière embarquées ; aucune dépendance externe.
- Y vers le haut, +Z devant la ressource, -Z derrière ; emprise centrée 16 × 14 unités. Surface au niveau du sol, jupe jusqu'à Y = -2,05 unités.
- Hauteur visible : environ 5–7 unités, jusqu'à 10 pour les parois de pierre et d'or.
- Maximum 15 000 triangles par fichier, au plus 3 matières et textures de 1 024 × 1 024 pixels.
- Aucun éclairage, caméra, animation, personnage ni script dans les modèles. Les prévisualisations JPEG sont des rendus de ces GLB dans Blender avec une caméra et un éclairage de présentation séparés ; ce ne sont pas des captures du jeu.
- Les modèles sont destinés à être branchés par Claude : aucune scène ni fichier existant du jeu n'a été changé.
