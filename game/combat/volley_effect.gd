class_name VolleyEffect
extends Node3D
## Une volée de boulets : éclair et fumée au départ, éclats de bois et gerbes
## d'eau à l'arrivée, puis plus rien.

const SMOKE_SCENE: PackedScene = preload("res://game/combat/smoke_burst.tscn")
const FLASH_SCENE: PackedScene = preload("res://game/combat/flash_burst.tscn")
const SPLASH_SCENE: PackedScene = preload("res://game/combat/splash_burst.tscn")
const DEBRIS_SCENE: PackedScene = preload("res://game/combat/debris_burst.tscn")

const FLIGHT_TIME: float = 0.6
## Du tir à la fin des dernières particules.
const DURATION: float = 2.4
const BALL_COUNT: int = 4
const BALL_SPACING: float = 1.4 * ModelScale.SHIP
const ARC_HEIGHT: float = 4.0
const SHIP_GUNS_HEIGHT: float = 1.4 * ModelScale.SHIP
const PORT_GUNS_HEIGHT: float = 5.8 * ModelScale.PORT
## Les canons du Fort dominent le port : leurs boulets passent au-dessus de ses toits.
const FORT_GUNS_HEIGHT: float = 4.7 * PortWing.METRE
const FORT_ARC_HEIGHT: float = 7.0
## Du milieu du Fort à son parapet.
const FORT_REACH: float = 3.8 * PortWing.METRE
const HULL_HEIGHT: float = 1.4 * ModelScale.SHIP
## Du centre du navire à la bouche des canons.
const MUZZLE: float = 1.6 * ModelScale.SHIP
## Endroits où l'eau jaillit, de part et d'autre de la coque touchée.
const SPLASH_OFFSETS: Array[float] = [-3.2, 2.4]

## Faux : les boulets tombent à l'eau, sans éclats de bois.
var _strikes: bool = true
var _from: Vector3
var _to: Vector3
var _arc_height: float = ARC_HEIGHT
var _balls: Array[MeshInstance3D] = []


static func create(from: Vector2, to: Vector2, guns_height: float) -> VolleyEffect:
	var effect := VolleyEffect.new()
	effect._from = MapSpace.to_scene(from) + Vector3.UP * guns_height
	effect._to = MapSpace.to_scene(to) + Vector3.UP * HULL_HEIGHT
	return effect


## Du haut du Fort, par-dessus le port. `ground` : l'altitude du Fort.
static func create_from_fort(from: Vector2, to: Vector2, ground: float) -> VolleyEffect:
	var parapet: Vector2 = from.move_toward(to, minf(FORT_REACH, from.distance_to(to) / 2.0))
	var effect: VolleyEffect = create(parapet, to, ground + FORT_GUNS_HEIGHT)
	effect._arc_height = FORT_ARC_HEIGHT
	return effect


## Un des canons d'un tir large : ses boulets finissent dans l'eau.
static func create_miss(from: Vector2, to: Vector2) -> VolleyEffect:
	var effect: VolleyEffect = create(from, to, SHIP_GUNS_HEIGHT)
	effect._to.y = 0.0
	effect._strikes = false
	return effect


func _ready() -> void:
	var direction: Vector3 = _direction()
	var along_deck: Vector3 = direction.cross(Vector3.UP)
	var ball_material := StandardMaterial3D.new()
	ball_material.albedo_color = Color(0.08, 0.08, 0.1)
	for index: int in BALL_COUNT:
		var offset: Vector3 = along_deck * (index - (BALL_COUNT - 1) / 2.0) * BALL_SPACING
		var ball: MeshInstance3D = _sphere(0.3 * ModelScale.SHIP, ball_material)
		ball.set_meta(&"offset", offset)
		_balls.append(ball)
	_burst(FLASH_SCENE, _from + direction * MUZZLE)
	_burst(SMOKE_SCENE, _from + direction * MUZZLE)
	_fly(0.0)
	var tween: Tween = create_tween()
	tween.tween_method(_fly, 0.0, 1.0, FLIGHT_TIME)
	tween.tween_callback(_hit)
	tween.tween_interval(DURATION - FLIGHT_TIME)
	tween.tween_callback(queue_free)


func _direction() -> Vector3:
	return Vector3(_to.x - _from.x, 0.0, _to.z - _from.z).normalized()


func _fly(progress: float) -> void:
	for ball: MeshInstance3D in _balls:
		var offset: Vector3 = ball.get_meta(&"offset")
		ball.position = _from.lerp(_to, progress) + offset
		ball.position.y += sin(progress * PI) * _arc_height
		ball.visible = progress < 1.0


func _hit() -> void:
	if _strikes:
		_burst(DEBRIS_SCENE, _to)
	var direction: Vector3 = _direction()
	var along_deck: Vector3 = direction.cross(Vector3.UP)
	for offset: float in SPLASH_OFFSETS:
		var place: Vector3 = _to + (along_deck * offset - direction * 2.0) * ModelScale.SHIP
		_burst(SPLASH_SCENE, Vector3(place.x, 0.0, place.z))


## Les scènes de particules partent vers +X.
func _burst(scene: PackedScene, place: Vector3) -> void:
	var burst: CPUParticles3D = scene.instantiate()
	burst.position = place
	burst.rotation.y = MapSpace.to_yaw(Vector2(_to.x - _from.x, _to.z - _from.z).angle())
	burst.scale = Vector3.ONE * (ModelScale.GUN_SMOKE if scene == SMOKE_SCENE else ModelScale.SHIP)
	add_child(burst)
	burst.emitting = true


func _sphere(radius: float, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = material
	var sphere := MeshInstance3D.new()
	sphere.mesh = mesh
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sphere)
	return sphere
