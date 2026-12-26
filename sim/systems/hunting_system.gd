class_name HuntingSystem
extends GameSystem
## Le gibier d'un gisement n'est pas sans fin : chaque cargaison de fourrures prend un
## animal, qui revient plus tard. Sans gibier, l'exploitation attend.


## Animaux encore à prendre sur ce gisement, désigné par son rang sur la carte.
static func game_left(state: Match, deposit: int) -> int:
	return state.balance.herd_size - state.hunted.get(deposit, PackedFloat32Array()).size()


## Rang du gisement de gibier de ce port, ou -1.
static func deposit_of(state: Match, port: Port) -> int:
	return state.map.deposits.find(
		state.map.deposit_for(port.position, state.balance.harvest_range, Goods.FURS)
	)


## Vrai s'il reste un animal qu'aucun autre trappeur ne chasse déjà ici.
static func has_game(state: Match, port: Port) -> bool:
	var deposit: int = deposit_of(state, port)
	var left: int = game_left(state, deposit)
	for cart: FarmCart in state.farm_carts.values():
		if cart.goods == Goods.FURS and cart.is_loading:
			left -= int(cart.place.is_equal_approx(state.map.deposits[deposit].position))
	return left > 0


## Quand la charrette est chargée.
static func take_animal(state: Match, port: Port) -> void:
	var deposit: int = deposit_of(state, port)
	var returns: PackedFloat32Array = state.hunted.get(deposit, PackedFloat32Array())
	returns.append(state.time + state.balance.herd_return_time)
	state.hunted[deposit] = returns


## Ce qu'un joueur connaît : le gibier à la portée de ses ports et celui qu'il voit.
static func seen_by(state: Match, player_id: int) -> Dictionary[int, int]:
	var seen: Dictionary[int, int] = {}
	var own: Array[Port] = state.ports_of(player_id)
	for index: int in state.map.deposits.size():
		var deposit: Deposit = state.map.deposits[index]
		if deposit.goods != Goods.FURS:
			continue
		var is_own: bool = own.any(func(port: Port) -> bool:
			return port.position.distance_to(deposit.position) <= state.balance.harvest_range
		)
		if is_own or FogOfWar.sees(state, player_id, deposit.position):
			seen[index] = game_left(state, index)
	return seen


func tick(state: Match, _delta: float) -> void:
	for deposit: int in state.hunted:
		var returns: PackedFloat32Array = state.hunted[deposit]
		# Le premier pris revient le premier.
		while not returns.is_empty() and returns[0] <= state.time:
			returns.remove_at(0)
			state.hunted[deposit] = returns
