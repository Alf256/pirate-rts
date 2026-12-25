class_name Landscape
extends RefCounted
## Paysage en un point de la carte : palmeraie, forêt vierge, prairie, savane, mangrove
## ou falaise. Ne dépend que de la position, donc identique chez tous les joueurs.
## Purement visuel.

enum Kind { BEACH, JUNGLE, MEADOW, SAVANNA, MANGROVE, CLIFF, PALMS }

## Unités de carte par pixel des images lues par le sol.
const PIXEL: float = 4.0

## Humidité au-dessus de laquelle pousse la forêt vierge, en dessous de laquelle les
## palmiers laissent place à la prairie, puis à la savane.
const JUNGLE_MOISTURE: float = 0.5
const PALMS_MOISTURE: float = 0.27
const SAVANNA_MOISTURE: float = 0.16
const BEACH_HEIGHT: float = 1.4
## La palmeraie couvre les terres basses jusqu'à cette hauteur, plus ou moins selon la
## lisière. La forêt vierge commence au-dessus.
const PALMS_HEIGHT: float = 16.0
const PALMS_WAVE: float = 26.0
const MANGROVE_HEIGHT: float = 1.4
## La mangrove apparaît, puis s'installe, entre ces deux humidités.
const MANGROVE_MOISTURE: Vector2 = Vector2(0.31, 0.5)
const CLIFF_SLOPE: float = 1.3
## Plus haut, les sommets sont de roche nue.
const SUMMIT_HEIGHT: float = 70.0
## Les montagnes arrêtent les nuages : leurs pentes sont plus vertes que la plaine.
const RAIN_LOW: float = 8.0
const RAIN_HIGH: float = 34.0
const RAIN: float = 0.24

static var _moisture_noise: FastNoiseLite = _create_noise(59, 0.0034, 3)
static var _swamp_noise: FastNoiseLite = _create_noise(19, 0.0065, 2)
static var _cliff_noise: FastNoiseLite = _create_noise(53, 0.0075, 2)
static var _edge_noise: FastNoiseLite = _create_noise(7, 0.022, 2)


## De 0, savane sèche, à 1, cœur de la forêt vierge.
static func moisture(point: Vector2) -> float:
	return clampf(0.58 + _moisture_noise.get_noise_2dv(point) * 1.15, 0.0, 1.0)


## 1 là où la mangrove remplace la plage.
static func swamp(point: Vector2) -> float:
	return smoothstep(0.14, 0.26, _swamp_noise.get_noise_2dv(point)) * smoothstep(
		MANGROVE_MOISTURE.x, MANGROVE_MOISTURE.y, moisture(point)
	)


## 1 là où la côte tombe à pic dans la mer.
static func cliff(point: Vector2) -> float:
	return smoothstep(0.1, 0.24, _cliff_noise.get_noise_2dv(point)) * (1.0 - swamp(point))


## Irrégularité des lisières, de 0 à 0,45.
static func ripple(point: Vector2) -> float:
	return clampf(0.18 + _edge_noise.get_noise_2dv(point) * 0.75, 0.0, 0.45)


## `slope` : 0 à plat, 1 pour une pente à 45 degrés.
static func kind_at(point: Vector2, height: float, slope: float) -> Kind:
	if height < MANGROVE_HEIGHT and swamp(point) > 0.5:
		return Kind.MANGROVE
	if slope > CLIFF_SLOPE or height > SUMMIT_HEIGHT:
		return Kind.CLIFF
	if height < BEACH_HEIGHT:
		return Kind.BEACH
	var wet: float = moisture(point) + RAIN * smoothstep(RAIN_LOW, RAIN_HIGH, height)
	if wet < SAVANNA_MOISTURE:
		return Kind.SAVANNA
	if wet < PALMS_MOISTURE:
		return Kind.MEADOW
	var is_low: bool = height < PALMS_HEIGHT + (ripple(point) - 0.18) * PALMS_WAVE
	return Kind.PALMS if is_low or wet < JUNGLE_MOISTURE else Kind.JUNGLE


## Bruits d'humidité et de mangrove de cette partie de la carte, pour le sol.
static func moisture_image(area: Rect2) -> Image:
	return _image_of(_moisture_noise, area)


static func swamp_image(area: Rect2) -> Image:
	return _image_of(_swamp_noise, area)


static func _image_of(noise: FastNoiseLite, area: Rect2) -> Image:
	var drawn: FastNoiseLite = noise.duplicate()
	# Un pixel par `PIXEL` unités, sans changer le dessin du bruit.
	drawn.frequency = noise.frequency * PIXEL
	drawn.offset = Vector3(
		area.position.x / PIXEL + 0.5, area.position.y / PIXEL + 0.5, 0.0
	)
	var size := Vector2i(area.size / PIXEL)
	return drawn.get_image(size.x, size.y, false, false, false)


static func _create_noise(noise_seed: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise
