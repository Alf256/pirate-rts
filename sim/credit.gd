class_name Credit
extends RefCounted
## Crédit : avec cette compétence, un chantier se lance avec une part de son prix. Le port paie le
## reste (`Worksite.owed`) dès qu'il en a, et l'ouvrage n'avance qu'avec ce qui est livré.


## Raison pour laquelle ce port ne peut pas lancer ces travaux, ou vide, comme `Cost.refusal`.
static func refusal(
	balance: Balance, port: Port, price: Dictionary[int, int], is_sawmill: bool = false
) -> String:
	var whole: String = Cost.refusal(balance, port, price, is_sawmill)
	if whole.is_empty() or balance.skill_bonus(port.owner_id, &"credit") == 0:
		return whole
	var settled: Dictionary[int, int] = Cost.settled(balance, port, price)
	var advance: Dictionary[int, int] = advance_of(port, settled)
	if Cost.units(advance) < Cost.units(settled) * balance.credit_advance:
		return whole
	if not is_sawmill and Sawmill.is_breaking_reserve(balance, port, advance):
		return whole
	return ""


## Ce que ce port peut verser tout de suite sur ce prix.
static func advance_of(port: Port, price: Dictionary[int, int]) -> Dictionary[int, int]:
	var advance: Dictionary[int, int] = {}
	for goods: int in price:
		var count: int = mini(price[goods], port.stock_of(goods))
		if count > 0:
			advance[goods] = count
	return advance


## Le port verse ce qu'il doit encore à ces travaux, sans toucher au bois gardé pour sa première
## scierie.
static func collect(balance: Balance, port: Port, site: Worksite) -> void:
	for goods: int in site.owed.keys():
		while (
			site.owed[goods] > 0 and port.stock_of(goods) > 0
			and not Sawmill.is_breaking_reserve(balance, port, {goods: 1})
		):
			port.take_goods(goods)
			site.owed[goods] -= 1
		if site.owed[goods] == 0:
			site.owed.erase(goods)
