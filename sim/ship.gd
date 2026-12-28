class_name Ship
extends RefCounted

var id: int
var owner_id: int
## Visible par tous ceux qui voient le navire.
var ship_name: String = ""
var position: Vector2
## Cap en radians : 0 vers +X, sens positif de +X vers +Y.
var heading: float = 0.0
var hull: float
## Une valeur de `ShipType`, gardée même capturé. Visible par tous.
var type: int = ShipType.FRIGATE
## Une valeur de `ShipClass`, gardée même capturé. Visible par tous.
var ship_class: int = ShipClass.NONE
## Valeurs de `ShipModule`, dans l'ordre des niveaux. Gardés même capturé, visibles par
## tous : ils changent la coque et l'allure.
var modules: Array[int] = []
## Valeurs de `ShipUpgrade`, dans l'ordre des choix. Gardées même capturé, visibles par tous.
var upgrades: Array[int] = []
## Canons à bord, par sorte (`GunType`). Gardés même capturé, visibles par tous.
var guns: Dictionary[int, int] = {}
## Soute à armement : boulets par sorte (`Ammo`), poudre en tirs, et boulets que le joueur a
## choisi de tirer. Connus du propriétaire seul.
var shots: Dictionary[int, int] = {}
var powder: int = 0
var ammo: int = Ammo.ROUND_SHOT
## Le propriétaire sait déjà qu'il n'a plus de quoi tirer. Reste chez l'hôte.
var is_dry_told: bool = false
## Trouble de l'équipage touché par des pierriers, de 0 à 1 : il vise et aborde d'autant moins
## bien. Connu du propriétaire seul.
var shaken: float = 0.0
## Ressources à bord, une par cargaison. Visibles par tous.
var hold: Array[int] = []
## La première cargaison. L'écrire remplace tout ce qui est à bord.
var cargo: int:
	get:
		return Goods.NONE if hold.is_empty() else hold[0]
	set(goods):
		hold.clear()
		if goods != Goods.NONE:
			hold.append(goods)
var has_cargo: bool:
	get:
		return not hold.is_empty()
## Connue du propriétaire seul. Le niveau, à partir de 1, est visible par tous.
var experience: int = 0
var level: int = 1
## Navire dont le tir a vidé la coque, ou 0. Connu de l'hôte seul.
var sunk_by_id: int = 0
var has_explorer: bool = false
var has_destination: bool = false
var destination: Vector2
## Étapes restantes et destination pour laquelle elles ont été calculées.
## Gérées par MovementSystem et connues de l'hôte seul.
var route: Array[Vector2] = []
var route_destination: Vector2
## Navire à attaquer, ou 0.
var attack_target_id: int = 0
## Vrai s'il pilonne la terre, en ce point. Connu du propriétaire seul.
var is_bombarding: bool = false
var bombard_place: Vector2
## Port où charger une cargaison, ou 0, et ressource à y prendre.
var loading_port_id: int = 0
var loading_goods: int = Goods.NONE
## Port où il va échanger, ou se tient à quai, ou 0. Connu du propriétaire seul.
var exchange_port_id: int = 0
## Baleine à chasser, ou 0.
var hunt_target_id: int = 0
## Banc de poissons que suit cette barque de pêche, ou 0. Connu du propriétaire seul.
var shoal_id: int = 0
## Filet à l'eau : où, et part du temps passé, de 0 à 1. 0 : il est à bord. Visibles par tous.
var net_place: Vector2
var net_progress: float = 0.0
## Chance de prendre, fixée au lancer. Reste chez l'hôte.
var net_chance: float = 0.0
## Baleinières chavirées : secondes avant de les repêcher, puis celles qu'il reste à réparer
## avec du bois. Connues du propriétaire seul.
var boats_adrift: Array[float] = []
var broken_boats: int = 0
## Baleinières parties à l'abordage, leur cible, et la part du chemin faite, de 0 à 1.
## Visibles par tous ceux qui voient les deux navires.
var boats_out: int = 0
var boats_target_id: int = 0
var boats_share: float = 0.0
## Baleine prise qu'il dépèce, sans bouger, ou null. Visible par tous.
var flensing: Flensing
## Une valeur de `FireStance`. Connue du propriétaire seul.
var fire_stance: int = FireStance.FREE
## Son joueur vient d'ordonner le tir : il ne vaut que pour ce pas. Connu de l'hôte seul.
var is_fire_ordered: bool = false
## Navire à aborder, ou 0, et temps de contact déjà passé, connu de l'hôte seul.
var boarding_target_id: int = 0
var boarding_elapsed: float = 0.0
## Temps avant que son équipage, repoussé, puisse aborder de nouveau. Connu du propriétaire seul.
var boarding_wait: float = 0.0
## Avancement de l'abordage que ce navire subit, de 0 à 1. Visible par tous.
var boarding_progress: float = 0.0
## Niveau de la taverne où l'équipage s'est reposé, ou 0. Il sert à la prochaine
## prise. Connu du propriétaire seul.
var crew_rest: int = 0
## Vrai pendant qu'un port répare ce navire. Visible par tous.
var is_repairing: bool = false
## Réparation payante demandée, et points de coque payés d'avance. Connus du
## propriétaire seul.
var is_repair_ordered: bool = false
var repair_credit: float = 0.0
## Navire de secours : sa capture ne rapporte jamais de point. Protégé jusqu'à son
## arrivée dans un port allié : ni tiré, ni abordé, et il ne tire pas. Visible par tous.
var is_rescue: bool = false
var is_protected: bool = false
## Mise à l'eau en cours, ou null.
var launching: Launching
## Navire amiral : le premier de son joueur, et le seul qui devient un radeau au lieu de
## disparaître. Visibles par tous.
var is_flagship: bool = false
var is_raft: bool = false
## Navire marchand : la métropole l'envoie chercher une commande. Son propriétaire ne le
## commande pas et ne le compte pas dans sa flotte. Visible par tous.
var is_trader: bool = false
## Navire de commerce : voir `CompanySystem`. Connu de son propriétaire
## seul, car il trahit sa spécialité.
var is_company: bool = false
## Navire qui commerce avec un comptoir pirate : voir `SmugglerSystem`. Connu de son
## propriétaire seul, pour la même raison.
var is_smuggler: bool = false
## Galion de la flotte des Indes ou son escorte : voir `TreasureFleetSystem`. Connu de son
## propriétaire seul, pour la même raison.
var is_treasure: bool = false
## Port qui a fait venir ce navire marchand, même une fois reparti, ou 0. Reste chez l'hôte.
var home_port_id: int = 0
## Galion que ce navire escorte, ou 0, et sa place autour de lui : 0 pour le galion. Connus de
## l'hôte seul.
var escorted_id: int = 0
var escort_rank: int = 0
## Port où il apporte son or, ou 0 sur le chemin du retour, et temps qu'il passe encore à
## quai. Connus de l'hôte seul.
var trade_port_id: int = 0
var quay_time_left: float = 0.0
## Groupe d'un navire sans joueur, ou 0, et dernier joueur qui l'a touché. Connus de
## l'hôte seul.
var convoy_id: int = 0
var last_foe_id: int = 0
## Avancement de la reconstruction du radeau, de 0 à 1, et vrai si elle est payée.
## Connus du propriétaire seul.
var rebuild_progress: float = 0.0
var is_rebuild_paid: bool = false
## Emplacement où fonder un port, ou 0.
var founding_site_id: int = 0
## Va débarquer ses soldats sur cette plage, d'où ils marcheront jusqu'au point visé.
## Connu de l'hôte seul.
var is_landing: bool = false
var landing_beach: Vector2
var landing_target: Vector2
## Vrai si son joueur l'a mis à l'ancre, et part de la descente, de 0 à 1 au fond. Tous voient
## l'ancre et les voiles repliées.
var is_anchoring: bool = false
var anchor: float = 0.0
## Recharge restante des canons de chaque flanc, en secondes. Connue du propriétaire seul.
var larboard_reload: float = 0.0
var starboard_reload: float = 0.0
## Temps depuis son dernier tir, et depuis son dernier tir ou coup reçu. Connus de l'hôte seul.
var quiet_time: float = 0.0
var calm_time: float = 0.0
## Gréement abîmé par des boulets chaînés : temps restant, et part de vitesse perdue. Connus du
## propriétaire seul.
var rigging_time_left: float = 0.0
var rigging_loss: float = 0.0
## Secondes avant de couler pour un navire perdu qui se bat encore, ou 0 : voir
## `LastStandSystem`. Visible par tous.
var last_stand: float = 0.0


func forward() -> Vector2:
	return Vector2.from_angle(heading)


func is_fishing_boat() -> bool:
	return ship_class == ShipClass.FISHING_BOAT


## Grande pirogue ou pirogue à balancier, même prise par un autre camp : ni canon, ni classe.
func is_pirogue() -> bool:
	return type == ShipType.PIROGUE and ship_class in [ShipClass.NONE, ShipClass.SMALL]


func gain_experience(balance: Balance, points: int = 1) -> void:
	experience += points
	update_level(balance)


## À appeler aussi quand sa classe change : un baleinier monte plus haut.
func update_level(balance: Balance) -> void:
	level = Balance.level_for(experience, balance.level_experience_of(self))


## Ni cible, ni tireur : un secours protégé, un radeau ou un navire sur sa cale.
func is_out_of_combat() -> bool:
	return is_protected or is_raft or launching != null


func gun_count() -> int:
	var count: int = 0
	for gun: int in guns:
		count += guns[gun]
	return count


func shot_count() -> int:
	var count: int = 0
	for kind: int in shots:
		count += shots[kind]
	return count


## Un nombre négatif en retire.
func add_shots(kind: int, count: int) -> void:
	shots[kind] = shots.get(kind, 0) + count
	assert(shots[kind] >= 0)
	if shots[kind] == 0:
		shots.erase(kind)


## Boulets du prochain tir : ceux que le joueur a choisis, sinon les autres, ou `Ammo.NONE`.
func loaded_ammo() -> int:
	if shots.has(ammo):
		return ammo
	return Ammo.NONE if shots.is_empty() else shots.keys()[0]


## Des canons, des boulets et de la poudre.
func is_armed() -> bool:
	return not guns.is_empty() and not shots.is_empty() and powder > 0


## Un nombre négatif en retire.
func add_guns(gun: int, count: int) -> void:
	guns[gun] = guns.get(gun, 0) + count
	assert(guns[gun] >= 0)
	if guns[gun] == 0:
		guns.erase(gun)


func has_room(balance: Balance) -> bool:
	return used_holds(balance) < balance.holds_of(self)


## Places de cale occupées : une place ne mélange pas deux ressources.
func used_holds(balance: Balance) -> int:
	var used: int = 0
	for goods: int in Goods.ALL:
		used += ceili(float(hold.count(goods)) / balance.units_per_hold(goods))
	return used


## Cargaisons de cette ressource qui tiennent encore à bord.
func room_for(balance: Balance, goods: int) -> int:
	var free: int = balance.holds_of(self) - used_holds(balance)
	if free < 0:
		return 0
	var per_hold: int = balance.units_per_hold(goods)
	return free * per_hold + posmod(-hold.count(goods), per_hold)


## Baleinières prêtes à partir.
func ready_boats(balance: Balance) -> int:
	if ship_class != ShipClass.WHALER:
		return 0
	return maxi(balance.whaleboats - boats_adrift.size() - broken_boats, 0)


## Le tir qui vide la coque désigne son auteur. 0 : un port, qui n'y gagne rien.
func take_shot(damage: float, shooter_id: int) -> void:
	if launching != null or last_stand > 0.0:
		return
	calm_time = 0.0
	var was_afloat: bool = hull > 0.0
	hull -= damage
	if was_afloat and hull <= 0.0:
		sunk_by_id = shooter_id


## À appeler avant de donner un nouvel ordre au navire. Sert aussi à arrêter les
## navires d'un joueur absent : tout ordre ajouté au navire doit s'annuler ici.
func cancel_orders() -> void:
	has_destination = false
	is_bombarding = false
	attack_target_id = 0
	boarding_target_id = 0
	boarding_elapsed = 0.0
	recall_boats()
	loading_port_id = 0
	loading_goods = Goods.NONE
	exchange_port_id = 0
	hunt_target_id = 0
	shoal_id = 0
	net_progress = 0.0
	founding_site_id = 0
	is_repair_ordered = false
	is_landing = false


## Les baleinières parties à l'abordage rentrent, sans perte.
func recall_boats() -> void:
	boats_out = 0
	boats_target_id = 0
	boats_share = 0.0


## Direction du flanc gauche. Le flanc droit est à l'opposé.
func larboard() -> Vector2:
	return forward().orthogonal()


## Tout point est d'un côté ou de l'autre, même droit devant.
func is_larboard_of(point: Vector2) -> bool:
	return larboard().dot(point - position) >= 0.0


## Un adversaire ne reçoit ni la destination ni la cible du navire.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id,
		"owner_id": owner_id,
		"ship_name": ship_name,
		"position": position,
		"heading": heading,
		"hull": hull,
		"type": type,
		"ship_class": ship_class,
		"modules": PackedInt64Array(modules),
		"upgrades": PackedInt64Array(upgrades),
		"guns": guns.duplicate(),
		"hold": PackedInt64Array(hold),
		"level": level,
		"has_explorer": has_explorer,
		"boarding_progress": boarding_progress,
		"is_repairing": is_repairing,
		"is_rescue": is_rescue,
		"is_protected": is_protected,
		"is_flagship": is_flagship,
		"is_raft": is_raft,
		"is_trader": is_trader,
		"is_anchoring": is_anchoring,
		"anchor": anchor,
	}
	if boats_out > 0:
		data["boats_out"] = boats_out
		data["boats_target_id"] = boats_target_id
		data["boats_share"] = boats_share
	if net_progress > 0.0:
		data["net_place"] = net_place
		data["net_progress"] = net_progress
	if launching != null:
		data["launching"] = launching.to_dict()
	if flensing != null:
		data["flensing"] = flensing.to_dict()
	if last_stand > 0.0:
		data["last_stand"] = last_stand
	if for_owner:
		data["rigging_time_left"] = rigging_time_left
		data["rigging_loss"] = rigging_loss
		data["is_company"] = is_company
		data["is_smuggler"] = is_smuggler
		data["is_treasure"] = is_treasure
		data["experience"] = experience
		data["rebuild_progress"] = rebuild_progress
		data["is_rebuild_paid"] = is_rebuild_paid
		data["is_repair_ordered"] = is_repair_ordered
		data["repair_credit"] = repair_credit
		data["crew_rest"] = crew_rest
		data["shaken"] = shaken
		data["shots"] = shots.duplicate()
		data["powder"] = powder
		data["ammo"] = ammo
		data["boarding_wait"] = boarding_wait
		data["boats_adrift"] = PackedFloat32Array(boats_adrift)
		data["broken_boats"] = broken_boats
		data["fire_stance"] = fire_stance
		data["larboard_reload"] = larboard_reload
		data["starboard_reload"] = starboard_reload
	if for_owner and has_destination:
		data["destination"] = destination
	if for_owner and is_bombarding:
		data["bombard_place"] = bombard_place
	if for_owner and attack_target_id != 0:
		data["attack_target_id"] = attack_target_id
	if for_owner and boarding_target_id != 0:
		data["boarding_target_id"] = boarding_target_id
	if for_owner and hunt_target_id != 0:
		data["hunt_target_id"] = hunt_target_id
	if for_owner and shoal_id != 0:
		data["shoal_id"] = shoal_id
	if for_owner and loading_port_id != 0:
		data["loading_port_id"] = loading_port_id
		data["loading_goods"] = loading_goods
	if for_owner and exchange_port_id != 0:
		data["exchange_port_id"] = exchange_port_id
	if for_owner and founding_site_id != 0:
		data["founding_site_id"] = founding_site_id
	return data


static func from_dict(data: Dictionary) -> Ship:
	var ship := Ship.new()
	ship.id = data["id"]
	ship.owner_id = data["owner_id"]
	ship.ship_name = data["ship_name"]
	ship.position = data["position"]
	ship.heading = data["heading"]
	ship.hull = data["hull"]
	ship.type = data["type"]
	ship.ship_class = data["ship_class"]
	ship.modules.assign(Array(data["modules"] as PackedInt64Array))
	ship.upgrades.assign(Array(data["upgrades"] as PackedInt64Array))
	ship.guns.assign(data["guns"] as Dictionary)
	ship.hold.assign(Array(data["hold"] as PackedInt64Array))
	ship.is_anchoring = data["is_anchoring"]
	ship.anchor = data["anchor"]
	ship.level = data["level"]
	ship.experience = data.get("experience", 0)
	ship.boats_out = data.get("boats_out", 0)
	ship.boats_target_id = data.get("boats_target_id", 0)
	ship.boats_share = data.get("boats_share", 0.0)
	if data.has("launching"):
		ship.launching = Launching.from_dict(data["launching"] as Dictionary)
	if data.has("flensing"):
		ship.flensing = Flensing.from_dict(data["flensing"] as Dictionary)
	ship.is_repair_ordered = data.get("is_repair_ordered", false)
	ship.repair_credit = data.get("repair_credit", 0.0)
	ship.shaken = data.get("shaken", 0.0)
	ship.shots.assign(data.get("shots", {}) as Dictionary)
	ship.powder = data.get("powder", 0)
	ship.ammo = data.get("ammo", Ammo.ROUND_SHOT)
	ship.crew_rest = data.get("crew_rest", 0)
	ship.boarding_wait = data.get("boarding_wait", 0.0)
	ship.boats_adrift.assign(Array(
		data.get("boats_adrift", PackedFloat32Array()) as PackedFloat32Array
	))
	ship.broken_boats = data.get("broken_boats", 0)
	ship.larboard_reload = data.get("larboard_reload", 0.0)
	ship.starboard_reload = data.get("starboard_reload", 0.0)
	ship.rigging_time_left = data.get("rigging_time_left", 0.0)
	ship.rigging_loss = data.get("rigging_loss", 0.0)
	ship.last_stand = data.get("last_stand", 0.0)
	ship.has_explorer = data["has_explorer"]
	ship.boarding_progress = data["boarding_progress"]
	ship.is_repairing = data["is_repairing"]
	ship.is_rescue = data["is_rescue"]
	ship.is_protected = data["is_protected"]
	ship.is_flagship = data["is_flagship"]
	ship.is_raft = data["is_raft"]
	ship.is_trader = data["is_trader"]
	ship.is_company = data.get("is_company", false)
	ship.is_smuggler = data.get("is_smuggler", false)
	ship.is_treasure = data.get("is_treasure", false)
	ship.rebuild_progress = data.get("rebuild_progress", 0.0)
	ship.is_rebuild_paid = data.get("is_rebuild_paid", false)
	ship.has_destination = data.has("destination")
	if ship.has_destination:
		ship.destination = data["destination"]
	ship.fire_stance = data.get("fire_stance", FireStance.FREE)
	ship.attack_target_id = data.get("attack_target_id", 0)
	ship.is_bombarding = data.has("bombard_place")
	ship.bombard_place = data.get("bombard_place", Vector2.ZERO)
	ship.boarding_target_id = data.get("boarding_target_id", 0)
	ship.hunt_target_id = data.get("hunt_target_id", 0)
	ship.shoal_id = data.get("shoal_id", 0)
	ship.net_place = data.get("net_place", Vector2.ZERO)
	ship.net_progress = data.get("net_progress", 0.0)
	ship.loading_port_id = data.get("loading_port_id", 0)
	ship.loading_goods = data.get("loading_goods", Goods.NONE)
	ship.exchange_port_id = data.get("exchange_port_id", 0)
	ship.founding_site_id = data.get("founding_site_id", 0)
	return ship
