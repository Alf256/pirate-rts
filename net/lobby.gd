class_name Lobby
extends RefCounted
## Salon : qui est là, quelle civilisation chacun a choisie, score à atteindre,
## partie d'essai ou non. Un adversaire joué par l'ordinateur y tient une place, sous un
## numéro négatif.
## L'hôte détient l'original et envoie une copie aux autres à chaque changement.

const MAX_PLAYERS: int = 3
const FACTIONS: Array[int] = [
	Faction.FRENCH, Faction.SPANISH, Faction.PIRATE, Faction.ISLANDER,
]
## Les camps que l'ordinateur sait jouer. Il ne sait ni dresser ni répartir des ouistitis.
const COMPUTER_FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const NO_FACTION: int = -1
const MIN_TARGET_SCORE: int = 50
const MAX_TARGET_SCORE: int = 10000

var target_score: int = Balance.new().target_score
## Attentes divisées et réserves pleines : voir `Balance.trial`.
var is_trial: bool = false
## Civilisation de chaque connexion, dans l'ordre d'arrivée. L'hôte est le 1.
var factions: Dictionary[int, int] = {}


func is_full() -> bool:
	return factions.size() >= MAX_PLAYERS


func add_peer(peer_id: int) -> void:
	factions[peer_id] = NO_FACTION


func remove_peer(peer_id: int) -> void:
	factions.erase(peer_id)


static func is_computer(peer_id: int) -> bool:
	return peer_id < 0


## Ajoute un adversaire de l'ordinateur dans ce camp, ou l'enlève.
func toggle_computer(faction: int) -> void:
	if not can_toggle_computer(faction):
		return
	var peer: Variant = factions.find_key(faction)
	if peer != null:
		factions.erase(peer)
	else:
		factions[mini(factions.keys().min(), 0) - 1] = faction


func has_computers() -> bool:
	return factions.keys().any(is_computer)


## Avec : un premier adversaire prend un camp libre. Sans : ils partent tous.
func set_computers(are_wanted: bool) -> void:
	if are_wanted == has_computers():
		return
	for index: int in range(COMPUTER_FACTIONS.size() - 1, -1, -1):
		if are_wanted:
			toggle_computer(COMPUTER_FACTIONS[index])
			if has_computers():
				return
		elif has_computer(COMPUTER_FACTIONS[index]):
			toggle_computer(COMPUTER_FACTIONS[index])


func has_computer(faction: int) -> bool:
	var peer: Variant = factions.find_key(faction)
	return peer != null and is_computer(peer)


func can_toggle_computer(faction: int) -> bool:
	if faction not in COMPUTER_FACTIONS:
		return false
	var peer: Variant = factions.find_key(faction)
	return has_computer(faction) or (peer == null and not is_full())


func can_choose(peer_id: int, faction: int) -> bool:
	if not factions.has(peer_id) or faction not in FACTIONS:
		return false
	return factions[peer_id] == faction or faction not in factions.values()


## Renvoie vrai si le choix est accepté.
func choose_faction(peer_id: int, faction: int) -> bool:
	if not can_choose(peer_id, faction):
		return false
	factions[peer_id] = faction
	return true


func set_target_score(score: int) -> void:
	target_score = clampi(score, MIN_TARGET_SCORE, MAX_TARGET_SCORE)


func can_start() -> bool:
	return not factions.is_empty() and NO_FACTION not in factions.values()


## Identifiant qu'aura une connexion dans la partie.
func player_id_of(peer_id: int) -> int:
	return factions.keys().find(peer_id) + 1


func match_config() -> MatchConfig:
	var map: SeaMap = CaribbeanMap.create()
	var starts: Array[Vector2] = []
	var ports: Array[Vector2] = []
	for faction: int in factions.values():
		var start: int = _start_of(faction, map)
		starts.append(map.start_positions[start])
		ports.append(map.start_ports[start])
	return MatchConfig.create(factions.values(), starts, target_score, map, ports)


## Les départs de la carte suivent l'ordre de FACTIONS. Les Indigènes n'ont pas le leur : ils
## prennent celui d'un camp absent, avec du gibier si possible.
func _start_of(faction: int, map: SeaMap) -> int:
	if faction != Faction.ISLANDER:
		return FACTIONS.find(faction)
	var free: Array = range(map.start_ports.size()).filter(
		func(index: int) -> bool: return FACTIONS[index] not in factions.values()
	)
	var reach: float = Balance.new().harvest_range
	for index: int in free:
		if map.deposit_for(map.start_ports[index], reach, Goods.FURS) != null:
			return index
	return free[0]


func to_dict() -> Dictionary:
	return {
		"target_score": target_score,
		"is_trial": is_trial,
		"peers": PackedInt64Array(factions.keys()),
		"factions": PackedInt64Array(factions.values()),
	}


static func from_dict(data: Dictionary) -> Lobby:
	var lobby := Lobby.new()
	lobby.target_score = data["target_score"]
	lobby.is_trial = data["is_trial"]
	var peers: PackedInt64Array = data["peers"]
	var chosen: PackedInt64Array = data["factions"]
	for index: int in peers.size():
		lobby.factions[peers[index]] = chosen[index]
	return lobby
