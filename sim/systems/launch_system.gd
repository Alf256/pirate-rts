class_name LaunchSystem
extends GameSystem
## Un navire neuf glisse de sa cale à la mer. Jusque-là, il n'obéit pas et rien ne le touche.

const PLACES_AROUND: int = 8
## De la cale à la place du navire, pour qu'il ne reste pas devant elle.
const LAUNCH_DISTANCE: float = 20.0


static func launch(state: Match, port: Port, ship_class: int) -> Ship:
	var slipway: Slipway = Slipway.of(
		state.map, port, port.taken_places(state.worksites_of(port))
	)
	var launching := Launching.new()
	launching.from = slipway.place
	launching.heading = slipway.heading
	launching.height = slipway.height
	launching.to = _free_place(state, slipway)
	launching.through = slipway.place + slipway.forward() * (
		slipway.place.distance_to(launching.to) / 2.0
	)
	var ship: Ship = state.add_ship(port.owner_id, launching.from, launching.heading, ship_class)
	ship.launching = launching
	# Les mousses de l'école de la colonie ont déjà navigué.
	ship.gain_experience(state.balance, state.balance.school_experience_at(port.school_level()))
	# Il sort du chantier sans canon ni munition : au joueur de l'armer.
	ship.guns.clear()
	ship.shots.clear()
	ship.powder = 0
	return ship


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.launching == null:
			continue
		ship.launching.share = minf(
			ship.launching.share + delta / state.balance.ship_launch_time, 1.0
		)
		ship.position = ship.launching.place()
		ship.heading = ship.launching.course()
		# La marge absorbe les arrondis du compte.
		if ship.launching.share > 0.9999:
			ship.position = ship.launching.to
			ship.launching = null


## En mer devant la cale, à côté des navires déjà là s'il reste une place libre.
static func _free_place(state: Match, slipway: Slipway) -> Vector2:
	var front: Vector2 = state.navigation.nearest_navigable(
		slipway.place + slipway.forward() * LAUNCH_DISTANCE
	)
	if _is_free(state, front):
		return front
	for ring: int in [1, 2]:
		for index: int in PLACES_AROUND:
			var offset := Vector2.from_angle(slipway.heading + TAU * index / PLACES_AROUND)
			var place: Vector2 = front + offset * ring * state.balance.formation_spacing
			if state.navigation.is_clear(front, place) and _is_free(state, place):
				return place
	return front


static func _is_free(state: Match, place: Vector2) -> bool:
	for ship: Ship in state.ships.values():
		var taken: Vector2 = ship.position if ship.launching == null else ship.launching.to
		if taken.distance_to(place) < state.balance.formation_spacing * 0.9:
			return false
	return true
