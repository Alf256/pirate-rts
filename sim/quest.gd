class_name Quest
extends RefCounted
## Quête proposée à un joueur, puis en cours s'il l'accepte. Lui seul la connaît. Ce
## qu'elle rapporte est dans sa `QuestKind`.

var id: int
var kind_id: StringName
## Colonie que la quête concerne : le voyageur y attend, ce qui se fait à terre s'y fait, et
## la récompense y arrive. 0 quand le joueur n'a plus de port : elle attend le prochain.
var port_id: int
var count: int
## Niveau que doivent avoir les unités à réunir.
var level: int = 1
var progress: int = 0
var is_accepted: bool = false
## Route que suivent les navires d'une quête maritime en cours, sinon vide.
var route: PackedVector2Array = []


func is_done() -> bool:
	return progress >= count


func to_dict() -> Dictionary:
	return {
		"id": id, "kind_id": kind_id, "port_id": port_id, "count": count, "level": level,
		"progress": progress, "is_accepted": is_accepted, "route": route,
	}


static func from_dict(data: Dictionary) -> Quest:
	var quest := Quest.new()
	quest.id = data["id"]
	quest.kind_id = data["kind_id"]
	quest.port_id = data["port_id"]
	quest.count = data["count"]
	quest.level = data["level"]
	quest.progress = data["progress"]
	quest.is_accepted = data["is_accepted"]
	quest.route = data["route"]
	return quest
