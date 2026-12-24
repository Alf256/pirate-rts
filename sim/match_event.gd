class_name MatchEvent
extends RefCounted
## Fait ponctuel à annoncer aux joueurs : palier franchi, navire coulé, etc.

var type: StringName
var data: Dictionary


static func create(p_type: StringName, p_data: Dictionary = {}) -> MatchEvent:
	var event := MatchEvent.new()
	event.type = p_type
	event.data = p_data
	return event


func to_dict() -> Dictionary:
	return {"type": String(type), "data": data}


static func from_dict(raw: Dictionary) -> MatchEvent:
	return create(StringName(raw["type"] as String), raw["data"] as Dictionary)
