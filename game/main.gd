class_name Main
extends Node
## Lance une partie seul, en attendant l'écran d'accueil et le salon.

const MATCH_SCENE: PackedScene = preload("res://game/match_scene.tscn")


func _ready() -> void:
	var balance := Balance.new()
	var config: MatchConfig = MatchConfig.create(
		[Faction.FRENCH], [Vector2.ZERO], balance.target_score
	)
	var host := MatchHost.new(Simulation.new(config, balance))
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = MATCH_SCENE.instantiate()
	scene.setup(client)
	add_child(client)
	add_child(scene)
	# L'hôte vient en dernier : il publie la première vue dès son arrivée.
	add_child(host)
