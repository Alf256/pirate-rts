extends RefCounted
## Le maïs, joué par le code du jeu : pousse accélérée, puis cueillette et retour.
var node: DepositNode; var cam: MatchCamera; var scene: MatchScene
var crews: Array = []; var seat: Vector2
func apply(_s: MatchScene) -> void: pass
func begin(s: MatchScene, c: MatchCamera) -> void:
	scene = s; cam = c
	for d: Node in s.find_children("*", "", true, false):
		if d is DepositNode and d._goods == Goods.FOOD and d._state == DepositNode.OPENED: node = d
	node.set_process(false); node._is_followed = true
	for n: Node in node.find_children("*", "", true, false):
		if n is LabourersNode: crews.append(n); n.set_process(false)
	print("ok equipes ", crews.size(), " mains ", crews.map(func(x: LabourersNode) -> int: return x._meshes.size()), " porte ", node.field().door() - node.field().center, " chemin ", node.field().path != null, " tour ", node.field().turn)
	seat = node.field().center.lerp(node.field().door(), 0.12)
func share_at(t: float) -> float:
	if t < 8.0: return lerpf(0.10, 0.655, t / 8.0)
	if t < 33.0: return lerpf(0.655, 0.93, (t - 8.0) / 25.0)
	if t < 40.0: return lerpf(0.93, 0.999, (t - 33.0) / 7.0)
	return (t - 40.0) / 30.0
func step(t: float, dt: float) -> void:
	node.field().cycle.share = share_at(t)
	node._process(dt)
	for n: LabourersNode in crews: n._process(dt)
	if node.wheat() != null: node.wheat().field().plants._process(dt)
	var k: float = smoothstep(7.0, 12.0, t) - smoothstep(33.0, 36.0, t)
	var f: Vector3 = -cam.global_basis.z
	var h: float = maxf(scene._map_display.surface_height(seat), 0.0)
	cam.look_at_map(seat + Vector2(f.x, f.z) * h / -f.y); cam.size = lerpf(9.6, 7.0, k); cam._wanted_size = cam.size
