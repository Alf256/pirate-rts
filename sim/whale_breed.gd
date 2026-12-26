class_name WhaleBreed
## Races de baleines. Ce que donne chacune est dans `Balance`.

enum { HUMPBACK, BLUE, SPERM }

const ALL: Array[int] = [HUMPBACK, BLUE, SPERM]
const NAMES: Dictionary[int, String] = {
	HUMPBACK: "Baleine à bosse",
	BLUE: "Baleine bleue",
	SPERM: "Cachalot",
}
const WITH_ARTICLES: Dictionary[int, String] = {
	HUMPBACK: "Une baleine à bosse",
	BLUE: "Une baleine bleue",
	SPERM: "Un cachalot",
}
## Celle de ses deux ressources qui augmente avec son niveau.
const MAIN_GOODS: Dictionary[int, int] = {
	HUMPBACK: Goods.WHALE_OIL,
	BLUE: Goods.FOOD,
	SPERM: Goods.WHALE_OIL,
}
