class_name MagazineRack
extends HBoxContainer
## Soute à armement d'un navire près d'un chantier naval, sur une ligne : ses boulets et sa
## poudre, avec de quoi en embarquer. Maj + clic déplace tout ce qui tient.

signal order_given(order: Order)

var _ship_id: int = 0
var _rows: Dictionary[int, GunRack.Row] = {}


func _ready() -> void:
	# `Ammo.NONE` : la poudre.
	for kind: int in Ammo.ALL + [Ammo.NONE]:
		var row := GunRack.Row.new()
		add_child(row)
		_rows[kind] = row
		row.title.text = "Poudre" if kind == Ammo.NONE else Ammo.SHORT_NAMES[kind]
		row.mount.pressed.connect(func() -> void:
			var is_all: bool = GunRack.is_all()
			order_given.emit(
				MagazineSystem.powder_order(_ship_id, is_all) if kind == Ammo.NONE
				else MagazineSystem.load_order(_ship_id, kind, is_all)
			)
		)
		row.unmount.pressed.connect(func() -> void:
			order_given.emit(MagazineSystem.unload_order(_ship_id, kind, GunRack.is_all()))
		)
	_rows[Ammo.NONE].unmount.hide()


func show_ship(ship: Ship, view: PlayerView) -> void:
	_ship_id = ship.id
	var balance: Balance = view.balance()
	var ports: Array[Port] = view.own_ports()
	var yard: Port = GunsmithSystem.yard_near(balance, ship, ports)
	visible = yard != null and not ship.is_raft and balance.magazine_of(ship) > 0
	if not visible:
		return
	for ammo: int in Ammo.ALL:
		var row: GunRack.Row = _rows[ammo]
		row.visible = ship.shots.has(ammo) or yard.in_armory(ammo) > 0
		row.aboard.text = str(ship.shots.get(ammo, 0))
		row.stored.text = "au port : %d" % yard.in_armory(ammo)
		GunRack.show_button(
			row.unmount, "%s : en débarquer %d" % [Ammo.NAMES[ammo], balance.shots_moved],
			MagazineSystem.unload_refusal(balance, ship, ports, ammo)
		)
		GunRack.show_button(
			row.mount, "%s : en embarquer %d. La soute en contient %d" % [
				Ammo.NAMES[ammo], balance.shots_moved, balance.magazine_of(ship)
			],
			MagazineSystem.load_refusal(balance, ship, ports, ammo)
		)
	var powder: GunRack.Row = _rows[Ammo.NONE]
	powder.aboard.text = str(ship.powder)
	var price: Dictionary[int, int] = MagazineSystem.powder_price(balance, yard)
	powder.stored.text = Cost.text(price)
	GunRack.show_button(
		powder.mount,
		"De la poudre pour %d tirs, contre %s%s" % [
			balance.shots_per_powder, Cost.text(price),
			"" if price.has(Goods.GUNPOWDER) else ". Avec une poudrière, elle vous coûtera moins cher"
		],
		MagazineSystem.powder_refusal(balance, ship, ports)
	)


## « 120 boulets pleins, 30 boulets chaînés, poudre pour 150 tirs »
static func describe(ship: Ship) -> String:
	var parts: PackedStringArray = []
	for ammo: int in ship.shots:
		parts.append("%d %s" % [ship.shots[ammo], Ammo.NAMES[ammo].to_lower()])
	parts.append("poudre pour %d tirs" % ship.powder if ship.powder > 0 else "aucune poudre")
	if ship.shots.is_empty():
		parts.insert(0, "aucun boulet")
	return ", ".join(parts)
