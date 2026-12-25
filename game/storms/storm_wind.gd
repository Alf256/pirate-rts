class_name StormWind
extends RefCounted
## Vent des tempêtes : ce que lisent les navires, et ce que `wind.gdshaderinc` donne aux
## drapeaux, aux palmiers, aux maisons et aux personnages. Les deux calculs vont ensemble.

## Part du rayon où le vent commence à faiblir avant le bord.
const EDGE: float = 0.72
const ZONES: Array[StringName] = [&"storm_zone_a", &"storm_zone_b"]
const LOBES: Array[StringName] = [&"storm_lobes_a", &"storm_lobes_b"]
const WAYS: StringName = &"storm_ways"


## Une tempête telle qu'elle est dessinée en ce moment, dans le repère de la scène.
class Gale:
	extends RefCounted
	var zone: Vector4
	var lobes: Vector4
	var way: Vector2


## Force du vent en un point de la carte, de 0 à 1.
static func strength_at(storms: Array, point: Vector2) -> float:
	var strongest: float = 0.0
	for storm: Storm in storms:
		var share: float = storm.position.distance_to(point) / storm.reach(point - storm.position)
		strongest = maxf(strongest, storm.strength * (1.0 - smoothstep(EDGE, 1.0, share)))
	return strongest


## Au plus deux tempêtes à la fois comptent, les plus fortes.
static func blow(gales: Array[Gale]) -> void:
	gales.sort_custom(func(a: Gale, b: Gale) -> bool: return a.zone.w > b.zone.w)
	var ways := Vector4.ZERO
	for index: int in ZONES.size():
		var gale: Gale = gales[index] if index < gales.size() else Gale.new()
		RenderingServer.global_shader_parameter_set(ZONES[index], gale.zone)
		RenderingServer.global_shader_parameter_set(LOBES[index], gale.lobes)
		ways[index * 2] = gale.way.x
		ways[index * 2 + 1] = gale.way.y
	RenderingServer.global_shader_parameter_set(WAYS, ways)
