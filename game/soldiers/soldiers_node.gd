class_name SoldiersNode
extends Node3D
## Groupe de soldats à terre : marche, attente, tir et chute. Un maillage par soldat,
## dont `soldiers.gdshader` bouge les membres.

## Armes que portent les modèles, dans l'ordre du shader. Tous ont un fusil ; les
## conquistadors et les boucaniers ont aussi une lame, les mousquetaires des grenades.
enum Weapon { GUN, BLADE, GRENADE }


class Figure:
	extends RefCounted
	var mesh: MeshInstance3D
	## Sa place dans le groupe.
	var home: Vector3
	## Secondes depuis l'ordre de tirer. Négatif : il attend son tour.
	var shot: float = INF
	## Secondes depuis sa chute, ou -1 s'il est debout.
	var fallen: float = -1.0


## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const TURN_SPEED: float = 6.0
const STEPS_PER_SECOND: float = 3.0
## Vitesse à laquelle ils changent d'allure.
const EASE: float = 5.0
## Écart en dessous duquel ils sont considérés à l'arrêt.
const STILL: float = 0.02
## Une troupe marche au pas et tire ensemble ; des boucaniers, non.
const BAND_PHASE_GAP: float = 1.7
const BAND_SHOT_GAP: float = 0.11
const RHYTHM_GAP: float = 2.4

# Déroulé d'un tir, en secondes.
const AIMED: float = 0.35
const SHOT: float = 0.5
const LOWERING: float = 1.0
const LOWERED: float = 1.45
## Le canon remonte d'un coup puis retombe ; une lame ou un bras s'abat.
const RECOIL: float = 0.4
const SWING: float = 0.13

# Après une chute, en secondes. Le corps reste à terre, puis s'enfonce.
const FALLING: float = 0.7
const SINKING: float = 5.0
const SUNK: float = 6.5
const GRAVE_DEPTH: float = 0.35

const MUZZLE_SMOKE: PackedScene = preload("res://game/soldiers/musket_smoke.tscn")
const MUZZLE_FLASH: PackedScene = preload("res://game/soldiers/musket_flash.tscn")
## Bouche des fusils du premier rang.
const MUZZLE := Vector3(1.32, 0.78, 0.0)
## Devant le groupe, et sur le dos de chaque homme.
const CANNON_PLACE := Vector3(3.3, 0.0, 0.0)
const CANNON_SCALE: float = 2.3
const BACK := Vector3(-0.75, 1.1, 0.0)

var _target: Vector3
var _facing: float = 0.0
var _time: float = 0.0
var _walk: float = 0.0
var _weapon: Weapon = Weapon.GUN
var _is_band: bool = false
var _figures: Array[Figure] = []

@onready var _group: Node3D = $Figures
## Les corps restent là où ils sont tombés quand le groupe repart.
@onready var _ground: Node3D = $Fallen


func _ready() -> void:
	_group.scale = Vector3.ONE * ModelScale.SOLDIER
	NightLamp.carry(_group)


func set_faction(faction: int) -> void:
	_is_band = faction == Faction.PIRATE
	var model: Node3D = FactionModels.create(FactionModels.SOLDIERS[faction])
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var figure := Figure.new()
		figure.mesh = mesh
		figure.home = mesh.position
		mesh.owner = null
		mesh.reparent(_group, false)
		mesh.set_instance_shader_parameter(&"rhythm", _figures.size() * RHYTHM_GAP)
		_figures.append(figure)
	model.free()


## Ce que porte en plus une unité spéciale.
func carry(weapon: int) -> void:
	match weapon:
		SoldiersWeapon.CANNON:
			var cannon: Node3D = SoldiersGear.cannon()
			cannon.position = CANNON_PLACE
			cannon.scale = Vector3.ONE * CANNON_SCALE
			_group.add_child(cannon)
		SoldiersWeapon.PIKE:
			for figure: Figure in _figures:
				figure.mesh.add_child(SoldiersGear.pike())
		SoldiersWeapon.POWDER_BARREL:
			for figure: Figure in _figures:
				var barrel: Node3D = SoldiersGear.barrel()
				barrel.position = BACK
				barrel.scale = Vector3.ONE * 1.3
				figure.mesh.add_child(barrel)


func show_place(place: Vector3) -> void:
	_target = place


## Les premiers restent debout ; ceux qui manquent tombent, ou reviennent dans le rang.
## `at_once` : le groupe vient d'apparaître, personne ne tombe sous nos yeux.
func show_count(count: int, at_once: bool = false) -> void:
	for index: int in _figures.size():
		var figure: Figure = _figures[index]
		var is_standing: bool = index < count
		if is_standing and figure.fallen >= 0.0:
			figure.fallen = -1.0
			figure.mesh.reparent(_group, false)
			figure.mesh.transform = Transform3D(Basis.IDENTITY, figure.home)
			figure.mesh.show()
		elif not is_standing and figure.fallen < 0.0:
			figure.fallen = SUNK if at_once else 0.0
			figure.shot = INF
			figure.mesh.reparent(_ground)


func show_weapon(weapon: Weapon) -> void:
	_weapon = weapon
	for figure: Figure in _figures:
		figure.mesh.set_instance_shader_parameter(&"stance", weapon)


## Tous attaquent une fois dans cette direction de la carte, avec leur arme du moment.
func fire(direction: Vector2) -> void:
	_facing = MapSpace.to_yaw(direction.angle())
	for index: int in _figures.size():
		if _figures[index].fallen < 0.0:
			_figures[index].shot = -BAND_SHOT_GAP * index if _is_band else 0.0
	if _weapon == Weapon.GUN:
		get_tree().create_timer(SHOT).timeout.connect(_smoke)


func standing_count() -> int:
	return _figures.filter(func(figure: Figure) -> bool: return figure.fallen < 0.0).size()


func _process(delta: float) -> void:
	var gap: Vector3 = _target - position
	position += gap * minf(CATCH_UP * delta, 1.0)
	var direction := Vector2(gap.x, gap.z)
	var is_walking: bool = direction.length() > STILL
	if is_walking:
		_facing = MapSpace.to_yaw(direction.angle())
	_group.rotation.y = lerp_angle(_group.rotation.y, _facing, minf(TURN_SPEED * delta, 1.0))
	_walk = move_toward(_walk, float(is_walking), EASE * delta)
	_time += delta
	for index: int in _figures.size():
		if _figures[index].fallen < SUNK:
			_animate(index, delta)
		else:
			_figures[index].mesh.hide()


func _animate(index: int, delta: float) -> void:
	var figure: Figure = _figures[index]
	var mesh: MeshInstance3D = figure.mesh
	var step: float = _time * STEPS_PER_SECOND * PI
	mesh.set_instance_shader_parameter(
		&"phase", step + index * BAND_PHASE_GAP if _is_band else step
	)
	figure.shot += delta
	mesh.set_instance_shader_parameter(&"aim", _aim(figure.shot))
	mesh.set_instance_shader_parameter(&"strike", _strike(figure.shot))
	if figure.fallen < 0.0:
		mesh.set_instance_shader_parameter(&"walk", _walk)
		mesh.set_instance_shader_parameter(&"fall", 0.0)
		return
	figure.fallen += delta
	mesh.set_instance_shader_parameter(&"walk", 0.0)
	# Un sur trois tombe en avant.
	var side: float = -1.0 if index % 3 == 1 else 1.0
	mesh.set_instance_shader_parameter(&"fall", side * minf(figure.fallen / FALLING, 1.0))
	if figure.fallen > SINKING:
		mesh.position.y -= GRAVE_DEPTH * delta / (SUNK - SINKING)


func _aim(time: float) -> float:
	return smoothstep(0.0, AIMED, time) * (1.0 - smoothstep(LOWERING, LOWERED, time))


func _strike(time: float) -> float:
	if time < SHOT or time > LOWERED:
		return 0.0
	if _weapon == Weapon.GUN:
		return 1.0 - smoothstep(SHOT, SHOT + RECOIL, time)
	return smoothstep(SHOT, SHOT + SWING, time)


func _smoke() -> void:
	for scene: PackedScene in [MUZZLE_FLASH, MUZZLE_SMOKE]:
		var burst: CPUParticles3D = scene.instantiate()
		add_child(burst)
		burst.rotation.y = _group.rotation.y
		burst.position = MUZZLE.rotated(Vector3.UP, _group.rotation.y)
		burst.finished.connect(burst.queue_free)
		burst.emitting = true
