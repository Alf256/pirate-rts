extends RefCounted
## Champ de la ferme et blé, chaque style à son tour.
var _parts: Array = []
var _new: Array = []
func apply(_scene: MatchScene) -> void: pass
func variants() -> Array: return range(0, 5)
func _plant(old: MeshInstance3D, path: String, reaped: float) -> void:
	old.visible = false
	var m: MeshInstance3D = (load(path) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://assets/essai/field_plants.gdshader")
	m.material_override = paint
	old.get_parent().add_child(m)
	m.transform = old.transform
	m.set_instance_shader_parameter(&"reaped", reaped)
	_new.append(m)
func show(scene: MatchScene, n: int) -> void:
	if _parts.is_empty():
		for d: Node in scene.find_children("*", "", true, false):
			if d is DepositNode and d._goods == Goods.FOOD and d._state == DepositNode.OPENED and d._wheat != null:
				_parts = [d._plants, d._wheat._plants]
				print("rror champ ", d._layout, d.reaped())
	for m: Node in _new: m.queue_free()
	_new.clear()
	for p: MeshInstance3D in _parts: p.visible = n == 0
	if n == 0: return
	_plant(_parts[0], "res://assets/essai/f%d.glb" % n, 0.3)
	_plant(_parts[1], "res://assets/essai/w%d.glb" % n, 0.3)
