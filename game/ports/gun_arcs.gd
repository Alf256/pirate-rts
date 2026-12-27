class_name GunArcs
extends MeshInstance3D
## Arcs au sol où tirent les canons d'un port : un secteur par canon, avec son bord.

const WIDTH: float = 0.45
## Le bord compte ce nombre de pas, le fond moins d'anneaux : il suit le relief.
const STEPS: int = 24
const RINGS: int = 8
const LIFT: float = 0.5
const FILL: float = 0.09

## Ce que montre le dessin : il ne se refait que si un canon change.
var _shown: Array = []


func show_guns(guns: Array[PortGun], balance: Balance, ground: Callable, color: Color) -> void:
	var wanted: Array = [balance.port_cannon_range]
	for gun: PortGun in guns:
		wanted.append([gun.place, gun.bearing])
	if wanted == _shown:
		return
	_shown = wanted
	mesh = null
	if guns.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for gun: PortGun in guns:
		_draw(tool, gun, balance, ground, color)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	mesh = tool.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _draw(
	tool: SurfaceTool, gun: PortGun, balance: Balance, ground: Callable, color: Color
) -> void:
	var reach: float = balance.port_cannon_range
	var half: float = minf(balance.port_cannon_arc / 2.0, PI)
	var spot := func(share: float, distance: float) -> Vector3:
		return _spot(
			gun.place + Vector2.from_angle(gun.bearing + lerpf(-half, half, share)) * distance, ground
		)
	var fill := Color(color, color.a * FILL)
	for step: int in STEPS:
		var from: float = float(step) / STEPS
		var to: float = float(step + 1) / STEPS
		for ring: int in RINGS:
			var near: float = reach * ring / RINGS
			var far: float = reach * (ring + 1) / RINGS
			_quad(tool, [spot.call(from, near), spot.call(to, near), spot.call(to, far), spot.call(from, far)], fill)
		_quad(tool, [
			spot.call(from, reach - WIDTH), spot.call(to, reach - WIDTH), spot.call(to, reach), spot.call(from, reach),
		], color)
	# Les deux côtés du secteur.
	for share: float in [0.0, 1.0]:
		var aside: Vector2 = Vector2.from_angle(
			gun.bearing + lerpf(-half, half, share)
		).orthogonal() * WIDTH / 2.0
		var way: Vector2 = Vector2.from_angle(gun.bearing + lerpf(-half, half, share)) * reach
		for step: int in STEPS:
			var from: Vector2 = gun.place + way * step / STEPS
			var to: Vector2 = gun.place + way * (step + 1) / STEPS
			_quad(tool, [
				_spot(from - aside, ground), _spot(from + aside, ground),
				_spot(to + aside, ground), _spot(to - aside, ground),
			], color)


## Point du sol, ou de la mer, dans le repère de ce dessin.
func _spot(point: Vector2, ground: Callable) -> Vector3:
	var height: float = maxf(ground.call(point) as float, 0.0) + LIFT
	return MapSpace.to_scene(point) + Vector3.UP * height - global_position


static func _quad(tool: SurfaceTool, corners: Array, color: Color) -> void:
	tool.set_color(color)
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(corners[index] as Vector3)
