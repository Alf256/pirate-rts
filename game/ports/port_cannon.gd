class_name PortCannon
extends Node3D
## Canon posé sur un repère `gun` d'un modèle, et son canonnier. Ils pivotent vers leur cible
## avant de tirer.

const SCENE: PackedScene = preload("res://assets/models/port_cannon.glb")
## Filet de fumée : il sort pendant 1,8 seconde, le dernier nuage se dissipe 1,8 seconde après.
const WISP: PackedScene = preload("res://game/combat/gun_wisp.tscn")
const NODE_NAME: String = "PortCannon"

var _muzzle: Node3D
var _wisp: CPUParticles3D
## Null sur une image de menu.
var _gunner: Gunner


## Pose un canon sur chaque repère de ce modèle qui n'en a pas encore. `faction` : le camp des
## canonniers, -1 sans eux. `size` : l'échelle du modèle dans le jeu.
static func mount(model: Node3D, faction: int = -1, size: float = ModelScale.BUILDING) -> void:
	for mark: Node in model.find_children("gun_*", "Node3D", true, false):
		if mark.has_node(NODE_NAME):
			continue
		var cannon := PortCannon.new()
		cannon.name = NODE_NAME
		var body: Node3D = FactionModels.create(SCENE)
		cannon.add_child(body)
		cannon._muzzle = body.find_children("muzzle_*", "Node3D", true, false)[0]
		if faction >= 0:
			cannon._gunner = Gunner.create(faction, roundi(absf(mark.position.x * 7.0 + mark.position.z)), size)
			cannon.add_child(cannon._gunner)
		mark.add_child(cannon)


## Se tourne vers ce point de la carte et renvoie sa bouche, dans la scène.
func aim(target: Vector2) -> Vector3:
	global_rotation.y = MapSpace.to_yaw(
		(target - MapSpace.to_map(global_position)).angle()
	)
	return _muzzle.global_position


## Le canonnier met le feu, puis la bouche laisse échapper un peu de fumée quelques secondes.
func fire() -> void:
	if _gunner != null:
		_gunner.fire()
	if _wisp == null:
		_wisp = WISP.instantiate()
		_muzzle.add_child(_wisp)
	_wisp.restart()
	_wisp.emitting = true
