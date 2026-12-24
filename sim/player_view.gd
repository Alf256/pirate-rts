class_name PlayerView
extends RefCounted
## Ce qu'un joueur a le droit de voir, copié de l'état de l'hôte.

var player_id: int
var time: float
var target_score: int
var players: Dictionary[int, Player] = {}
var ships: Dictionary[int, Ship] = {}
var ports: Dictionary[int, Port] = {}


static func capture(state: Match, p_player_id: int) -> PlayerView:
	var view := PlayerView.new()
	view.player_id = p_player_id
	view.time = state.time
	view.target_score = state.target_score
	for player: Player in state.players.values():
		view.players[player.id] = Player.from_dict(player.to_dict())
	for ship: Ship in state.ships.values():
		if FogOfWar.sees_ship(state, p_player_id, ship):
			view.ships[ship.id] = Ship.from_dict(ship.to_dict(ship.owner_id == p_player_id))
	for port: Port in state.ports.values():
		view.ports[port.id] = Port.from_dict(port.to_dict(port.owner_id == p_player_id))
	return view


func to_dict() -> Dictionary:
	var players_data: Array[Dictionary] = []
	for player: Player in players.values():
		players_data.append(player.to_dict())
	var ships_data: Array[Dictionary] = []
	for ship: Ship in ships.values():
		ships_data.append(ship.to_dict(ship.owner_id == player_id))
	var ports_data: Array[Dictionary] = []
	for port: Port in ports.values():
		ports_data.append(port.to_dict(port.owner_id == player_id))
	return {
		"player_id": player_id,
		"time": time,
		"target_score": target_score,
		"players": players_data,
		"ships": ships_data,
		"ports": ports_data,
	}


static func from_dict(data: Dictionary) -> PlayerView:
	var view := PlayerView.new()
	view.player_id = data["player_id"]
	view.time = data["time"]
	view.target_score = data["target_score"]
	for player_data: Dictionary in data["players"]:
		var player: Player = Player.from_dict(player_data)
		view.players[player.id] = player
	for ship_data: Dictionary in data["ships"]:
		var ship: Ship = Ship.from_dict(ship_data)
		view.ships[ship.id] = ship
	for port_data: Dictionary in data["ports"]:
		var port: Port = Port.from_dict(port_data)
		view.ports[port.id] = port
	return view


func own_ships() -> Array[Ship]:
	var own: Array[Ship] = []
	for ship: Ship in ships.values():
		if ship.owner_id == player_id:
			own.append(ship)
	return own


func own_ports() -> Array[Port]:
	var own: Array[Port] = []
	for port: Port in ports.values():
		if port.owner_id == player_id:
			own.append(port)
	return own
