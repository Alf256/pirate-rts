class_name PortWing
extends RefCounted
## Aile d'un port : l'entrepôt ou le chantier naval, un quai le long du rivage et un deuxième
## rang vers les terres. L'ordre des tronçons, leur côté et l'écart entre eux changent d'un port
## à l'autre, mais pas d'un joueur à l'autre : ils dépendent seulement de la carte.

## Taille dans le jeu d'un mètre des maquettes de `tools/models`.
const METRE: float = 0.84
## Demi-largeur du quai du port : la première aile commence là.
const PORT_EDGE: float = 5.7 * METRE
## Bord du quai, vers la mer.
const FRONT: float = 1.7
## Fond du quai, et décalage vers les terres du deuxième rang : une rue les sépare.
const QUAY_BACK: float = -6.4
const SECOND_ROW: float = -8.2
## Longueur et fond de chaque tronçon, en mètres, comme dans `tools/models/port_wings.js`.
const PIECES: Dictionary[int, Dictionary] = {
	Building.WAREHOUSE: {
		&"wharf": Vector2(5.2, -2.7), &"long": Vector2(7.4, -6.8), &"gate": Vector2(3.6, -4.9),
		&"twin": Vector2(7.8, -6.4), &"tip": Vector2(2.6, -2.7),
	},
	Building.SHIPYARD: {
		&"wharf": Vector2(4.8, -2.7), &"hall": Vector2(7.6, -5.5), &"ways": Vector2(7.2, -4.7),
		&"timber": Vector2(5.0, -5.8), &"tip": Vector2(2.4, -2.7),
	},
}
## Plans possibles : le quai, du port vers son bout, puis le deuxième rang derrière lui.
const ORDERS: Dictionary[int, Array] = {
	Building.WAREHOUSE: [
		[[&"wharf", &"twin", &"tip"], [&"long", &"gate"]], [[&"wharf", &"twin", &"tip"], [&"gate", &"long"]],
		[[&"twin", &"wharf", &"tip"], [&"long", &"gate"]], [[&"twin", &"wharf", &"tip"], [&"gate", &"long"]],
		[[&"wharf", &"long", &"tip"], [&"twin", &"gate"]], [[&"wharf", &"long", &"tip"], [&"gate", &"twin"]],
		[[&"long", &"wharf", &"tip"], [&"twin", &"gate"]], [[&"long", &"wharf", &"tip"], [&"gate", &"twin"]],
	],
	Building.SHIPYARD: [
		[[&"wharf", &"ways", &"tip"], [&"hall", &"timber"]], [[&"wharf", &"ways", &"tip"], [&"timber", &"hall"]],
		[[&"ways", &"wharf", &"tip"], [&"hall", &"timber"]], [[&"ways", &"wharf", &"tip"], [&"timber", &"hall"]],
	],
}
## Tronçon où se trouve l'aile pour les règles, et son milieu vers la mer, en mètres.
const HEARTS: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"gate", Building.SHIPYARD: &"ways",
}
const HEART_OUT: Dictionary[int, float] = {Building.WAREHOUSE: -4.0, Building.SHIPYARD: -2.3}
## Tronçon où l'on entre depuis les terres, et la place de sa porte.
const GATES: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"gate", Building.SHIPYARD: &"hall",
}
const GATE_OUT: float = -7.4
## Du bout du quai au pied de ses marches.
const STEPS: float = 1.8
## Visages du quai ouvert.
const FACES: int = 3
## Le quai ouvert s'étire entre ces deux parts de sa longueur.
const SHORTEST: float = 0.8
const LONGEST: float = 1.2
## Passage entre deux bâtiments du deuxième rang.
const ALLEY: float = 1.4

var building: int
## 1 à droite du port pour qui regarde la mer, -1 à gauche.
var side: int
## Tronçons du quai, puis du deuxième rang, en s'éloignant du port.
var quay: Array[StringName] = []
var yard: Array[StringName] = []
## Étirement du quai ouvert, et son visage.
var stretch: float = 1.0
var face: int = 0
## Milieu de chaque tronçon, en distance le long de son rang.
var middles: Dictionary[StringName, float] = {}

var _shore: Waterfront
var _inland: Waterfront
var _walls: PackedVector3Array = []


## `rows` : un plan d'`ORDERS`. `slide` : de 0 à 1, le deuxième rang se rapproche du bout du quai.
static func create(
	shore: Waterfront, kind: int, which_side: int, rows: Array, wharf: float, slide: float = 0.5
) -> PortWing:
	var wing := PortWing.new()
	wing._shore = shore
	wing._inland = shore.moved(SECOND_ROW * METRE)
	wing.building = kind
	wing.side = which_side
	wing.quay.assign(rows[0] as Array)
	wing.yard.assign(rows[1] as Array)
	wing.stretch = wharf
	var edge: float = PORT_EDGE
	for piece: StringName in wing.quay:
		wing.middles[piece] = edge + wing.length_of(piece) / 2.0
		edge += wing.length_of(piece)
	var room: float = edge - PORT_EDGE - ALLEY * METRE
	for piece: StringName in wing.yard:
		room -= wing.length_of(piece)
	edge = PORT_EDGE + maxf(room, 0.0) * slide
	for piece: StringName in wing.yard:
		wing.middles[piece] = edge + wing.length_of(piece) / 2.0
		edge += wing.length_of(piece) + ALLEY * METRE
	return wing


func length_of(piece: StringName) -> float:
	var length: float = (PIECES[building][piece] as Vector2).x * METRE
	return length * stretch if piece == &"wharf" else length


## Où le quai s'arrête, le long du rivage.
func end() -> float:
	return middles[quay[-1]] + length_of(quay[-1]) / 2.0


## La ligne que suit ce tronçon : le rivage, ou la même vers les terres pour le deuxième rang.
func line_of(piece: StringName) -> Waterfront:
	return _inland if piece in yard else _shore


## Point de ce tronçon, `out` mètres vers la mer.
func place_in(piece: StringName, out: float) -> Vector2:
	return line_of(piece).at(side, middles[piece], out * METRE)


## Où l'on vise, choisit et répare l'aile.
## Vrai si un bâtiment à cette place est cette aile.
func is_at(place: Vector2) -> bool:
	return place.distance_to(heart()) < 1.0


func heart() -> Vector2:
	return place_in(HEARTS[building], HEART_OUT[building])


## Direction du large vue de là.
func heading() -> Vector2:
	return line_of(HEARTS[building]).seaward_at(side, middles[HEARTS[building]])


## La grande porte, vers les terres, puis les marches au bout du quai.
func doors() -> Array[Doorway]:
	var gate: StringName = GATES[building]
	var along: Vector2 = _shore.seaward_at(side, end()).rotated(side * PI / 2.0)
	return [
		Doorway.create(
			place_in(gate, GATE_OUT), -line_of(gate).seaward_at(side, middles[gate]), 0.0
		),
		Doorway.create(_shore.at(side, end(), QUAY_BACK / 2.0 * METRE), along, STEPS * METRE),
	]


## Le milieu du quai puis celui du deuxième rang, tous les `step` environ.
func spine(step: float = 3.0) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for row: Array[StringName] in [quay, yard]:
		var from: float = middles[row[0]] - length_of(row[0]) / 2.0
		var length: float = middles[row[-1]] + length_of(row[-1]) / 2.0 - from
		var out: float = (FRONT + (QUAY_BACK if row == quay else (
			PIECES[building][row[0]] as Vector2
		).y)) / 2.0
		var count: int = ceili(length / step)
		for index: int in count:
			points.append(line_of(row[0]).at(
				side, from + (index + 0.5) * length / count, out * METRE
			))
	return points


## Ce que les routes et les soldats contournent : x et y, puis le rayon.
func walls() -> PackedVector3Array:
	if _walls.is_empty():
		_fill(quay[0], end() - PORT_EDGE, QUAY_BACK)
		for piece: StringName in yard:
			_fill(piece, length_of(piece), (PIECES[building][piece] as Vector2).y)
	return _walls


## Couvre de cercles ce rectangle, qui commence avec ce tronçon et va de `back` au bord.
func _fill(piece: StringName, length: float, back: float) -> void:
	var from: float = middles[piece] - length_of(piece) / 2.0
	var depth: float = (FRONT - back) * METRE
	var radius: float = minf(length, depth) / 2.0
	var steps: int = ceili(length / (radius * 1.6))
	var rows: int = ceili(depth / (radius * 1.6))
	for step: int in steps:
		for row: int in rows:
			var middle: Vector2 = line_of(piece).at(
				side, from + lerpf(radius, length - radius, _share(step, steps)),
				FRONT * METRE - lerpf(radius, depth - radius, _share(row, rows))
			)
			_walls.append(Vector3(middle.x, middle.y, radius))


static func _share(index: int, count: int) -> float:
	return 0.5 if count == 1 else float(index) / (count - 1)
