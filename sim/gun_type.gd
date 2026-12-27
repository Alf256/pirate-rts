class_name GunType
extends RefCounted
## Sorte de canon d'un navire : bon de près ou bon de loin.

enum { SHORT, LONG }

const ALL: Array[int] = [SHORT, LONG]
const NAMES: Dictionary[int, String] = {
	SHORT: "Courte portée",
	LONG: "Longue portée",
}
