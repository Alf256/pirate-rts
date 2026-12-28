extends GdUnitTestSuite
## Des personnages fluides : ni leur place ni leur pose ne sautent d'une image à l'autre.

const FRAME: float = 1.0 / 60.0
## Au plus, ce que change une part de pose en une image.
const MOST: float = 0.12


## L'hôte envoie 20 vues par seconde, pas toujours à l'heure.
func test_a_steady_march_has_a_steady_speed() -> void:
	var glide := Glide.new(Vector3.ZERO, 0.0, SoldiersNode.PULL)
	var next_view: float = 0.0
	var target := Vector3.ZERO
	var slowest: float = INF
	var fastest: float = 0.0
	for frame: int in 240:
		var time: float = frame * FRAME
		if time >= next_view:
			target = Vector3(5.0 * time, 0.0, 0.0)
			next_view += 0.05 + (0.015 if frame % 2 == 0 else -0.015)
		var before: Vector3 = glide.place
		glide.follow(target, 0.0, FRAME)
		if time > 1.0:
			var speed: float = glide.place.distance_to(before) / FRAME
			slowest = minf(slowest, speed)
			fastest = maxf(fastest, speed)
	assert_float(slowest).is_greater(4.5)
	assert_float(fastest).is_less(5.5)


func test_starts_stops_and_turns_are_gradual_and_never_overshoot() -> void:
	var glide := Glide.new(Vector3.ZERO, 0.0, 10.0)
	var speed: float = 0.0
	var spin: float = 0.0
	for frame: int in 240:
		# Il part, puis la cible s'arrête.
		var target := Vector3(minf(5.0 * frame * FRAME, 10.0), 0.0, 0.0)
		var place: Vector3 = glide.place
		var yaw: float = glide.yaw
		glide.follow(target, 3.0, FRAME)
		var new_speed: float = (glide.place.x - place.x) / FRAME
		var new_spin: float = angle_difference(yaw, glide.yaw) / FRAME
		assert_float(absf(new_speed - speed)).is_less(1.0)
		assert_float(absf(new_spin - spin)).is_less(5.0)
		assert_float(glide.place.x).is_less_equal(10.001)
		speed = new_speed
		spin = new_spin
	assert_float(glide.place.x).is_equal_approx(10.0, 0.01)
	assert_float(glide.yaw).is_equal_approx(3.0, 0.01)


## Le pied posé recule d'autant que le corps avance : `Gait` et le shader ont les mêmes chiffres.
func test_a_planted_foot_does_not_slide() -> void:
	var source: String = FileAccess.get_file_as_string("res://assets/models/people_gait.gdshaderinc")
	for title: String in ["PLANTED", "REACH"]:
		var line := RegEx.create_from_string("const vec2 %s = vec2\\(([\\d.]+), ([\\d.]+)\\)" % title)
		var found: RegExMatch = line.search(source)
		var expected: Vector2 = Gait.PLANTED if title == "PLANTED" else Gait.REACH
		assert_vector(Vector2(found.get_string(1).to_float(), found.get_string(2).to_float())).is_equal(expected)
	for speed: float in [0.4, 1.0, 2.0, 5.0]:
		var leg: float = Gait.SOLDIER_LEG * ModelScale.SOLDIER
		var gait: Gait = Gait.of_soldiers()
		var turned: float = 0.0
		for frame: int in 120:
			turned = gait.advance(speed * FRAME, FRAME)
		var run: float = maxf(gait.walk - 1.0, 0.0)
		var reach: float = lerpf(Gait.REACH.x, Gait.REACH.y, run) * minf(gait.walk, 1.0) * leg
		var back: float = 2.0 * reach / lerpf(Gait.PLANTED.x, Gait.PLANTED.y, run) * turned / TAU
		assert_bool(gait.walk > 1.0).is_equal(speed > 2.0)
		assert_float(back).override_failure_message(
			"à %.2f par seconde, le pied glisse : %.4f pour %.4f" % [speed, back, speed * FRAME]
		).is_equal_approx(speed * FRAME, speed * FRAME * 0.1)


func test_labourers_change_gesture_with_their_arms_down() -> void:
	var node: LabourersNode = auto_free(WorksiteDisplay.WORKERS_SCENE.instantiate())
	add_child(node)
	node.set_process(false)
	node.set_faction(Faction.FRENCH)
	var figures: Array[Node] = node.get_node("Figures").find_children("*", "MeshInstance3D", true, false)
	var before: Array = []
	for frame: int in 900:
		match frame:
			0: node.show_wait(Vector3.ZERO)
			60: node.show_work(Vector3(2, 0, 0), Vector2.DOWN, Goods.WOOD)
			300: node.show_work(Vector3(2, 0, 0), Vector2.DOWN, Goods.STONE)
			450: node.show_work(Vector3(-1, 0, 0), Vector2.UP)
			700: node.show_wait(Vector3(3, 0, 0))
		node._process(FRAME)
		before = _check_no_jump(figures, before, [&"work"], &"task", &"work")
	assert_float(before[0][&"work"]).is_equal(0.0)


## Une salve de plus ou une autre arme au milieu du tir.
func test_soldiers_never_snap_into_a_pose() -> void:
	for faction: int in [Faction.FRENCH, Faction.PIRATE]:
		var node: SoldiersNode = auto_free(SoldiersDisplay.SOLDIERS_SCENE.instantiate())
		add_child(node)
		node.set_process(false)
		node.set_unit(faction, SoldiersWeapon.MUSKET)
		var figures: Array[Node] = node._group.find_children("*", "MeshInstance3D", true, false)
		var before: Array = []
		for frame: int in 600:
			match frame:
				120: node.fire(Vector2.DOWN)
				170: node.fire(Vector2.LEFT)
				190: node.show_weapon(SoldiersNode.Weapon.BLADE)
				260: node.fire(Vector2.UP)
				300: node.show_count(3)
			# Cinq unités par seconde, comme sur la carte.
			node.show_place(Vector3(clampf((frame - 30) * FRAME * 5.0, 0.0, 5.0), 0, 0))
			node._process(FRAME)
			before = _check_no_jump(figures, before, [&"aim", &"walk", &"fall"], &"stance", &"aim")


func test_sailors_change_task_with_their_arms_down() -> void:
	seed(3)
	var crew: ShipCrew = ShipCrew.board(_ship(), Faction.FRENCH, 8)
	crew.set_process(false)
	var before: Dictionary = {}
	for frame: int in 1800:
		if frame == 600:
			crew.show_duty(ShipCrew.Duty.FIGHT)
		crew.advance(FRAME)
		for sailor: ShipCrew.Sailor in crew.sailors():
			var last: Array = before.get(sailor, [sailor.work, sailor.shown, sailor.glide.place])
			assert_float(absf(sailor.work - last[0])).is_less(MOST)
			if sailor.shown != last[1]:
				assert_float(sailor.work).is_equal(0.0)
			assert_float(sailor.glide.place.distance_to(last[2])).is_less(0.1)
			before[sailor] = [sailor.work, sailor.shown, sailor.glide.place]


func test_two_labourers_never_move_together() -> void:
	for index: int in LabourersNode.TEAM - 1:
		var gaps: Array[float] = []
		for time: float in [0.0, 5.0]:
			gaps.append(LabourersNode.beat(time, index + 1) - LabourersNode.beat(time, index))
		assert_float(absf(gaps[1] - gaps[0])).is_greater(0.1)


## Rend les poses du moment, pour la prochaine image. `switch` ne change que si `raised` est à 0.
func _check_no_jump(
	figures: Array[Node], before: Array, poses: Array[StringName], switch: StringName, raised: StringName
) -> Array:
	var now: Array = []
	for index: int in figures.size():
		var figure: MeshInstance3D = figures[index]
		var pose: Dictionary = {}
		for title: StringName in poses + ([switch] as Array[StringName]):
			var value: Variant = figure.get_instance_shader_parameter(title)
			pose[title] = 0 if value == null else value
		now.append(pose)
		if before.is_empty():
			continue
		for title: StringName in poses:
			assert_float(absf(pose[title] - before[index][title])).override_failure_message(
				"%s saute de %.2f à %.2f" % [title, before[index][title], pose[title]]
			).is_less(MOST)
		if pose[switch] != before[index][switch]:
			assert_float(before[index][raised]).is_less(MOST)
	return now


func _ship() -> Node3D:
	var model: Node3D = auto_free(ShipModels.create(ShipModels.Look.FRIGATE, Faction.FRENCH))
	add_child(model)
	return model
