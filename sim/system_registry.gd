class_name SystemRegistry
extends RefCounted


## Les systèmes s'exécutent dans cet ordre à chaque pas.
static func create_all() -> Array[GameSystem]:
	return [
		StartSystem.new(),
		AttackSystem.new(),
		MovementSystem.new(),
		BroadsideSystem.new(),
		SinkingSystem.new(),
	]
