class_name RejoinTokens
extends RefCounted
## Jetons reçus au départ des parties, qui permettent d'y reprendre sa place.
## Ils sont gardés sur le disque pour survivre à un plantage du jeu.

const MAX_KEPT: int = 8

var _path: String
## Du plus récent au plus ancien : [adresse de l'hôte, jeton].
var _entries: Array[PackedStringArray] = []


## Sans chemin, rien n'est écrit sur le disque.
func _init(path: String = "") -> void:
	_path = path
	if _path.is_empty():
		return
	var file := ConfigFile.new()
	if file.load(_path) == OK:
		for entry: Variant in file.get_value("rejoin", "tokens", []):
			if entry is PackedStringArray and (entry as PackedStringArray).size() == 2:
				_entries.append(entry)


func remember(address: String, token: String) -> void:
	_entries.push_front(PackedStringArray([address, token]))
	_entries = _entries.slice(0, MAX_KEPT)
	if _path.is_empty():
		return
	var file := ConfigFile.new()
	file.set_value("rejoin", "tokens", _entries)
	if file.save(_path) != OK:
		push_warning("Jeton non enregistré : %s" % _path)


## Un hôte ne reçoit que les jetons qu'il a donnés.
func for_address(address: String) -> PackedStringArray:
	var tokens: PackedStringArray = []
	for entry: PackedStringArray in _entries:
		if entry[0] == address:
			tokens.append(entry[1])
	return tokens
