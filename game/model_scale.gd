class_name ModelScale
extends RefCounted
## Échelle commune des modèles. Les navires sont les vedettes : ils se reconnaissent
## sans zoomer, et un port reste plus long que celui qui s'y range. Tableau des tailles : docs/SPEC.md.

const SHIP: float = 2.0 / 3.0
## Fumée des canons : trop grande, elle cacherait le navire.
const GUN_SMOKE: float = 0.42
const PORT: float = 0.7
## Maisons et autres bâtiments de la ville, camp d'un emplacement libre.
const BUILDING: float = 0.45
const DEPOSIT: float = 0.45
const SETTLER: float = 0.18
const DEER: float = 0.2
const SHEEP: float = 0.13
const BADGER: float = 0.09
const GULL: float = 1.0 / 3.0
## Plus grands que nature, pour se voir au zoom de jeu.
const WHALE: float = 0.52
const DOLPHIN: float = 0.5
const FISH: float = 0.6
