class_name MatchConfig
extends RefCounted
## Choix faits avant la partie. L'identifiant d'un joueur est sa position dans
## `factions`, à partir de 1.

var factions: Array[int] = []
var start_positions: Array[Vector2] = []
var start_ports: Array[Vector2] = []
var target_score: int
var map: SeaMap


static func create(
	p_factions: Array[int],
	p_start_positions: Array[Vector2],
	p_target_score: int,
	p_map: SeaMap = SeaMap.open_sea(),
	p_start_ports: Array[Vector2] = []
) -> MatchConfig:
	assert(p_factions.size() == p_start_positions.size())
	var config := MatchConfig.new()
	config.factions = p_factions.duplicate()
	config.start_positions = p_start_positions.duplicate()
	config.target_score = p_target_score
	config.map = p_map
	# Sans précision, chaque navire part de son port.
	config.start_ports = p_start_ports.duplicate()
	if p_start_ports.is_empty():
		config.start_ports = p_start_positions.duplicate()
	assert(config.start_ports.size() == p_factions.size())
	return config
