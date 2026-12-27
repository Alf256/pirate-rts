class_name QuestPanel
extends VBoxContainer
## Quêtes du joueur, en haut à droite : une `QuestCard` pour chacune.

signal order_given(order: Order)
signal shown_on_map(point: Vector2)

const CARD_SCENE: PackedScene = preload("res://game/quests/quest_card.tscn")

var _cards: Dictionary[int, QuestCard] = {}


func show_view(view: PlayerView) -> void:
	var gone: Array[int] = _cards.keys()
	for quest: Quest in view.players[view.player_id].quests:
		gone.erase(quest.id)
		if not _cards.has(quest.id):
			var card: QuestCard = CARD_SCENE.instantiate()
			card.order_given.connect(order_given.emit)
			card.shown_on_map.connect(shown_on_map.emit)
			add_child(card)
			_cards[quest.id] = card
		_cards[quest.id].show_quest(quest, view)
	for quest_id: int in gone:
		_cards[quest_id].queue_free()
		_cards.erase(quest_id)
