class_name BroadsideEffect
extends Node3D
## Une volée de boulets et la fumée du tir, puis plus rien.

const FLIGHT_TIME: float = 0.6
const SMOKE_TIME: float = 1.6
const BALL_COUNT: int = 4
const BALL_SPACING: float = 1.4
const ARC_HEIGHT: float = 4.0
const DECK_HEIGHT: float = 1.8

var _from: Vector3
var _to: Vector3
var _balls: Array[MeshInstance3D] = []


static func create(from: Vector2, to: Vector2) -> BroadsideEffect:
	var effect := BroadsideEffect.new()
	effect._from = MapSpace.to_scene(from) + Vector3.UP * DECK_HEIGHT
	effect._to = MapSpace.to_scene(to) + Vector3.UP * DECK_HEIGHT
	return effect


func _ready() -> void:
	var direction: Vector3 = _from.direction_to(_to)
	var along_deck: Vector3 = direction.cross(Vector3.UP)
	var smoke := _material(Color(0.95, 0.93, 0.9, 0.85))
	var tween: Tween = create_tween().set_parallel()
	for index: int in BALL_COUNT:
		var offset: Vector3 = along_deck * (index - (BALL_COUNT - 1) / 2.0) * BALL_SPACING
		var ball: MeshInstance3D = _sphere(0.4, _material(Color(0.08, 0.08, 0.1)))
		ball.set_meta(&"offset", offset)
		_balls.append(ball)
		var puff: MeshInstance3D = _sphere(0.8, smoke)
		puff.position = _from + offset + direction * 2.0
		tween.tween_property(puff, "scale", Vector3.ONE * 2.2, SMOKE_TIME)
	_fly(0.0)
	tween.tween_method(_fly, 0.0, 1.0, FLIGHT_TIME)
	tween.tween_property(smoke, "albedo_color:a", 0.0, SMOKE_TIME)
	tween.chain().tween_callback(queue_free)


func _fly(progress: float) -> void:
	for ball: MeshInstance3D in _balls:
		var offset: Vector3 = ball.get_meta(&"offset")
		ball.position = _from.lerp(_to, progress) + offset
		ball.position.y += sin(progress * PI) * ARC_HEIGHT
		ball.visible = progress < 1.0


func _sphere(radius: float, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = material
	var sphere := MeshInstance3D.new()
	sphere.mesh = mesh
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sphere)
	return sphere


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
