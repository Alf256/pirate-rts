class_name QuestCard
extends VBoxContainer
## Une quête : une ligne qui dit où elle en est, et le parchemin du voyageur, qui s'ouvre à
## son arrivée puis d'un clic sur la ligne.

signal order_given(order: Order)
## La colonie de la quête, où emmener la caméra.
signal shown_on_map(point: Vector2)

const UNROLL_TIME: float = 0.45

var _quest: Quest
var _port: Port

@onready var _strip: Button = $Strip
@onready var _sheet: PanelContainer = $Sheet
@onready var _origin: Label = %Origin
@onready var _title: Label = %Title
@onready var _colony: Button = %Colony
@onready var _story: Label = %Story
@onready var _goal: Label = %Goal
@onready var _reward: Label = %Reward
@onready var _accept: TextureButton = %Accept
@onready var _accept_label: Label = %AcceptLabel
@onready var _decline: Button = %Decline
@onready var _later: Button = %Later


func _ready() -> void:
	_strip.pressed.connect(func() -> void:
		_open(not _sheet.visible)
		if _sheet.visible:
			_show_colony()
	)
	_colony.pressed.connect(_show_colony)
	_later.pressed.connect(_open.bind(false))
	_accept.pressed.connect(func() -> void:
		order_given.emit(QuestSystem.accept_order(_quest.id))
		_open(false)
	)
	_decline.pressed.connect(func() -> void:
		order_given.emit(QuestSystem.decline_order(_quest.id))
	)


func show_quest(quest: Quest, view: PlayerView) -> void:
	var is_new: bool = _quest == null
	_quest = quest
	var kind: QuestKind = view.balance().quest_kind(quest.kind_id)
	_port = view.ports.get(quest.port_id)
	var colony: String = QuestText.colony(quest, view)
	_title.text = kind.title
	_colony.text = "Quête pour %s" % colony
	_story.text = "« %s »" % kind.story
	_goal.text = QuestText.goal(quest, kind, view.players[view.player_id].faction)
	_reward.text = QuestText.reward(kind, view.balance().quest_points)
	_origin.text = "En cours : %d sur %d" % [quest.progress, quest.count] if (
		quest.is_accepted
	) else "Un voyageur débarque au port"
	_strip.text = "%s\n%s" % [
		"%s   %d / %d" % [kind.title, quest.progress, quest.count] if (
			quest.is_accepted
		) else "Nouvelle quête : %s" % kind.title,
		"Pour %s" % colony,
	]
	_accept.visible = not quest.is_accepted
	_accept_label.visible = not quest.is_accepted
	_decline.text = "Abandonner" if quest.is_accepted else "Refuser"
	_later.text = "Refermer" if quest.is_accepted else "Plus tard"
	if is_new:
		_open(not quest.is_accepted)


func _show_colony() -> void:
	if _port != null:
		shown_on_map.emit(_port.position)


func _open(is_open: bool) -> void:
	_sheet.visible = is_open
	if is_open:
		_sheet.pivot_offset = Vector2.ZERO
		_sheet.scale = Vector2(1.0, 0.04)
		create_tween().tween_property(_sheet, ^"scale", Vector2.ONE, UNROLL_TIME).set_trans(
			Tween.TRANS_CUBIC
		).set_ease(Tween.EASE_OUT)
