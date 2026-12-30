extends "/home/user/scratch/stage.gd"
## Les huit bêtes devant le camp, avec leur place à l'écran.
func apply(_s: MatchScene) -> void: pass
func begin(s: MatchScene, c: MatchCamera) -> void:
	scene = s; cam = c; origin = s._map.all_ports()[15] + Vector2(41.4, 18.1)
	for h: Node in s.find_children("*", "", true, false):
		if h is Herd: h.visible = false
	for i: int in s._map.forest().near(at(-3.0, 12.5), 7.0): s._map_display._remove_tree(i, false)
	Actor.new(s, Faction.FRENCH, 0, at(-3.2, 11.0)).show(0.05)
	for k: Array in [["boar", 0.6, 0.45, 0.45, -6.8, 9.6, 0.5], ["boar", 0.38, 0.45, 0.45, -6.0, 10.4, 0.1], ["cow", 0.55, 0.85, 0.8, -4.0, 8.9, 0.6], ["goat", 0.58, 0.5, 0.35, -1.5, 9.4, 0.4], ["goat", 0.45, 0.5, 0.35, -0.8, 10.0, 2.5], ["deer", 0.58, 0.75, 0.35, 0.9, 9.3, 0.4], ["agouti", 0.9, 0.12, 0.1, -6.9, 13.2, 0.5], ["agouti", 0.8, 0.12, 0.1, -6.3, 13.9, -0.3], ["iguana", 0.8, 0.1, 0.2, -4.4, 13.4, 0.7], ["flamingo", 0.62, 0.7, 0.2, -1.6, 13.4, 0.3], ["flamingo", 0.56, 0.7, 0.2, -1.0, 13.0, 2.7], ["fowl", 0.85, 0.12, 0.1, 0.7, 13.0, 0.4], ["fowl", 0.8, 0.12, 0.1, 1.2, 13.5, 2.0], ["fowl", 0.8, 0.12, 0.1, 0.5, 13.8, -0.5]]:
		beast(k[0], k[1], k[2], k[3], 0.2, at(k[4], k[5]), k[6]).show(self, 0.0)
func step(_t: float, _dt: float) -> void: look(at(-2.9, 11.4), 6.0)
