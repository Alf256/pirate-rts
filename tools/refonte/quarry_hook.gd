extends RefCounted
## Remplace la carrière la plus proche par chaque style.
var _body: Node3D
var _first: Node3D
var _new: Node3D
func apply(scene: MatchScene) -> void: pass
func variants() -> Array: return range(0, 5)
func show(scene: MatchScene, n: int) -> void:
	if _body == null:
		for d: Node in scene.find_children("*", "", true, false):
			if d is DepositNode and d._goods == Goods.STONE and d._state == DepositNode.OPENED:
				_body = d.get_node("Body")
				_first = _body.get_child(_body.get_child_count() - 1)
		print("rror carriere ", _body, _first)
	if _new != null: _new.free()
	_new = null
	for c: Node3D in _body.get_children(): c.visible = n == 0
	if n == 0: return
	_new = (load("res://assets/essai/q%d.glb" % n) as PackedScene).instantiate()
	_new.position.y = 0.0
	_body.add_child(_new)
