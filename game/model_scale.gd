class_name ModelScale
extends RefCounted
## Échelle commune des modèles. Les navires sont les vedettes : ils se reconnaissent
## sans zoomer, et un port reste plus long que celui qui s'y range. Tableau des tailles : docs/SPEC.md.

const SHIP: float = 2.0 / 3.0
## Taille de chaque classe par rapport à ce navire : un petit fait deux tiers d'une frégate.
const SHIP_CLASSES: Dictionary[int, float] = {
	ShipClass.NONE: 1.0,
	ShipClass.SMALL: 0.64,
	ShipClass.FRIGATE: 0.95,
	ShipClass.GALLEON: 1.08,
	ShipClass.SHIP_OF_THE_LINE: 1.25,
	ShipClass.WHALER: 0.88,
	ShipClass.FISHING_BOAT: 0.32,
}
## Fumée des canons : trop grande, elle cacherait le navire.
const GUN_SMOKE: float = 0.42
const PORT: float = 0.7
## Maisons et autres bâtiments de la ville, camp d'un emplacement libre.
const BUILDING: float = 0.7
## Plus grand que nature : ses ailes dominent la ferme et se voient de loin.
const MILL: float = BUILDING * 1.6
const DEPOSIT: float = 0.9
## Ouvriers, fermiers et habitants.
const TOWNSFOLK: float = 0.27
## La mule et sa charrette, en mètres, à la taille du conducteur.
const CART: float = 0.47
## Un peu plus grands que les ouvriers : on doit lire une unité d'un coup d'œil.
const SOLDIER: float = 0.34
const DEER: float = 0.3
const SHEEP: float = 0.2
const BADGER: float = 0.24
## Un peu plus grands que nature, pour se voir au zoom de jeu.
const AGOUTI: float = 0.88
const GUINEA_FOWL: float = 0.8
## Plus grand : ses attitudes se lisent de loin.
const CARTOON_BADGER: float = 0.45
const GULL: float = 0.45
## Plus grands que nature, pour se voir dans les cimes.
const PARROT: float = 0.38
## Plus grands que nature, pour se voir au zoom de jeu.
const WHALE: float = 0.62
const WHALEBOAT: float = 0.33
const DOLPHIN: float = 0.6
const FISH: float = 0.7
