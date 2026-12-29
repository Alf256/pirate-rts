extends RefCounted
## Habille les parois de vraies roches, et sème récifs et massifs.
func apply(scene: MatchScene) -> void:
	var map: SeaMap = scene._map
	var at: Vector2 = map.all_ports()[int(OS.get_cmdline_user_args()[0])]
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var shader: Shader = load("res://assets/refonte/painted_rock.gdshader")
	var walls: Array = []
	for n: String in ["rock_face_01", "rock_face_02", "namaqualand_cliff_02"]:
		walls.append(_load(n, shader))
	var spots: Array = [[], [], []]
	var stones: Array = []
	var step := 2.6
	var steep := 0
	for ix: int in range(-60, 61):
		for iy: int in range(-60, 61):
			var p: Vector2 = at + Vector2(ix, iy) * step + Vector2(dice.randf(), dice.randf()) * step * 0.8
			var h: float = scene._map_display.surface_height(p)
			var g := Vector2(scene._map_display.surface_height(p + Vector2(1.5, 0)) - scene._map_display.surface_height(p - Vector2(1.5, 0)),
				scene._map_display.surface_height(p + Vector2(0, 1.5)) - scene._map_display.surface_height(p - Vector2(0, 1.5))) / 3.0
			var slope: float = g.length()
			steep += int(slope > 1.05)
			if h < 0.2 or slope < 1.05: continue
			if map.deposits.any(func(d: Deposit) -> bool: return d.position.distance_to(p) < 11.0): continue
			if dice.randf() > 0.72: continue
			var down: Vector2 = -g.normalized()
			var yaw: float = atan2(down.x, down.y) + dice.randf_range(-0.35, 0.35)
			var kind: int = dice.randi() % 3
			var size: float = dice.randf_range(5.5, 10.0) * (1.6 if kind == 2 else 1.0)
			if h < 5.0: size *= 0.5
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -clampf(0.9 - atan(slope) * 0.7, 0.0, 0.7))
			basis = basis.scaled_local(Vector3(size, size * dice.randf_range(1.0, 1.5), size * 0.8))
			spots[kind].append(Transform3D(basis, Vector3(p.x + down.x * size * 0.2, h + 0.2, p.y + down.y * size * 0.2)))
	for k: int in 3: _stand(scene, walls[k], spots[k])
	print("ok roches ", spots.map(func(s: Array) -> int: return s.size()), " ", steep, " pente au sud ", scene._map.reliefs()[0].slope_at(at))

func _load(n: String, shader: Shader) -> Array:
	var root: Node = (load("res://assets/refonte/%s.glb" % n) as PackedScene).instantiate()
	var mesh: Mesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var old: BaseMaterial3D = mesh.surface_get_material(0)
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("albedo", old.albedo_texture)
	m.set_shader_parameter("relief", old.normal_texture)
	return [mesh, m]

func _stand(scene: Node, model: Array, places: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = model[0]
	mm.instance_count = places.size()
	for i: int in places.size(): mm.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = model[1]
	scene.add_child(node)
