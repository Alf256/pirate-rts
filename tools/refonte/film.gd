extends SceneTree
## Args : port, dx, dy, taille, fichier, heure(0..1 part de nuit approx en s), after.gd optionnel
var a: PackedStringArray
var _hook: RefCounted
const FPS: float = 20.0

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	a = OS.get_cmdline_user_args()
	var map: SeaMap = CaribbeanMap.create()
	var ports: PackedVector2Array = map.all_ports()
	var at: Vector2 = ports[int(a[0])]
	var out: Vector2 = map.seaward(at).normalized()
	print("port ", at, " sea ", out)
	var sim := Simulation.new(MatchConfig.create([Faction.FRENCH, Faction.PIRATE] as Array[int],
		[at + out * 60.0, map.start_positions[2]] as Array[Vector2], 100000, map,
		[at, map.start_ports[2]] as Array[Vector2]))
	var st: Match = sim._state
	st.time = float(a[5])
	st.dice.seed = 4
	var port: Port = null
	for p: Port in st.ports.values():
		if p.owner_id == 1: port = p
	if port == null: port = st.add_port(1, at)
	port.level = 5
	for d: Deposit in map.deposits:
		if d.position.distance_to(at) < 90.0: print("dep ", d.goods, " ", d.position - at)
	for g: int in port.harvestable:
		if g != Goods.WOOD and not port.opened.has(g): port.opened.append(g)
		port.opened_levels[g] = 4
	port.mill_level = 4
	port.bakery_level = 4
	for b: int in [Building.WAREHOUSE, Building.SHIPYARD, Building.TOWER, Building.LIGHTHOUSE, Building.DISTILLERY, Building.CLOTH_WORKSHOP]:
		var place: Variant = TestMaps.free_place(st.balance, map, st.felled if "felled" in st else {}, at, port.building_places, b)
		if place != null:
			port.add_building(b, place)
			port.building_levels[-1] = 4
			print("bat ", b, " ", (place as Vector2) - at)
	for s: Ship in st.ships.values():
		if s.owner_id == 1: s.position = at + out * 400.0
	st.storms.clear()
	st.sky_seed = 3
	var right := Vector2(0.7071, -0.7071)
	var down := Vector2(0.7071, 0.7071)
	var way: Vector2 = (right * 1.0 - down * 0.75).normalized()
	for f: Array in [[ShipClass.SHIP_OF_THE_LINE, -40.0, 4.0], [ShipClass.FRIGATE, -57.0, 40.0], [ShipClass.GALLEON, -52.0, -34.0], [ShipClass.SMALL, -31.0, 50.0]]:
		var s: Ship = st.add_ship(1, at + right * (f[1] as float) + down * (f[2] as float) - way * 24.0, way.angle(), f[0])
		s.has_destination = true
		s.destination = s.position + way * 200.0
	print("avant scene ", Time.get_ticks_msec())
	var client := MatchClient.new()
	root.add_child(client)
	var scene: MatchScene = TestMatchScene.create()
	scene.setup(client, map)
	root.add_child(scene)
	if a.size() > 6 and a[6] != "":
		_hook = load(a[6]).new()
		_hook.call("apply", scene)
	var hud: bool = false
	(scene.get_node("Interface") as CanvasLayer).visible = hud
	var moving: Array = st.ships.values().filter(func(s: Ship) -> bool: return s.owner_id == 1 and s.has_destination)
	var starts: Array = moving.map(func(s: Ship) -> Vector2: return s.position)
	var cam: MatchCamera = scene.get_node("MatchCamera")
	var frames: int = 12
	for i: int in frames:
		for k: int in moving.size():
			moving[k].position = (starts[k] as Vector2) + way * 2.2 * i
			moving[k].heading = way.angle()
		for e: MatchEvent in _advance(sim):
			client.event_received.emit(e)
		client.view_received.emit(PlayerView.capture(st, 1))
		cam.look_at_map(at + Vector2(float(a[1]), float(a[2])))
		cam.size = float(a[3]); cam._wanted_size = cam.size
		RenderingServer.render_loop_enabled = i < 2 or i > frames - 4
		await process_frame
		print("f ", i, " ", Time.get_ticks_msec())
	for l: Node in scene.find_children("*", "Label3D", true, false): (l as Label3D).visible = false
	# Film : a[4] = dossier, a[7] = première image, a[8] = dernière, a[9] = une image sur combien.
	var first: int = int(a[7]); var last: int = int(a[8]); var skip: int = int(a[9]) if a.size() > 9 else 1
	DirAccess.make_dir_recursive_absolute(a[4])
	var dt: float = 1.0 / FPS
	_hook.call("begin", scene, cam)
	for i: int in last + 1:
		var is_shown: bool = i >= first and (i - first) % skip == 0
		RenderingServer.render_loop_enabled = is_shown or (skip == 1 and i >= first - 2)
		_hook.call("step", i * dt, dt)
		if is_shown or RenderingServer.render_loop_enabled: await process_frame
		if is_shown:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(a[4] + "/%04d.jpg" % i, 0.93)
	print("ok film")
	quit()

func _advance(sim: Simulation) -> Array:
	sim._state.storms.clear()
	sim.advance(0.7)
	return []
