class_name BroadsideEffect
extends Node3D
## Bordée d'un navire : le feu et la fumée à la bouche de chaque canon, puis un boulet par
## canon. Touché, des éclats de bois volent de la coque ; manqué, une gerbe jaillit à côté.

const FLIGHT_TIME: float = 0.6
const LIFETIME: float = 2.8
const ARC_HEIGHT: float = 3.0
const BALL_RADIUS: float = 0.22 * ModelScale.SHIP
## Les deux boulets d'un tir chaîné : leur taille, leur écart et leurs tours par seconde.
const CHAIN_BALL_RADIUS: float = 0.18 * ModelScale.SHIP
const CHAIN_LENGTH: float = 1.3 * ModelScale.SHIP
const CHAIN_SPIN: float = 2.5
## Longueur de flanc que se partagent les canons d'un navire qu'on ne voit pas encore.
const DECK_LENGTH: float = 5.0 * ModelScale.SHIP
## Les canons partent en plusieurs salves, à cet écart.
const WAVES: int = 3
const WAVE_GAP: float = 0.13
## Feu et fumée d'un seul canon : bouffées, et leur taille par rapport à une bordée entière.
const PUFFS: int = 3
const PUFF_SIZE: float = 0.42


class Ball:
	extends RefCounted
	var node: MeshInstance3D
	var from: Vector3
	var to: Vector3
	var is_hit: bool
	## Secondes avant le départ, puis en vol sous 0.
	var wait: float


static var _round_shot: Mesh
static var _chain_shot: Mesh

var _balls: Array[Ball] = []
var _aim: Vector2


## Attente du coup de ce rang, la même pour la flamme, le recul et le boulet.
static func shot_delay(index: int) -> float:
	return (index % WAVES) * WAVE_GAP


## Bouches réparties le long du flanc, faute de voir le navire.
static func along_flank(from: Vector2, direction: Vector2, count: int) -> PackedVector3Array:
	var places: PackedVector3Array = []
	for index: int in count:
		var along: float = ((index + 0.5) / count - 0.5) * DECK_LENGTH
		places.append(
			MapSpace.to_scene(
				from + direction * VolleyEffect.MUZZLE + direction.orthogonal() * along
			) + Vector3.UP * VolleyEffect.SHIP_GUNS_HEIGHT
		)
	return places


## Le feu et la fumée de chaque canon, pour qui voit le tireur.
static func create_smoke(muzzles: PackedVector3Array, flank: Vector2) -> BroadsideEffect:
	var effect := BroadsideEffect.new()
	for wave: int in mini(WAVES, muzzles.size()):
		var mouths: PackedVector3Array = []
		for index: int in range(wave, muzzles.size(), WAVES):
			mouths.append(muzzles[index])
		for scene: PackedScene in [VolleyEffect.FLASH_SCENE, VolleyEffect.SMOKE_SCENE]:
			effect._blast(scene, mouths, flank, shot_delay(wave))
	return effect


## Les boulets, pour qui voit aussi la cible. `aim` : du tireur vers elle.
static func create(
	muzzles: PackedVector3Array, aim: Vector2, places: PackedVector2Array,
	hits: PackedByteArray, chained: PackedByteArray
) -> BroadsideEffect:
	var effect := BroadsideEffect.new()
	effect._aim = aim
	var middle: Vector3 = Vector3.ZERO
	for muzzle: Vector3 in muzzles:
		middle += muzzle / muzzles.size()
	var across: Vector3 = MapSpace.to_scene(aim.orthogonal())
	for index: int in places.size():
		var ball := Ball.new()
		ball.is_hit = hits[index] == 1
		ball.from = muzzles[index]
		ball.to = MapSpace.to_scene(places[index])
		if ball.is_hit:
			# Sur le bord qui fait face, à la hauteur du canon qui l'a tiré.
			ball.to += across * clampf(
				(muzzles[index] - middle).dot(across), -DECK_LENGTH / 2.0, DECK_LENGTH / 2.0
			) - MapSpace.to_scene(aim) * VolleyEffect.MUZZLE
			ball.to.y = VolleyEffect.HULL_HEIGHT
		ball.wait = shot_delay(index)
		ball.node = MeshInstance3D.new()
		ball.node.mesh = _chain_mesh() if chained[index] == 1 else _round_mesh()
		ball.node.rotation.y = randf() * TAU
		ball.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball.node.hide()
		effect.add_child(ball.node)
		effect._balls.append(ball)
	return effect


func _ready() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	for ball: Ball in _balls.duplicate():
		ball.wait -= delta
		var progress: float = -ball.wait / FLIGHT_TIME
		ball.node.visible = progress > 0.0
		if progress < 1.0:
			ball.node.position = ball.from.lerp(ball.to, maxf(progress, 0.0))
			ball.node.position.y += sin(maxf(progress, 0.0) * PI) * ARC_HEIGHT
			ball.node.rotation.y += CHAIN_SPIN * TAU * delta
			continue
		_balls.erase(ball)
		ball.node.queue_free()
		_burst(
			VolleyEffect.DEBRIS_SCENE if ball.is_hit else VolleyEffect.SPLASH_SCENE,
			ball.to, ModelScale.SHIP, -_aim if ball.is_hit else Vector2.RIGHT
		)


## Les scènes de particules partent vers +X.
func _burst(
	scene: PackedScene, place: Vector3, size: float, direction: Vector2 = Vector2.RIGHT
) -> void:
	var burst: CPUParticles3D = scene.instantiate()
	burst.position = place
	burst.rotation.y = MapSpace.to_yaw(direction.angle())
	burst.scale = Vector3.ONE * size
	add_child(burst)
	if is_inside_tree():
		burst.emitting = true
	else:
		burst.ready.connect(burst.set_emitting.bind(true))


## Une seule source de particules pour tous ces canons : une bordée de vaisseau de ligne en a
## quinze.
func _blast(
	scene: PackedScene, mouths: PackedVector3Array, direction: Vector2, delay: float
) -> void:
	var burst: CPUParticles3D = scene.instantiate()
	burst.rotation.y = MapSpace.to_yaw(direction.angle())
	burst.scale = Vector3.ONE * ModelScale.GUN_SMOKE
	var places: PackedVector3Array = []
	for mouth: Vector3 in mouths:
		places.append(burst.transform.affine_inverse() * mouth)
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	burst.emission_points = places
	burst.amount = PUFFS * mouths.size()
	burst.scale_amount_min *= PUFF_SIZE
	burst.scale_amount_max *= PUFF_SIZE
	add_child(burst)
	burst.ready.connect(func() -> void:
		if delay > 0.0:
			await burst.get_tree().create_timer(delay, false).timeout
		burst.emitting = true
	)


static func _round_mesh() -> Mesh:
	if _round_shot == null:
		_round_shot = _sphere(BALL_RADIUS)
	return _round_shot


static func _chain_mesh() -> Mesh:
	if _chain_shot == null:
		var tool := SurfaceTool.new()
		for side: float in [-0.5, 0.5]:
			tool.append_from(
				_sphere(CHAIN_BALL_RADIUS), 0,
				Transform3D(Basis.IDENTITY, Vector3.RIGHT * CHAIN_LENGTH * side)
			)
		var chain := CylinderMesh.new()
		chain.top_radius = CHAIN_BALL_RADIUS * 0.35
		chain.bottom_radius = chain.top_radius
		chain.height = CHAIN_LENGTH
		chain.radial_segments = 5
		chain.rings = 1
		tool.append_from(chain, 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO))
		tool.set_material(_iron())
		_chain_shot = tool.commit()
	return _chain_shot


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _iron()
	return mesh


static func _iron() -> StandardMaterial3D:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.08, 0.1)
	return iron
