extends GdUnitTestSuite
## Vérifie l'apparence des navires : un modèle par type et par classe, aux couleurs du camp.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func test_every_small_ship_and_every_class_has_its_own_model() -> void:
	var looks: Dictionary[int, bool] = {}
	for faction: int in FACTIONS:
		var type: int = ShipType.of_faction(faction)
		looks[ShipModels.look_of(type, faction)] = true
		looks[ShipModels.look_of(type, faction, ShipClass.SMALL)] = true
	assert_int(looks.size()).is_equal(6)
	assert_int(ShipModels.look_of(ShipType.FRIGATE, Faction.ENGLISH, ShipClass.SMALL)).is_equal(
		ShipModels.Look.AVISO
	)
	# Les grandes classes sont les mêmes pour tous.
	for ship_class: int in ShipClass.CHOICES:
		var shared: Dictionary[int, bool] = {}
		for faction: int in FACTIONS:
			shared[ShipModels.look_of(ShipType.of_faction(faction), faction, ship_class)] = true
		assert_int(shared.size()).is_equal(1)


func test_every_ship_wears_the_colors_of_its_faction() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		if look in ShipModels.CANOES:
			continue
		var hulls: Dictionary[Material, bool] = {}
		var cloths: Dictionary[Material, bool] = {}
		for faction: int in [Faction.ENGLISH] + FACTIONS:
			var model: Node3D = auto_free(ShipModels.create(look, faction))
			for part: MeshInstance3D in _parts(model):
				assert_object(part.material_override).is_not_null()
				if ShipModels.HULLS.has(part.name):
					hulls[part.material_override] = true
				if part.name == &"cloth":
					cloths[part.material_override] = true
		# Une barque de pêche n'a pas de coque peinte : sa voile seule dit son camp.
		if look not in ShipModels.FISHING_BOATS.values():
			assert_int(hulls.size()).is_equal(4)
		assert_int(cloths.size()).is_equal(4)


func test_a_captured_ship_keeps_its_model_under_a_pirate_flag() -> void:
	var ship: ShipNode = _new_ship()
	ship.set_look(ShipType.FRIGATE, Faction.FRENCH, ShipClass.SMALL)
	var drawing: Mesh = _cloth(ship).mesh
	assert_object(_cloth(ship).material_override).is_same(ShipModels.cloth_of(Faction.FRENCH))
	ship.set_look(ShipType.FRIGATE, Faction.PIRATE, ShipClass.SMALL)
	await await_idle_frame()
	assert_object(_cloth(ship).mesh).is_same(drawing)
	assert_object(_cloth(ship).material_override).is_same(ShipModels.cloth_of(Faction.PIRATE))


## Sans zoomer, la hauteur, la largeur et la longueur suffisent à les distinguer.
func test_each_ship_has_its_own_silhouette() -> void:
	var flagships: Array[Vector3] = [
		_size(ShipModels.Look.FRIGATE), _size(ShipModels.Look.GALLEON), _size(ShipModels.Look.BRIG),
	]
	assert_float(flagships[1].y).is_greater(maxf(flagships[0].y, flagships[2].y) * 1.05)
	# Leur largeur se voit avec les canons sortis.
	assert_float(_armed_width(ShipType.GALLEON)).is_greater(
		maxf(_armed_width(ShipType.FRIGATE), _armed_width(ShipType.BRIG)) * 1.3
	)
	assert_float(flagships[2].y).is_greater(flagships[0].y * 1.05)
	var line: Vector3 = _size(ShipModels.Look.SHIP_OF_THE_LINE, ShipClass.SHIP_OF_THE_LINE)
	for look: ShipModels.Look in ShipModels.BIG_SHIPS.values():
		if look != ShipModels.Look.SHIP_OF_THE_LINE:
			assert_float(line.x).is_greater(_size(look, ShipModels.BIG_SHIPS.find_key(look)).x * 1.1)
	# Un petit navire fait environ deux tiers d'une frégate.
	var frigate: Vector3 = _size(ShipModels.Look.FRIGATE, ShipClass.FRIGATE)
	for look: ShipModels.Look in ShipModels.SMALL_SHIPS.values() + [ShipModels.Look.AVISO]:
		assert_float(_size(look, ShipClass.SMALL).x / frigate.x).is_between(0.6, 0.76)


## Voiles, pavillons, marins, lanternes : rien ne manque à aucun navire.
func test_every_ship_has_sails_lanterns_a_crew_and_a_hold() -> void:
	for look: ShipModels.Look in ShipModels.CREW:
		var model: Node3D = auto_free(ShipModels.create(look, Faction.FRENCH))
		assert_object(model.find_child("cloth", true, false)).is_not_null()
		assert_int(ShipModels.places(model, "lantern").size()).is_greater_equal(4)
		assert_int(ShipModels.places(model, "jib").size()).is_equal(3)
		assert_int(ShipModels.places(model, "hold").size()).is_equal(1)
		assert_int(ShipModels.places(model, "explorer").size()).is_equal(1)
		assert_int(ShipModels.CREW[look]).is_greater(4)


func test_only_the_whaler_smokes() -> void:
	for ship_class: int in ShipClass.CHOICES:
		var ship: ShipNode = _new_ship()
		ship.set_look(ShipType.GALLEON, Faction.SPANISH, ship_class)
		assert_int(ship.find_children("*", "CPUParticles3D", true, false).filter(
			func(part: Node) -> bool: return part.scene_file_path == ShipModels.SMOKE.resource_path
		).size()).is_equal(1 if ship_class == ShipClass.WHALER else 0)


func test_the_cargo_stands_on_the_deck_of_every_ship() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SMALL] + ShipClass.CHOICES:
		var ship: ShipNode = _new_ship()
		ship.set_look(ShipType.FRIGATE, Faction.FRENCH, ship_class)
		var deck: ShipDeck = ShipDeck.of(ship._model)
		var place: Vector3 = ship._crates.position / ship._model.scale.x
		assert_float(deck.distance_to(place)).is_less(1.6)


func test_reinforced_sails_are_seen_on_every_ship_and_survive_a_capture() -> void:
	var ship: ShipNode = _new_ship()
	# Une pirogue n'a pas où gréer cette voile : son modèle ne change pas.
	for type: int in [ShipType.FRIGATE, ShipType.GALLEON, ShipType.BRIG]:
		for faction: int in [Faction.FRENCH, Faction.PIRATE]:
			for ship_class: int in [ShipClass.NONE, ShipClass.SMALL, ShipClass.SHIP_OF_THE_LINE]:
				ship.set_look(type, faction, ship_class)
				var jib: MeshInstance3D = ship._fittings.get_node("Jib")
				ship.show_modules([])
				assert_bool(jib.is_visible_in_tree()).is_false()
				ship.show_modules([ShipModule.REINFORCED_SAILS])
				assert_bool(jib.is_visible_in_tree()).is_true()


func _new_ship() -> ShipNode:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	return ship


func _cloth(ship: ShipNode) -> MeshInstance3D:
	return ship._model.find_child("cloth", true, false)


func _parts(model: Node3D) -> Array[Node]:
	return model.find_children("*", "MeshInstance3D", true, false)


func _size(look: ShipModels.Look, ship_class: int = ShipClass.NONE) -> Vector3:
	var model: Node3D = auto_free(ShipModels.create(look, Faction.FRENCH))
	var box := AABB()
	for part: MeshInstance3D in _parts(model):
		box = box.merge(part.mesh.get_aabb())
	return box.size * ShipModels.scale_of(look, ship_class) / ModelScale.SHIP


## Largeur d'un navire amiral, coque et canons compris.
func _armed_width(type: int) -> float:
	var ship := Ship.new()
	ship.type = type
	ship.is_flagship = true
	var balance := Balance.new()
	ship.guns = balance.standard_guns(ship, Faction.FRENCH)
	var look: ShipModels.Look = ShipModels.look_of(type, Faction.FRENCH)
	var model: Node3D = auto_free(ShipModels.create(look, Faction.FRENCH))
	var guns := ShipGuns.create(model)
	guns.show_guns(balance.broadside_of(ship))
	var width: float = _size(look).z
	for mount: ShipGuns.Mount in guns._shown(true) + guns._shown(false):
		width = maxf(width, absf(guns._muzzle(mount).z) * 2.0)
	guns.free()
	return width


func test_the_pirates_fish_in_a_canoe_of_their_own() -> void:
	var looks: Dictionary[int, bool] = {}
	for faction: int in FACTIONS:
		var look: ShipModels.Look = ShipModels.look_of(
			ShipType.of_faction(faction), faction, ShipClass.FISHING_BOAT
		)
		looks[look] = true
		assert_object(Portraits.ship(
			ShipType.of_faction(faction), faction, ShipClass.FISHING_BOAT
		)).is_not_null()
	assert_array(looks.keys()).contains_exactly_in_any_order([
		ShipModels.Look.FISHING_BOAT, ShipModels.Look.PIRAGUA,
	])
