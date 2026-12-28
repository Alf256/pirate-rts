class_name FieldCannon
extends Node3D
## Canon de campagne, au milieu de ses canonniers : il roule avec eux, recule et se cabre
## quand il tire. Il se mesure dans les unités de leur modèle, où ses roues ont un rayon de 1.

## Bouche du canon, vers +X.
const MUZZLE := Vector3(1.9, 1.7, 0.0)

# Recul, en secondes et en longueur. Les servants le ramènent en place une fois chargé (`CannonDrill`).
const KICK: float = 0.09
const REST: float = 0.5
## Au plus vite, quand un départ interrompt la manœuvre, en longueur par seconde.
const HASTE: float = 2.0
const RECOIL: float = 0.95
const REARING: float = 0.09

## Sa hauteur, dont il s'enfonce quand plus personne ne le sert.
const HEIGHT: float = 2.2

var _rolled: float = 0.0
var _shot: float = INF

@onready var _model: Node3D = FactionModels.create(FactionModels.FIELD_CANNON)
@onready var _wheels: Array[Node3D] = [
	_model.find_child("wheel_left", true, false), _model.find_child("wheel_right", true, false)
]


func _ready() -> void:
	add_child(_model)


func fire() -> void:
	_shot = 0.0


## Ils repartent : il n'attend plus d'être chargé.
func give_up() -> void:
	_shot = INF


## `distance` : ce que l'unité vient de parcourir. `buried` : 1 quand il a disparu sous terre.
func advance(delta: float, distance: float, buried: float) -> void:
	_shot += delta
	_rolled += distance
	var push: float = smoothstep(0.0, KICK, _shot) * CannonDrill.held_back(_shot)
	var back: float = -RECOIL * push
	_model.position.x = back if _shot < INF else move_toward(_model.position.x, 0.0, HASTE * delta)
	_model.rotation.z = REARING * push * (1.0 - smoothstep(KICK, REST, _shot))
	position.y = -HEIGHT * buried
	for wheel: Node3D in _wheels:
		wheel.rotation.z = -(_rolled + _model.position.x)


func muzzle() -> Vector3:
	return to_global(MUZZLE)
