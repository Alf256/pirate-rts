class_name CombatDisplay
extends Node3D
## Montre les tirs, les naufrages et les captures. Chaque effet vit seul : quand l'événement
## arrive, le navire concerné peut déjà avoir disparu de la vue.


func show_event(event: MatchEvent) -> void:
	match event.type:
		BroadsideSystem.FIRED:
			_show_shot(event, BroadsideEffect.SHIP_GUNS_HEIGHT)
		PortCannonSystem.FIRED:
			_show_shot(event, BroadsideEffect.PORT_GUNS_HEIGHT)
		SinkingSystem.SUNK:
			add_child(SinkingEffect.create(
				event.data["position"] as Vector2,
				event.data["heading"] as float,
				event.data["faction"] as int
			))
		BoardingSystem.CAPTURED:
			add_child(CaptureEffect.create(
				event.data["position"] as Vector2, event.data["points"] as int
			))


func _show_shot(event: MatchEvent, guns_height: float) -> void:
	add_child(BroadsideEffect.create(
		event.data["from"] as Vector2, event.data["to"] as Vector2, guns_height
	))
