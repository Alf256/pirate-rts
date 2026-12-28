class_name ShipSlip
extends Node3D
## Navire sur sa cale de construction, à côté du port.

## Stades où la coque, puis les mâts et les voiles, arrivent sur les membrures.
const HULL_STAGE: int = 3
const MAST_STAGE: int = 4

var is_settled: bool = false

var _frame: Node3D
var _ship: Node3D
## Une pirogue arrive entière, voile comprise, sur le tronc qu'on creusait.
var _is_canoe: bool = false


func build(faction: int) -> void:
	var look: ShipModels.Look = ShipModels.look_of(
		ShipType.of_faction(faction), faction, ShipClass.SMALL
	)
	_frame = FactionModels.create(ShipModels.SLIPS[look])
	_is_canoe = look in ShipModels.CANOES
	_ship = ShipModels.create(look, faction)
	add_child(_frame)
	add_child(_ship)
	scale = Vector3.ONE * ModelScale.SHIP * ModelScale.SHIP_CLASSES[ShipClass.SMALL]


## Pose la cale à sa place, l'avant vers la mer.
func settle(slipway: Slipway) -> void:
	is_settled = true
	global_position = MapSpace.to_scene(slipway.place) + Vector3.UP * slipway.height
	global_rotation.y = MapSpace.to_yaw(slipway.heading)


## `progress` : part du navire déjà construite, de 0 à 1.
func show_progress(progress: float) -> void:
	var stage: int = ConstructionStage.of(progress)
	ConstructionStage.show_layers(_frame, stage)
	_ship.visible = stage >= HULL_STAGE
	if _is_canoe:
		# Ses pagayeurs n'embarquent qu'à la mer.
		for rower: Node3D in _ship.find_children("rower_*", "Node3D", true, false):
			rower.hide()
		return
	for part: MeshInstance3D in _ship.find_children("*", "MeshInstance3D", true, false):
		part.visible = stage >= MAST_STAGE or ShipModels.HULLS.has(part.name)
