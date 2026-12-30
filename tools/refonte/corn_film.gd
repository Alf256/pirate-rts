extends RefCounted
## Le maïs, joué par le code du jeu : pousse accélérée, puis cueillette et retour.
var node: DepositNode; var cam: MatchCamera; var scene: MatchScene
var crews: Array = []; var seat: Vector2; var has_cut: bool = false; var focus := Vector2.ZERO; var has_moved: bool = false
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
## Seule la pousse est accélérée : la cueillette va à l'allure du jeu, 240 s pour un cycle.
## Une coupe à 32 s mène à la fin du champ.
func share_at(t: float) -> float:
	if t < 7.0: return lerpf(0.05, 0.47, t / 7.0)
	if t < 32.0: return 0.47 + (t - 7.0) / 240.0
	if t < 44.0: return 0.862 + (t - 32.0) / 240.0
	return 0.912 + (t - 44.0) / 240.0
func step(t: float, dt: float) -> void:
	node.field().cycle.share = share_at(t)
	if t >= 32.0 and not has_cut:
		has_cut = true
		node.field().show()
		for x: LabourersNode in crews:
			for h: FieldHand in x._hands:
				if h.is_reaping() and not h._field.is_wheat: h._place = h._field.at(h._field.halves[h._rank].stand)
	node._process(dt)
	for n: LabourersNode in crews: n._process(dt)
	if node.wheat() != null: node.wheat().field().plants._process(dt)
	var k: float = smoothstep(6.0, 10.0, t) - smoothstep(41.0, 46.0, t)
	var pair: Array = []
	for x: LabourersNode in crews:
		for h: FieldHand in x._hands:
			if not h._field.is_wheat and h._rank < 2: pair.append(h)
	pair.sort_custom(func(p: FieldHand, q: FieldHand) -> bool: return p._rank < q._rank)
	var on: Vector2 = (pair[0] as FieldHand).place().lerp((pair[1] as FieldHand).place(), smoothstep(19.0, 21.5, t))
	focus = on if t >= 32.0 and not has_moved or focus == Vector2.ZERO else focus.lerp(on, 1.0 - exp(-2.0 * dt))
	has_moved = t >= 32.0
	var seat: Vector2 = self.seat.lerp(focus, k)
	var f: Vector3 = -cam.global_basis.z
	var h: float = maxf(scene._map_display.surface_height(seat), 0.0)
	cam.look_at_map(seat + Vector2(f.x, f.z) * h / -f.y); cam.size = lerpf(9.6, 3.9, k); cam._wanted_size = cam.size
