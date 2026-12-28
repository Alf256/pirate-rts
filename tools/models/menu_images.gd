extends SceneTree
## Images des bâtiments dans les menus : `assets/hud/actions/*_<camp>.png`, faites avec les modèles du jeu.
## Depuis la racine du dépôt, là où un écran est disponible :
## `scripts/godot.sh --rendering-method gl_compatibility -s tools/models/menu_images.gd -- french`

const SIZE := 128
## Rendue en grand, puis réduite.
const RENDER := 1024
const MARGIN := 0.02
## Les ailes du port sont en tronçons : celui que montre leur image.
const PIECES: Dictionary[int, String] = {
	Building.WAREHOUSE: "body_long",
	Building.SHIPYARD: "body_ways",
}
## Part de l'image gardée, depuis son coin en haut à gauche : la cale descend trop loin dans l'eau.
const KEPT: Dictionary[int, Vector2] = {Building.SHIPYARD: Vector2(0.5, 0.45)}
const NAMES: Dictionary[int, String] = {
	Building.WAREHOUSE: "warehouse", Building.SHIPYARD: "shipyard", Building.FORT: "fort", Building.TOWER: "tower",
	Building.DISTILLERY: "distillery", Building.CLOTH_WORKSHOP: "cloth_workshop", Building.POWDER_MILL: "powder_mill",
	Building.SAWMILL: "sawmill", Building.TRADING_POST: "trading_post", Building.LIGHTHOUSE: "lighthouse",
	Building.FISHING_HUT: "fishing_hut",
	Building.FUR_HOUSE: "fur_house", Building.ROYAL_ARSENAL: "royal_arsenal",
	Building.MISSION: "mission", Building.MINT: "mint", Building.TAVERN: "tavern",
	Building.WRECKERS_LIGHT: "wreckers_light",
}


func _init() -> void:
	_draw_all.call_deferred()


func _draw_all() -> void:
	var camp: String = OS.get_cmdline_user_args()[0]
	var faction: int = {"french": Faction.FRENCH, "spanish": Faction.SPANISH, "pirate": Faction.PIRATE}[camp]
	var studio := SubViewport.new()
	studio.size = Vector2i(RENDER, RENDER)
	studio.transparent_bg = true
	studio.own_world_3d = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	# La lumière et la vue d'une partie.
	var game: Node = load("res://game/match_scene.tscn").instantiate()
	for part: String in ["Environment", "Sun"]:
		studio.add_child(game.get_node(part).duplicate())
	game.free()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 2000.0
	studio.add_child(camera)
	# Les premières images d'une vue sortent vides.
	for i: int in 10:
		await process_frame
	for building: int in NAMES:
		if not FactionModels.BUILDINGS[building].has(faction):
			continue
		# Les Pirates n'ont que celui des naufrageurs.
		if building == Building.LIGHTHOUSE and faction == Faction.PIRATE:
			continue
		var model: Node3D = FactionModels.create(FactionModels.building_scene(building, faction))
		PortCannon.mount(model)
		if PIECES.has(building):
			for part: Node in model.get_child(0).get_children():
				(part as Node3D).visible = part.name == PIECES[building]
		await _shoot(studio, camera, model, "%s_%s" % [NAMES[building], camp], KEPT.get(building, Vector2.ONE))
	await _shoot(
		studio, camera, FactionModels.create(load("res://assets/models/farmhouse_%s_5.glb" % camp)), "house_%s" % camp
	)
	var extensions: Dictionary[String, PackedScene] = {
		"mill": FarmhouseModels.mill_scene(faction, 3),
		"bakery": FarmhouseModels.bakery_scene(3),
		"school": FarmhouseModels.school_scene(3),
		"carpentry": FarmhouseModels.carpentry_scene(3),
		"runners": FarmhouseModels.runners_scene(4),
		"indigo_works": FarmhouseModels.indigo_scene(4),
		"water_saw": FarmhouseModels.water_saw_scene(faction, 5),
		"nursery": FarmhouseModels.nursery_scene(faction, 3),
		"granary": ReserveModels.scene(faction, Goods.FOOD),
		"reserve": ReserveModels.scene(faction, Goods.WOOD),
	}
	if faction == Faction.FRENCH:
		extensions["farm"] = FarmhouseModels.FRENCH_FARMS[4]
	for title: String in extensions:
		var model: Node3D = FactionModels.create(extensions[title])
		TownLife.animate(model, faction, 1.0)
		await _shoot(studio, camera, model, "%s_%s" % [title, camp])
	quit()


func _shoot(studio: SubViewport, camera: Camera3D, model: Node3D, file: String, kept: Vector2 = Vector2.ONE) -> void:
	studio.add_child(model)
	var box := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			var bounds: AABB = part.global_transform * part.get_aabb()
			box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
	camera.size = box.size.length() * 1.1
	camera.look_at_from_position(box.get_center() + MatchCamera.OFFSET, box.get_center())
	for i: int in 3:
		await process_frame
	var image: Image = studio.get_texture().get_image()
	var used: Rect2i = image.get_used_rect()
	used.size = Vector2i(Vector2(used.size) * kept)
	var side: int = ceili(maxi(used.size.x, used.size.y) * (1.0 + MARGIN * 2.0))
	var square := Image.create_empty(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
	square.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	square.save_png("res://assets/hud/actions/%s.png" % file)
	model.free()
