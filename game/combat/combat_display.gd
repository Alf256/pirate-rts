class_name CombatDisplay
extends Node3D
## Montre les tirs, les naufrages et les captures. Chaque effet vit seul : quand l'événement
## arrive, le navire concerné peut déjà avoir disparu de la vue.


func show_event(event: MatchEvent) -> void:
	match event.type:
		BroadsideSystem.FIRED, PortCannonSystem.FIRED:
			add_child(BroadsideEffect.create(
				event.data["from"] as Vector2, event.data["to"] as Vector2
			))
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
