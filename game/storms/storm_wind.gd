class_name StormWind
extends RefCounted
## Vent de la mer et des tempêtes : ce que lisent les navires, et ce que `wind.gdshaderinc` donne aux
## drapeaux, aux palmiers, aux maisons et aux personnages. Les deux calculs vont ensemble.

## Part du rayon où le vent commence à faiblir avant le bord.
const EDGE: float = 0.72
const ZONES: Array[StringName] = [&"storm_zone_a", &"storm_zone_b"]
const LOBES: Array[StringName] = [&"storm_lobes_a", &"storm_lobes_b"]
const WAYS: StringName = &"storm_ways"
const SEA: StringName = &"sea_way"

## Sens du vent de la mer, ou zéro hors d'une partie.
static var _sea_way: Vector2
## Les tempêtes dessinées en ce moment.
static var _drawn: Array[Storm] = []


## Une tempête telle qu'elle est dessinée en ce moment, dans le repère de la scène.
class Gale:
	extends RefCounted
	var zone: Vector4
	var lobes: Vector4
	var way: Vector2

	func as_storm() -> Storm:
		var storm := Storm.new()
		storm.position = Vector2(zone.x, zone.y)
		storm.radius = zone.z
		storm.strength = zone.w
		storm.lobes = lobes
		storm.velocity = way
		return storm


## Force du vent en un point de la carte, de 0 à 1.
static func strength_at(storms: Array, point: Vector2) -> float:
	var strongest: float = 0.0
	for storm: Storm in storms:
		var share: float = storm.position.distance_to(point) / storm.reach(point - storm.position)
		strongest = maxf(strongest, storm.strength * (1.0 - smoothstep(EDGE, 1.0, share)))
	return strongest


static func set_sea_way(way: Vector2) -> void:
	_sea_way = way
	RenderingServer.global_shader_parameter_set(SEA, way)


static func sea_way() -> Vector2:
	return _sea_way


## Sens du vent en un point : celui d'une tempête l'emporte sur celui de la mer.
static func way_at(point: Vector2) -> Vector2:
	for storm: Storm in _drawn:
		var strength: float = strength_at([storm], point)
		if strength > 0.0:
			return _sea_way.lerp(storm.velocity, smoothstep(0.0, 0.5, strength))
	return _sea_way


## Au plus deux tempêtes à la fois comptent, les plus fortes.
static func blow(gales: Array[Gale]) -> void:
	gales.sort_custom(func(a: Gale, b: Gale) -> bool: return a.zone.w > b.zone.w)
	_drawn.clear()
	for gale: Gale in gales:
		_drawn.append(gale.as_storm())
	var ways := Vector4.ZERO
	for index: int in ZONES.size():
		var gale: Gale = gales[index] if index < gales.size() else Gale.new()
		RenderingServer.global_shader_parameter_set(ZONES[index], gale.zone)
		RenderingServer.global_shader_parameter_set(LOBES[index], gale.lobes)
		ways[index * 2] = gale.way.x
		ways[index * 2 + 1] = gale.way.y
	RenderingServer.global_shader_parameter_set(WAYS, ways)
