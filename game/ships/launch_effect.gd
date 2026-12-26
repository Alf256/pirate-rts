class_name LaunchEffect
extends Node3D
## Cale que quitte un navire neuf : elle reste le temps de la mise à l'eau, et l'écume
## jaillit quand la coque touche la mer.

const SPLASHES: Array[Vector2] = [Vector2(3.5, 0.0), Vector2(1.5, 1.6), Vector2(1.5, -1.6)]
const SPLASH_SCALE: float = 1.8

var _has_splashed: bool = false


static func create(launching: Launching, type: int, faction: int, ship_class: int) -> LaunchEffect:
	var effect := LaunchEffect.new()
	var look: ShipModels.Look = ShipModels.look_of(type, faction, ship_class)
	if ShipModels.SLIPS.has(look):
		var frame: Node3D = FactionModels.create(ShipModels.SLIPS[look])
		ConstructionStage.show_layers(frame, ConstructionStage.COUNT)
		frame.scale = Vector3.ONE * ModelScale.SHIP * ModelScale.SHIP_CLASSES[ship_class]
		effect.add_child(frame)
	effect.position = MapSpace.to_scene(launching.from) + Vector3.UP * launching.height
	effect.rotation.y = MapSpace.to_yaw(launching.heading)
	return effect


## Une seule fois, à l'avant du navire et le long de ses bords.
func splash(place: Vector2, heading: float) -> void:
	if _has_splashed:
		return
	_has_splashed = true
	for offset: Vector2 in SPLASHES:
		var foam: ImpactEffect = ImpactEffect.create(place + offset.rotated(heading), false)
		foam.scale = Vector3.ONE * SPLASH_SCALE
		get_parent().add_child(foam)
