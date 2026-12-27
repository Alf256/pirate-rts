class_name BroadsideEffect
extends Node3D
## Bordée d'un navire : fumée le long du flanc, puis un boulet par canon. Chacun finit dans
## la coque, avec des éclats de bois, ou dans l'eau, avec une gerbe.

const FLIGHT_TIME: float = 0.6
const LIFETIME: float = 2.4
const ARC_HEIGHT: float = 3.0
const BALL_RADIUS: float = 0.22 * ModelScale.SHIP
## Longueur de flanc que se partagent les canons.
const DECK_LENGTH: float = 5.0 * ModelScale.SHIP
## Les coups ne partent pas tous au même instant.
const LAST_SHOT: float = 0.35
## Endroits du flanc d'où monte la fumée.
const PUFFS: Array[float] = [-0.35, 0.0, 0.35]


class Ball:
	extends RefCounted
	var node: MeshInstance3D
	var from: Vector3
	var to: Vector3
	var is_hit: bool
	## Secondes avant le départ, puis en vol sous 0.
	var wait: float


var _balls: Array[Ball] = []


## Le flanc et sa fumée, pour qui voit le tireur.
static func create_smoke(from: Vector2, flank: Vector2) -> BroadsideEffect:
	var effect := BroadsideEffect.new()
	for share: float in PUFFS:
		var place: Vector2 = (
			from + flank * VolleyEffect.MUZZLE + flank.orthogonal() * share * DECK_LENGTH
		)
		for scene: PackedScene in [VolleyEffect.FLASH_SCENE, VolleyEffect.SMOKE_SCENE]:
			effect._burst(
				scene, MapSpace.to_scene(place) + Vector3.UP * VolleyEffect.SHIP_GUNS_HEIGHT,
				ModelScale.GUN_SMOKE, flank
			)
	return effect


## Les boulets, pour qui voit aussi la cible.
static func create(
	from: Vector2, target: Vector2, places: PackedVector2Array, hits: PackedByteArray
) -> BroadsideEffect:
	var effect := BroadsideEffect.new()
	var aim: Vector2 = from.direction_to(target)
	var mesh := SphereMesh.new()
	mesh.radius = BALL_RADIUS
	mesh.height = BALL_RADIUS * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.08, 0.1)
	mesh.material = iron
	for index: int in places.size():
		var share: float = (index + 0.5) / places.size() - 0.5
		var along: Vector2 = aim.orthogonal() * share * DECK_LENGTH
		var ball := Ball.new()
		ball.is_hit = hits[index] == 1
		ball.from = (
			MapSpace.to_scene(from + aim * VolleyEffect.MUZZLE + along)
			+ Vector3.UP * VolleyEffect.SHIP_GUNS_HEIGHT
		)
		ball.to = MapSpace.to_scene(places[index] + (along if ball.is_hit else Vector2.ZERO))
		if ball.is_hit:
			ball.to.y = VolleyEffect.HULL_HEIGHT
		ball.wait = randf() * LAST_SHOT
		ball.node = MeshInstance3D.new()
		ball.node.mesh = mesh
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
			continue
		_balls.erase(ball)
		ball.node.queue_free()
		_burst(
			VolleyEffect.DEBRIS_SCENE if ball.is_hit else VolleyEffect.SPLASH_SCENE,
			ball.to, ModelScale.SHIP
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
