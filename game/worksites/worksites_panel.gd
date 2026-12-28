class_name WorksitesPanel
extends VBoxContainer
## Charrettes de chantier du port sélectionné, puis ses travaux : ce qu'elles ont déjà
## apporté, et le temps qu'il reste aux ouvriers.

var _lines: Dictionary[int, Label] = {}

@onready var _carts: Label = %Carts


func show_port(port: Port, view: PlayerView) -> void:
	var sites: Array[Worksite] = view.worksites_of(port.id)
	var faction: int = view.faction_of(port.owner_id)
	_carts.text = carts_text(view.site_carts_of(port.id), faction)
	var ids: Array = sites.map(func(site: Worksite) -> int: return site.id)
	for site_id: int in _lines.keys():
		if site_id not in ids:
			remove_child(_lines[site_id])
			_lines[site_id].queue_free()
			_lines.erase(site_id)
	for site: Worksite in sites:
		if not _lines.has(site.id):
			var line := Label.new()
			line.add_theme_font_size_override(&"font_size", 12)
			add_child(line)
			_lines[site.id] = line
		_lines[site.id].text = "%s : %s" % [title(site, port, faction), progress_of(site)]


func line_for(site_id: int) -> Label:
	return _lines.get(site_id)


static func carts_text(carts: Array[SiteCart], faction: int = Faction.FRENCH) -> String:
	var free: int = carts.filter(func(cart: SiteCart) -> bool:
		return not cart.is_outside() and not cart.is_fleeing()
	).size()
	var busy: int = carts.size() - free
	return "%s de chantier : %d libre%s, %d occupé%s%s" % [
		Cart.title(faction, true).capitalize(), free, "s" if free > 1 else "",
		busy, "" if faction == Faction.ISLANDER else "e", "s" if busy > 1 else ""
	]


## Ce qui se bâtit, ou le niveau visé par une amélioration.
static func title(site: Worksite, port: Port, faction: int) -> String:
	var index: int = port.building_at(site.place)
	match site.kind:
		Worksite.Kind.BUILDING:
			return Building.title(site.building, faction)
		Worksite.Kind.EXPLOITATION:
			return Deposit.title(site.goods, faction)
		Worksite.Kind.REPAIR:
			return "Réparation" if index < 0 else (
				"%s à réparer" % Building.title(port.buildings[index], faction)
			)
		Worksite.Kind.EXTENSION:
			var goods: int = site.goods if index < 0 else Building.HARVESTS[port.buildings[index]]
			return "%s niv. %d" % [
				FarmExtension.title(site.extension, goods, index), _next_level(site, port)
			]
	if site.goods != Goods.NONE:
		return "%s niv. %d" % [
			Deposit.title(site.goods, faction), port.opened_level(site.goods) + 1
		]
	if index < 0:
		return "Port niv. %d" % (port.level + 1)
	return "%s niv. %d" % [
		Building.title(port.buildings[index], faction), port.building_levels[index] + 1,
	]


static func _next_level(site: Worksite, port: Port) -> int:
	return 1 + FarmExtension.level_of(port, site.extension, site.goods, port.building_at(site.place))


static func progress_of(site: Worksite) -> String:
	if site.pace == 0.0:
		return "attend un ouistiti libre"
	var wanted: int = Cost.units(site.price)
	var brought: int = Cost.units(site.brought)
	if brought == wanted:
		return Countdown.text(site.time_left() / site.pace)
	var deliveries: String = "%d/%d livraison%s" % [brought, wanted, "s" if wanted > 1 else ""]
	return deliveries if site.is_working else "%s, les ouvriers attendent" % deliveries


## L'avancée d'un ouvrage, puis ce que les charrettes doivent encore apporter.
static func works_text(site: Worksite, port: Port, faction: int) -> String:
	var lines: PackedStringArray = ["%s : %s" % [_aim_of(site, port, faction), progress_of(site)]]
	if not site.deliverable().is_empty():
		lines.append("À livrer : %s" % Cost.text(site.deliverable()))
	if not site.owed.is_empty():
		lines.append("À payer dès que possible : %s" % Cost.text(site.owed))
	return "\n".join(lines)


static func _aim_of(site: Worksite, port: Port, faction: int) -> String:
	if site.kind == Worksite.Kind.REPAIR:
		return "Réparation"
	if site.kind == Worksite.Kind.EXTENSION:
		return title(site, port, faction)
	if site.kind != Worksite.Kind.UPGRADE:
		return "Chantier"
	var index: int = port.building_at(site.place)
	var level: int = port.building_levels[index] if site.goods == Goods.NONE else (
		port.opened_level(site.goods)
	)
	return "Vers le niveau %d" % (level + 1)
