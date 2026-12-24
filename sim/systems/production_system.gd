class_name ProductionSystem
extends GameSystem
## Les ports marchands produisent la ressource à portée dont ils ont le moins,
## jusqu'à remplir leur stock.

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		if not Faction.is_merchant(state.players[port.owner_id].faction):
			continue
		var goods: int = port.next_goods(state.balance.max_stockpile)
		if goods == Goods.NONE:
			continue
		port.production_time_left -= delta
		if port.production_time_left <= TIME_MARGIN:
			port.add_goods(goods)
			port.production_time_left = state.balance.cargo_production_time
