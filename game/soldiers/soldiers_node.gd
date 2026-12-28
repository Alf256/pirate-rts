class_name SoldiersNode
extends Node3D
## Groupe de soldats à terre : marche, attente, tir et chute. Un maillage par soldat,
## dont `soldiers.gdshader` bouge les membres.

## Armes que portent les modèles, dans l'ordre du shader. Une unité ordinaire a un fusil, et
## une lame ou des grenades. `BLADE` vaut pour tout ce qui s'abat d'une main : l'écouvillon
## d'un canonnier et la torche d'un artificier aussi.
## `BAYONET` : le même fusil, pointé à la hanche ; `BUTT` : on frappe de sa crosse ;
## `SHOVEL` : une pelle (`ShovelMesh`).
enum Weapon { GUN = 0, BLADE = 1, GRENADE = 2, PIKE = 3, BAYONET = 5, BUTT = 6, SHOVEL = 7 }


class Figure:
	extends RefCounted
	var mesh: MeshInstance3D
	## Sa place dans le groupe.
	var home: Vector3
	## Secondes depuis l'ordre de tirer. Négatif : il attend son tour.
	var shot: float = INF
	## Secondes depuis sa chute, ou -1 s'il est debout.
	var fallen: float = -1.0
	## Le coup qui l'abat est encore en l'air : secondes avant de tomber.
	## Ce que le trou où il se tient ajoute à sa hauteur.
	var rise: float = 0.0
	var doom: float = 0.0
	## 1 : sur le dos, -1 : face contre terre. Durée de la chute, demi-tour qu'il fait en tombant,
	## et élan que lui donne le coup, dans la scène.
	var side: float = 1.0
	var falling: float = FALLING
	var spin: float = 0.0
	var push := Vector3.ZERO
	## Retard sur ses voisins quand ils tirent.
	var lag: float = randf() * SHOT_GAP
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
	## Son maillage sans pelle, tant qu'il en tient une, ou null. Où il en est de son geste, de 0 à 1.
	var body: Mesh
	var dig: float = randf()


## Raideur avec laquelle le groupe suit l'hôte (`Glide`).
const PULL: float = 10.0
## Écart moyen au milieu du groupe : ils marchent aussi pour tourner.
const SPREAD: float = 0.6
## Au plus vite, en part par seconde : lever l'arme, frapper, et cesser de marcher en tombant.
const AIM_EASE: float = 4.5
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

## Écart entre deux voisins qui tirent ensemble.
const SHOT_GAP: float = 0.1

# Après une chute, en secondes. Le corps reste à terre, puis s'enfonce.
const FALLING: float = 0.95
## Part de la durée qui change de l'un à l'autre, et entre deux hommes touchés ensemble.
const FALLING_SPREAD: float = 0.2
const DOOM_GAP: float = 0.16
## Demi-tour au plus, et recul d'un homme touché par une balle.
const SPIN: float = 0.9
const STAGGER: float = 0.22
## Un boulet ou une grenade le projette : distance et hauteur.
const BLAST_PUSH: float = 0.9
const BLAST_HEIGHT: float = 0.55
## Un coup reçu explique les chutes qui suivent de si près.
const BLOW_MEMORY: float = 0.4
## Il descend dans un trou, ou en sort, sans saut.
const GROUND_EASE: float = 9.0
const SINKING: float = 45.0
const SUNK: float = 48.0
const GRAVE_DEPTH: float = 0.35

## Dans un trou plus profond, ils s'accroupissent. Une tranchée est plus creuse dans sa longueur :
## ils s'y alignent, à cet écart au plus et sur cette longueur au plus.
const HIDING_DEPTH: float = 0.3
const TRENCH_REACH: float = 1.0
const TRENCH_GAP: float = 0.9
const TRENCH_ROW: float = 3.2
const AXES: int = 8
const LOOK_AROUND: float = 0.3
const HIDE_EASE: float = 1.4
## Ils se relèvent d'autant pour tirer.
const PEEK: float = 0.8

## Secondes d'un coup de pelle, et moment où la terre part.
const DIG_PACE: float = 1.9
const DIG_THROW: float = 0.66
## Le sol descend peu à peu sous leurs pieds.
const DIG_EASE: float = 2.2
const CLODS: PackedScene = preload("res://game/combat/clod_burst.tscn")
const EARTH := Color(0.36, 0.26, 0.17)

const MUZZLE_SMOKE: PackedScene = preload("res://game/soldiers/musket_smoke.tscn")
const MUZZLE_FLASH: PackedScene = preload("res://game/soldiers/musket_flash.tscn")
## Bouche des fusils du premier rang.
const MUZZLE := Vector3(1.32, 0.78, 0.0)
## Taille de l'éclair et de la fumée d'un canon, qui sortent d'une seule bouche.
const CANNON_BURST: float = 0.3
const CANNON_BORE := Vector3(0.3, 0.2, 0.3)

## Ce qu'un trou ajoute au sol, ou lui retire, en un point de la carte.
var dug_rise: Callable
var _target: Vector3
var _facing: float = 0.0
var _glide: Glide
var _gait := Gait.of_soldiers()
var _weapon: Weapon = Weapon.GUN
var _is_band: bool = false
var _figures: Array[Figure] = []
## Corps de ceux qu'une recrue a remplacés, et depuis quand ils sont tombés.
var _bodies: Dictionary[MeshInstance3D, float] = {}
## Ils se battent au corps à corps, même des canonniers.
var _is_hand_to_hand: bool = false
## Dernier coup reçu : d'où il pousse, s'il projette, et depuis quand.
var _blow := Vector2.ZERO
var _is_blast: bool = false
var _blow_time: float = INF
var _blow_delay: float = 0.0
## Secondes entre deux tirs. Zéro : ils ne rechargent pas.
var _reload_time: float = 0.0
## Direction de la carte où ils creusent, ou zéro.
var _digging := Vector2.ZERO
## Ils sont dans un trou, et le sens de la tranchée sur la carte, ou zéro dans un simple trou.
var _is_hiding: bool = false
var _trench := Vector2.ZERO
var _look_wait: float = 0.0
## De 0 à 1 : accroupis, et alignés dans la tranchée.
var _crouch: float = 0.0
var _row: float = 0.0
## Null si l'unité n'en a pas.
var _cannon: FieldCannon
## Un homme seul de son unité, avec ses propres gestes. Null pour les autres.
var _lone: LoneSoldier

@onready var _group: Node3D = $Figures
## Les corps restent là où ils sont tombés quand le groupe repart.
@onready var _ground: Node3D = $Fallen


func _ready() -> void:
	_group.scale = Vector3.ONE * ModelScale.SOLDIER
	NightLamp.carry(_group)


## `weapon` : son arme dans `SoldiersWeapon`. Celle d'une unité spéciale décide du modèle.
func set_unit(faction: int, weapon: int) -> void:
	_is_band = FactionLook.of(faction) == Faction.PIRATE
	if LoneSoldier.MODELS.has(weapon):
		_lone = LoneSoldier.create(weapon)
		_group.add_child(_lone)
		return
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
	if _lone != null:
		_lone.show_standing(count > 0, at_once)
	for index: int in _figures.size():
		var figure: Figure = _figures[index]
		var is_standing: bool = index < count
		if is_standing and figure.fallen >= 0.0:
			_replace(figure)
		elif not is_standing and figure.fallen < 0.0:
			figure.fallen = SUNK if at_once else 0.0
			figure.shot = INF
			figure.mesh.reparent(_ground)
			figure.rise = _rise_under(figure.mesh)
			if not at_once:
				_doom(figure)


## Une recrue prend sa place dans le rang ; son corps reste à terre.
func _replace(figure: Figure) -> void:
	var body: MeshInstance3D = figure.mesh
	if figure.fallen < SUNK:
		figure.mesh = body.duplicate()
		_group.add_child(figure.mesh)
		_bodies[body] = figure.fallen
	else:
		body.reparent(_group, false)
	figure.fallen = -1.0
	figure.rise = 0.0
	figure.doom = 0.0
	figure.mesh.transform = Transform3D(Basis.IDENTITY, figure.home)
	figure.mesh.set_instance_shader_parameter(&"rhythm", body.get_instance_shader_parameter(&"rhythm"))
	figure.mesh.set_instance_shader_parameter(&"fall", 0.0)
	figure.mesh.show()


## L'unité n'est plus là, ses morts si. Vrai s'il en reste à terre.
func leave_bodies() -> bool:
	_group.hide()
	return not _bodies.is_empty() or _figures.any(
		func(figure: Figure) -> bool: return figure.fallen >= 0.0 and figure.fallen < SINKING
	)


## On leur tire dessus dans cette direction de la carte. `delay` : secondes avant l'impact.
func show_blow(direction: Vector2, is_blast: bool, delay: float) -> void:
	_blow = direction.normalized()
	_is_blast = is_blast
	_blow_delay = delay
	_blow_time = 0.0


## Décide de sa chute, d'après le dernier coup reçu.
func _doom(figure: Figure) -> void:
	var is_known: bool = _blow_time < BLOW_MEMORY
	figure.doom = randf() * DOOM_GAP + (maxf(_blow_delay - _blow_time, 0.0) if is_known else 0.0)
	figure.falling = FALLING * (1.0 - randf() * FALLING_SPREAD)
	figure.spin = randf_range(-SPIN, SPIN)
	var ahead := Vector2.from_angle(-figure.mesh.global_rotation.y)
	var push: Vector2 = _blow if is_known else -ahead
	# Un coup de face couche plutôt sur le dos, un coup dans le dos face contre terre.
	figure.side = -1.0 if push.dot(ahead) > 0.0 or randf() < 0.3 else 1.0
	figure.push = MapSpace.to_scene(push) * (BLAST_PUSH if is_known and _is_blast else STAGGER)
	figure.push *= randf_range(0.6, 1.2)


func show_weapon(weapon: Weapon) -> void:
	_weapon = weapon
	for figure: Figure in _figures:
		_take_weapon(figure)


## Il ne change d'arme que les bras baissés.
func _take_weapon(figure: Figure) -> void:
	if figure.aim == 0.0:
		_take_shovel(figure, _weapon == Weapon.SHOVEL and figure.fallen < 0.0)
		figure.mesh.set_instance_shader_parameter(&"stance", _weapon if figure.stance < 0 else figure.stance)


func _take_shovel(figure: Figure, is_taken: bool) -> void:
	if is_taken and figure.body == null:
		figure.body = figure.mesh.mesh
		figure.mesh.mesh = ShovelMesh.of(figure.body)
	elif not is_taken and figure.body != null:
		figure.mesh.mesh = figure.body
		figure.body = null


## Tous attaquent une fois dans cette direction de la carte, avec leur arme du moment.
## `reload_time` : secondes avant leur prochain tir, pendant lesquelles ils rechargent.
func fire(direction: Vector2, reload_time: float = 0.0, is_hand_to_hand: bool = false) -> void:
	_is_hand_to_hand = is_hand_to_hand
	_reload_time = reload_time
	_facing = MapSpace.to_yaw(direction.angle())
	if _lone != null:
		_lone.strike()
		return
	for index: int in _figures.size():
		if _figures[index].fallen < 0.0:
			_figures[index].shot = -BAND_SHOT_GAP * index if _is_band else -_figures[index].lag
	if _cannon != null and not is_hand_to_hand:
		get_tree().create_timer(SHOT, false).timeout.connect(_fire_cannon)
	elif _weapon == Weapon.GUN:
		get_tree().create_timer(SHOT, false).timeout.connect(_smoke)


## Ceux qui sont restés avec leur dresseur.
func show_marmosets(count: int) -> void:
	if _lone != null:
		_lone.show_marmosets(count)


## `way` : zéro s'ils ne creusent plus.
func show_digging(way: Vector2) -> void:
	_digging = way
	if way != Vector2.ZERO:
		_facing = MapSpace.to_yaw(way.angle())


## Chacun à son rythme : il plante, soulève et jette, sans temps mort.
func _dig(figure: Figure, delta: float) -> void:
	var before: float = figure.dig
	figure.dig = fmod(before + delta / DIG_PACE, 1.0)
	if before < DIG_THROW and figure.dig >= DIG_THROW and figure.aim > 0.5:
		var burst: CPUParticles3D = CLODS.instantiate()
		burst.color = EARTH
		burst.amount = 7
		burst.scale = Vector3.ONE * 0.35
		_burst(burst, figure.mesh.global_position + MapSpace.to_scene(_digging) * 0.45 + Vector3.UP * 0.25)


func standing_count() -> int:
	if _lone != null:
		return int(_lone.is_standing())
	return _figures.filter(func(figure: Figure) -> bool: return figure.fallen < 0.0).size()


func _process(delta: float) -> void:
	_blow_time += delta
	# Posé là par quelqu'un d'autre : il n'y a pas marché.
	if _glide == null or position != _glide.place:
		_glide = Glide.new(position, _group.rotation.y, PULL)
	# Le sol qui descend sous une pelle n'est pas une marche.
	if _glide.is_moving and _digging == Vector2.ZERO:
		_facing = MapSpace.to_yaw(MapSpace.to_map(_glide.velocity).angle())
	_glide.follow(_target, _facing, delta)
	var distance: float = position.distance_to(_glide.place)
	var turned: float = absf(angle_difference(_group.rotation.y, _glide.yaw))
	position = _glide.place
	_group.rotation.y = _glide.yaw
	_gait.advance(maxf(maxf(distance, turned * SPREAD), _hide(delta)), delta)
	_bury(delta)
	if _lone != null:
		_lone.advance(delta, _glide.is_moving and _digging == Vector2.ZERO)
		if _digging != Vector2.ZERO and _lone.gesture() == LoneSoldier.IDLE:
			_lone.strike()
	for index: int in _figures.size():
		if _figures[index].fallen < SUNK:
			_animate(index, delta)
			_reload(index, delta)
		else:
			_figures[index].mesh.hide()
	if _cannon != null:
		if _glide.is_moving and _digging == Vector2.ZERO:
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
	if figure.body != null:
		var is_at_work: bool = _digging != Vector2.ZERO and figure.fallen < 0.0
		figure.aim = move_toward(figure.aim, 1.0 if is_at_work else 0.0, AIM_EASE * 0.6 * delta)
		figure.strike = 0.0
		_dig(figure, delta)
	elif _cannon == null or _is_hand_to_hand:
		figure.aim = move_toward(figure.aim, _aim(figure.shot), AIM_EASE * delta)
		figure.strike = move_toward(figure.strike, _strike(figure.shot), STRIKE_EASE * delta)
	_take_weapon(figure)
	mesh.set_instance_shader_parameter(&"aim", smoothstep(0.0, 1.0, figure.aim))
	mesh.set_instance_shader_parameter(&"strike", smoothstep(0.0, 1.0, figure.strike))
	figure.walk = _gait.walk if figure.fallen < 0.0 else move_toward(figure.walk, 0.0, FALL_EASE * delta)
	mesh.set_instance_shader_parameter(&"walk", figure.walk)
	mesh.set_instance_shader_parameter(&"crouch", _crouch * (1.0 - PEEK * figure.aim))
	_follow_ground(figure, delta)
	if figure.fallen < 0.0:
		mesh.set_instance_shader_parameter(&"fall", 0.0)
		return
	if figure.doom > 0.0:
		figure.doom -= delta
		return
	var before: float = minf(figure.fallen / figure.falling, 1.0)
	figure.fallen += delta
	var share: float = minf(figure.fallen / figure.falling, 1.0)
	mesh.set_instance_shader_parameter(&"fall", figure.side * share)
	# Le coup le pousse et le fait tourner tant qu'il n'est pas à terre.
	mesh.rotation.y += figure.spin * (smoothstep(0.0, 0.8, share) - smoothstep(0.0, 0.8, before))
	mesh.position += figure.push * (_slide(share) - _slide(before))
	if figure.push.length() > STAGGER * 2.0:
		mesh.position.y += BLAST_HEIGHT * (_arc(share) - _arc(before))
	if figure.fallen > SINKING:
		mesh.position.y -= GRAVE_DEPTH * delta / (SUNK - SINKING)


## Cherche l'abri du sol autour d'eux, et s'y range. Renvoie le chemin fait par chacun.
func _hide(delta: float) -> float:
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = LOOK_AROUND
		_look_for_trench()
	# En creusant, ils s'alignent déjà sur la tranchée à venir.
	var is_still: bool = _digging != Vector2.ZERO or (_is_hiding and not _glide.is_moving)
	_crouch = move_toward(
		_crouch, 1.0 if is_still and _digging == Vector2.ZERO and not _is_hand_to_hand else 0.0,
		HIDE_EASE * delta
	)
	var before: float = _row
	_row = move_toward(_row, 1.0 if is_still and _trench != Vector2.ZERO else 0.0, HIDE_EASE * delta)
	if _cannon != null or (_row == 0.0 and before == 0.0):
		return 0.0
	var way: Vector3 = MapSpace.to_scene(_trench).rotated(Vector3.UP, -_group.rotation.y)
	var gap: float = minf(TRENCH_GAP, TRENCH_ROW / maxf(_figures.size() - 1.0, 1.0)) / ModelScale.SOLDIER
	for figure: Figure in _figures:
		if figure.fallen >= 0.0:
			continue
		# Chacun va à la place la plus proche, sans croiser ses voisins.
		var rank: int = 0
		for other: Figure in _figures:
			if other.home.dot(way) < figure.home.dot(way):
				rank += 1
		var place: Vector3 = figure.home.lerp(
			way * (rank - (_figures.size() - 1) / 2.0) * gap, smoothstep(0.0, 1.0, _row)
		)
		figure.mesh.position.x = place.x
		figure.mesh.position.z = place.z
	return absf(_row - before) * SPREAD


func _look_for_trench() -> void:
	if _digging != Vector2.ZERO:
		_trench = _digging.orthogonal()
	if not dug_rise.is_valid() or _glide.is_moving:
		return
	var here: Vector2 = MapSpace.to_map(global_position)
	_is_hiding = (dug_rise.call(here) as float) < -HIDING_DEPTH
	if not _is_hiding:
		return
	var deepest: float = INF
	var best := Vector2.ZERO
	var across: float = 0.0
	for index: int in AXES:
		var axis := Vector2.from_angle(PI * index / AXES)
		var side: Vector2 = axis.orthogonal() * TRENCH_REACH
		var rise: float = maxf(dug_rise.call(here + axis * TRENCH_REACH), dug_rise.call(here - axis * TRENCH_REACH))
		if rise < deepest:
			deepest = rise
			best = axis
			across = maxf(dug_rise.call(here + side), dug_rise.call(here - side))
	var is_trench: bool = deepest < -HIDING_DEPTH and across > deepest + HIDING_DEPTH
	if is_trench and (_trench == Vector2.ZERO or absf(_trench.dot(best)) < 0.8):
		_trench = best
	elif not is_trench and _row == 0.0:
		_trench = Vector2.ZERO


## Chacun garde les pieds au sol dans un trou, même quand le milieu de l'unité est au bord.
func _follow_ground(figure: Figure, delta: float) -> void:
	if not dug_rise.is_valid():
		return
	var rise: float = _rise_under(figure.mesh)
	var scale_there: float = 1.0
	if figure.fallen < 0.0:
		rise -= dug_rise.call(MapSpace.to_map(global_position)) as float
		scale_there = ModelScale.SOLDIER
	var before: float = figure.rise
	figure.rise = lerpf(before, rise, 1.0 - exp(-(GROUND_EASE if _digging == Vector2.ZERO else DIG_EASE) * delta))
	figure.mesh.position.y += (figure.rise - before) / scale_there


func _rise_under(mesh: MeshInstance3D) -> float:
	return dug_rise.call(MapSpace.to_map(mesh.global_position)) if dug_rise.is_valid() else 0.0


func _bury(delta: float) -> void:
	for body: MeshInstance3D in _bodies.keys():
		_bodies[body] += delta
		if _bodies[body] > SINKING:
			body.position.y -= GRAVE_DEPTH * delta / (SUNK - SINKING)
		if _bodies[body] > SUNK:
			_bodies.erase(body)
			body.queue_free()


## Après le tir : chacun recharge son fusil, ou tient son poste autour du canon. Un départ ou une
## chute l'interrompt.
func _reload(index: int, delta: float) -> void:
	var figure: Figure = _figures[index]
	if figure.body != null:
		figure.loading = 0.0
		figure.mesh.set_instance_shader_parameter(&"loading", 0.0)
		figure.mesh.set_instance_shader_parameter(&"stage", figure.dig)
		return
	var can_load: bool = figure.fallen < 0.0 and not _glide.is_moving
	var loading: float = 0.0
	if _cannon != null:
		if can_load and not _is_hand_to_hand:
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
	figure.mesh.position = Vector3(
		figure.place.x, figure.home.y + figure.rise / ModelScale.SOLDIER, figure.place.y
	)
	figure.mesh.rotation.y = lerp_angle(figure.mesh.rotation.y, yaw, minf(DRILL_TURN * delta, 1.0))
	if figure.gait.walk > figure.walk:
		figure.mesh.set_instance_shader_parameter(&"walk", figure.gait.walk)
		figure.mesh.set_instance_shader_parameter(&"stride", figure.gait.stride)
	# Le pourvoyeur pose son outil pour porter le boulet.
	var is_drilling: bool = figure.shot > LOWERED and figure.shot - SHOT < CannonDrill.LOADED
	figure.stance = Weapon.GRENADE if index == CannonDrill.LOADER and is_drilling else -1
	return post


static func _slide(share: float) -> float:
	return 1.0 - pow(1.0 - minf(share / 0.8, 1.0), 2.0)


static func _arc(share: float) -> float:
	return sin(PI * minf(share / 0.75, 1.0))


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
