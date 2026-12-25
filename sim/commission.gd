class_name Commission
extends RefCounted
## Commande de la métropole : elle veut `count` cargaisons d'une ressource et les paie
## en or. Proposée d'abord, elle est acceptée une fois payée par le joueur.

var goods: int
var count: int
## Cargaisons d'or que le navire marchand laisse au port.
var gold: int
## Navire marchand envoyé la chercher, ou 0 tant qu'elle est seulement proposée.
var ship_id: int = 0
## Ce que chaque port a mis de côté, à rendre si le navire n'arrive pas. Reste chez l'hôte.
var payment: Dictionary[int, Dictionary] = {}


func is_accepted() -> bool:
	return ship_id != 0


func price() -> Dictionary[int, int]:
	return {goods: count}


func to_dict() -> Dictionary:
	return {"goods": goods, "count": count, "gold": gold, "ship_id": ship_id}


static func from_dict(data: Dictionary) -> Commission:
	var commission := Commission.new()
	commission.goods = data["goods"]
	commission.count = data["count"]
	commission.gold = data["gold"]
	commission.ship_id = data["ship_id"]
	return commission
