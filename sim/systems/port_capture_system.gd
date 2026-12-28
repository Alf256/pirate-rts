class_name PortCaptureSystem
extends GameSystem
## Des soldats restés assez longtemps à côté d'un port ennemi le prennent, avec son
## stock et ses bâtiments encore debout. D'autres soldats tout proches arrêtent le
## compte ; s'ils partent tous, il repart de zéro. Des guerriers perroquet sans autres soldats
## doivent être plusieurs, et y mettent plus de temps.

## Envoyé à tous : chacun voit le port changer de couleur.
const CAPTURED: StringName = &"port_captured"
## Envoyé au joueur dont les soldats arrivent alors que sa limite est atteinte.
const REFUSED: StringName = &"capture_refused"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	if state.soldiers.is_empty():
		for port: Port in state.ports.values():
			port.end_capture()
		return
	for port: Port in state.ports.values():
		_watch(state, port, delta)


func _watch(state: Match, port: Port, delta: float) -> void:
	var besiegers: Array[Soldiers] = []
	var camps: Dictionary[int, bool] = {}
	for unit: Soldiers in state.soldiers.values():
		if unit.is_aboard() or not SoldiersWeapon.can_fight(unit.weapon):
			continue
		var distance: float = unit.position.distance_to(port.position)
		if distance <= state.balance.port_guard_range:
			camps[unit.owner_id] = true
		if unit.owner_id != port.owner_id and distance <= state.balance.port_capture_range:
			besiegers.append(unit)
		elif unit.refused_port_id == port.id:
			unit.refused_port_id = 0
	if not can_take(state.balance, besiegers):
		port.end_capture()
		return
	if not besiegers.any(func(unit: Soldiers) -> bool: return unit.owner_id == port.capturer_id):
		port.end_capture()
	if besiegers.is_empty() or camps.size() > 1:
		return
	var player_id: int = besiegers[0].owner_id
	if FoundingSystem.is_limit_reached(state, player_id):
		port.end_capture()
		_refuse(state, port, besiegers)
		return
	if port.capturer_id == 0:
		port.capturer_id = player_id
		port.capture_time_left = (
			state.balance.port_capture_time / state.balance.skill_factor(player_id, &"capture_speed")
			* (state.balance.warriors_capture_slowdown if _are_warriors(besiegers) else 1.0)
		)
		if state.time - port.capture_alert_time >= state.balance.alert_delay:
			port.capture_alert_time = state.time
			state.emit_event(MatchEvent.create(LandCombatSystem.ALERT, {
				"kind": LandCombatSystem.Kind.PORT, "position": port.position,
				"port_name": port.port_name,
			}), [port.owner_id])
	port.capture_time_left -= delta
	if port.capture_time_left <= TIME_MARGIN:
		var loser_id: int = port.owner_id
		state.transfer_port(port, player_id)
		state.emit_event(MatchEvent.create(CAPTURED, {
			"port_id": port.id, "position": port.position,
			"from_id": loser_id, "to_id": player_id,
		}))


## Vrai si ces unités, toutes autour du port, sont de quoi le prendre. La fiche s'en sert aussi.
static func can_take(balance: Balance, besiegers: Array[Soldiers]) -> bool:
	return not _are_warriors(besiegers) or besiegers.size() >= balance.warriors_to_capture


static func _are_warriors(units: Array[Soldiers]) -> bool:
	return not units.is_empty() and units.all(
		func(unit: Soldiers) -> bool: return unit.weapon == SoldiersWeapon.WAR_CLUB
	)


## Une fois par arrivée.
func _refuse(state: Match, port: Port, besiegers: Array[Soldiers]) -> void:
	var is_told: bool = besiegers.any(
		func(unit: Soldiers) -> bool: return unit.refused_port_id == port.id
	)
	for unit: Soldiers in besiegers:
		unit.refused_port_id = port.id
	if is_told:
		return
	var player_id: int = besiegers[0].owner_id
	state.emit_event(MatchEvent.create(REFUSED, {
		"reason": "Limite de %d ports atteinte : marque des points pour prendre celui-ci" % (
			state.players[player_id].max_ports
		),
	}), [player_id])
