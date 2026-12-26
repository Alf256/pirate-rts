class_name TestMatchScene
extends RefCounted


## La scène de partie sans les feuilles du début, qui couvrent la carte et ses clics.
static func create() -> MatchScene:
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	(scene.get_node("Interface/SkillsScreen") as SkillsScreen).is_proposed = true
	return scene
