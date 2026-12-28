class_name SoldiersNode
extends Node3D
## Groupe de soldats à terre : marche, attente, tir et chute. Un maillage par soldat,
## dont `soldiers.gdshader` bouge les membres.

## Armes que portent les modèles, dans l'ordre du shader. Une unité ordinaire a un fusil, et
## une lame ou des grenades. `BLADE` vaut pour tout ce qui s'abat d'une main : l'écouvillon
## d'un canonnier et la torche d'un artificier aussi.
enum Weapon { GUN, BLADE, GRENADE, PIKE }


class Figure:
	extends RefCounted
	var mesh: MeshInstance3D
	## Sa place dans le groupe.
	var home: Vector3
	## Secondes depuis l'ordre de tirer. Négatif : il attend son tour.
	var shot: float = INF
	## Secondes depuis sa chute, ou -1 s'il est debout.
	var fallen: float = -1.0
	## Pose montrée, qui rejoint peu à peu celle du moment.
	var walk: float = 0.0
	var aim: float = 0.0
	var strike: float = 0.0
	## Il recharge, et où il en est de ses gestes.
	var loading: float = 0.0
	var stage: float = 0.0
	## Où un canonnier se tient pendant la manœuvre, et ses pas.
	var place: Vector2
	var gait: Gait
	var stance: int = -1


## Raideur avec laquelle le groupe suit l'hôte (`Glide`).
const PULL: float = 10.0
## Écart moyen au milieu du groupe : ils marchent aussi pour tourner.
const SPREAD: float = 0.6
## Au plus vite, en part par seconde : lever l'arme, frapper, et cesser de marcher en tombant.
const AIM_EASE: float = 6.0
const STRIKE_EASE: float = 16.0
const FALL_EASE: float = 5.0
## Une troupe marche au pas et tire ensemble ; des boucaniers, non.
const BAND_PHASE_GAP: float = 1.7
const BAND_SHOT_GAP: float = 0.11
const RHYTHM_GAP: float = 2.4

# Déroulé d'un tir, en secondes.
const AIMED: float = 0.35
const SHOT: float = 0.5
const LOWERING: float = 1.0
const LOWERED: float = 1.45
## Un fusil est rechargé et remis à l'épaule un peu avant le coup suivant.
const LOAD_MARGIN: float = 0.45
const LOAD_EASE: float = 4.0
## Au plus vite, un canonnier qui se déplace autour de son canon, et se tourne.
const DRILL_SPEED: float = 5.0
const DRILL_TURN: float = 9.0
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
## Taille de l'éclair et de la fumée d'un canon, qui sortent d'une seule bouche.
const CANNON_BURST: float = 0.3
const CANNON_BORE := Vector3(0.3, 0.2, 0.3)

var _target: Vector3
var _facing: float = 0.0
var _glide: Glide
var _gait := Gait.of_soldiers()
var _weapon: Weapon = Weapon.GUN
var _is_band: bool = false
var _figures: Array[Figure] = []
## Secondes entre deux tirs. Zéro : ils ne rechargent pas.
var _reload_time: float = 0.0
## Null si l'unité n'en a pas.
var _cannon: FieldCannon

@onready var _group: Node3D = $Figures
## Les corps restent là où ils sont tombés quand le groupe repart.
@onready var _ground: Node3D = $Fallen


func _ready() -> void:
	_group.scale = Vector3.ONE * ModelScale.SOLDIER
	NightLamp.carry(_group)


## `weapon` : son arme dans `SoldiersWeapon`. Celle d'une unité spéciale décide du modèle.
func set_unit(faction: int, weapon: int) -> void:
	_is_band = faction == Faction.PIRATE
	var model: Node3D = FactionModels.create(FactionModels.soldiers_scene(faction, weapon))
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var figure := Figure.new()
		figure.mesh = mesh
		figure.home = mesh.position
		figure.place = Vector2(mesh.position.x, mesh.position.z)
		mesh.owner = null
		mesh.reparent(_group, false)
		mesh.set_instance_shader_parameter(&"rhythm", _figures.size() * RHYTHM_GAP)
		_figures.append(figure)
	model.free()
	if weapon == SoldiersWeapon.CANNON:
		for figure: Figure in _figures:
			figure.gait = Gait.of_soldiers()
		_cannon = FieldCannon.new()
		_group.add_child(_cannon)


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
		_take_weapon(figure)


## Il ne change d'arme que les bras baissés.
func _take_weapon(figure: Figure) -> void:
	if figure.aim == 0.0:
		figure.mesh.set_instance_shader_parameter(&"stance", _weapon if figure.stance < 0 else figure.stance)


## Tous attaquent une fois dans cette direction de la carte, avec leur arme du moment.
## `reload_time` : secondes avant leur prochain tir, pendant lesquelles ils rechargent.
func fire(direction: Vector2, reload_time: float = 0.0) -> void:
	_reload_time = reload_time
	_facing = MapSpace.to_yaw(direction.angle())
	for index: int in _figures.size():
		if _figures[index].fallen < 0.0:
			_figures[index].shot = -BAND_SHOT_GAP * index if _is_band else 0.0
	if _cannon != null:
		get_tree().create_timer(SHOT, false).timeout.connect(_fire_cannon)
	elif _weapon == Weapon.GUN:
		get_tree().create_timer(SHOT, false).timeout.connect(_smoke)


func standing_count() -> int:
	return _figures.filter(func(figure: Figure) -> bool: return figure.fallen < 0.0).size()


func _process(delta: float) -> void:
	# Posé là par quelqu'un d'autre : il n'y a pas marché.
	if _glide == null or position != _glide.place:
		_glide = Glide.new(position, _group.rotation.y, PULL)
	if _glide.is_moving:
		_facing = MapSpace.to_yaw(MapSpace.to_map(_glide.velocity).angle())
	_glide.follow(_target, _facing, delta)
	var distance: float = position.distance_to(_glide.place)
	var turned: float = absf(angle_difference(_group.rotation.y, _glide.yaw))
	position = _glide.place
	_group.rotation.y = _glide.yaw
	_gait.advance(maxf(distance, turned * SPREAD), delta)
	for index: int in _figures.size():
		if _figures[index].fallen < SUNK:
			_animate(index, delta)
			_reload(index, delta)
		else:
			_figures[index].mesh.hide()
	if _cannon != null:
		if _glide.is_moving:
			_cannon.give_up()
		_cannon.advance(delta, distance / ModelScale.SOLDIER, _buried())


func _animate(index: int, delta: float) -> void:
	var figure: Figure = _figures[index]
	var mesh: MeshInstance3D = figure.mesh
	mesh.set_instance_shader_parameter(
		&"stride", _gait.stride + index * BAND_PHASE_GAP if _is_band else _gait.stride
	)
	figure.shot += delta
	# Des canonniers ne font aucun geste au tir : seul leur canon tire.
	if _cannon == null:
		figure.aim = move_toward(figure.aim, _aim(figure.shot), AIM_EASE * delta)
		figure.strike = move_toward(figure.strike, _strike(figure.shot), STRIKE_EASE * delta)
	_take_weapon(figure)
	mesh.set_instance_shader_parameter(&"aim", figure.aim)
	mesh.set_instance_shader_parameter(&"strike", figure.strike)
	figure.walk = _gait.walk if figure.fallen < 0.0 else move_toward(figure.walk, 0.0, FALL_EASE * delta)
	mesh.set_instance_shader_parameter(&"walk", figure.walk)
	if figure.fallen < 0.0:
		mesh.set_instance_shader_parameter(&"fall", 0.0)
		return
	figure.fallen += delta
	# Il cède, puis tombe de plus en plus vite. Un sur trois tombe en avant.
	var side: float = -1.0 if index % 3 == 1 else 1.0
	mesh.set_instance_shader_parameter(&"fall", side * pow(minf(figure.fallen / FALLING, 1.0), 1.8))
	if figure.fallen > SINKING:
		mesh.position.y -= GRAVE_DEPTH * delta / (SUNK - SINKING)


## Après le tir : chacun recharge son fusil, ou tient son poste autour du canon. Un départ ou une
## chute l'interrompt.
func _reload(index: int, delta: float) -> void:
	var figure: Figure = _figures[index]
	var can_load: bool = figure.fallen < 0.0 and not _glide.is_moving
	var loading: float = 0.0
	if _cannon != null:
		if can_load:
			var post: CannonDrill.Post = _drill(index, delta)
			loading = post.ready
			figure.stage = post.push
		elif figure.fallen < 0.0:
			figure.shot = INF
			_drill(index, delta)
	elif _weapon == Weapon.GUN:
		# Les boucaniers tirent l'un après l'autre : tous finissent à temps.
		var latest: float = BAND_SHOT_GAP * _figures.size() if _is_band else 0.0
		var end: float = _reload_time - LOAD_MARGIN - latest
		if figure.shot >= LOWERED and figure.shot < end:
			figure.stage = (figure.shot - LOWERED) / (end - LOWERED)
			loading = 1.0 if can_load else 0.0
	figure.loading = move_toward(figure.loading, loading, LOAD_EASE * delta)
	figure.mesh.set_instance_shader_parameter(&"loading", smoothstep(0.0, 1.0, figure.loading))
	figure.mesh.set_instance_shader_parameter(&"stage", figure.stage)


func _drill(index: int, delta: float) -> CannonDrill.Post:
	var figure: Figure = _figures[index]
	var home := Vector2(figure.home.x, figure.home.z)
	var post: CannonDrill.Post = CannonDrill.post_of(index, home, figure.shot - SHOT, FieldCannon.RECOIL)
	var before: Vector2 = figure.place
	figure.place = before.move_toward(post.place, DRILL_SPEED * delta)
	var step: Vector2 = figure.place - before
	figure.gait.advance(step.length() * ModelScale.SOLDIER, delta)
	var yaw: float = post.yaw
	# En chemin, il regarde où il va. Le canon, lui, se pousse de face.
	if post.ready == 0.0 and index not in CannonDrill.PUSHERS and step.length() > delta:
		yaw = -step.angle()
	figure.mesh.position = Vector3(figure.place.x, figure.home.y, figure.place.y)
	figure.mesh.rotation.y = lerp_angle(figure.mesh.rotation.y, yaw, minf(DRILL_TURN * delta, 1.0))
	if figure.gait.walk > figure.walk:
		figure.mesh.set_instance_shader_parameter(&"walk", figure.gait.walk)
		figure.mesh.set_instance_shader_parameter(&"stride", figure.gait.stride)
	# Le pourvoyeur pose son outil pour porter le boulet.
	var is_drilling: bool = figure.shot > LOWERED and figure.shot - SHOT < CannonDrill.LOADED
	figure.stance = Weapon.GRENADE if index == CannonDrill.LOADER and is_drilling else -1
	return post


## Part enfouie de ce que l'unité laisse derrière elle, quand plus personne n'est debout.
func _buried() -> float:
	var latest: float = INF
	for figure: Figure in _figures:
		latest = minf(latest, figure.fallen)
	return clampf((latest - SINKING) / (SUNK - SINKING), 0.0, 1.0)


func _aim(time: float) -> float:
	return smoothstep(0.0, AIMED, time) * (1.0 - smoothstep(LOWERING, LOWERED, time))


func _strike(time: float) -> float:
	if time < SHOT or time > LOWERED:
		return 0.0
	if _weapon == Weapon.GUN:
		return 1.0 - smoothstep(SHOT, SHOT + RECOIL, time)
	return smoothstep(SHOT, SHOT + SWING, time)


func _smoke() -> void:
	var muzzle: Vector3 = position + MUZZLE.rotated(Vector3.UP, _group.rotation.y)
	for scene: PackedScene in [MUZZLE_FLASH, MUZZLE_SMOKE]:
		_burst(scene.instantiate() as CPUParticles3D, muzzle)


func _fire_cannon() -> void:
	_cannon.fire()
	for scene: PackedScene in [VolleyEffect.FLASH_SCENE, VolleyEffect.SMOKE_SCENE]:
		var burst: CPUParticles3D = scene.instantiate()
		burst.scale = Vector3.ONE * CANNON_BURST
		burst.emission_box_extents = CANNON_BORE
		_burst(burst, _cannon.muzzle())


func _burst(burst: CPUParticles3D, place: Vector3) -> void:
	add_child(burst)
	burst.rotation.y = _group.rotation.y
	burst.global_position = place
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
