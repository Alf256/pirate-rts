class_name WakeTrail
extends RefCounted
## Morceau du sillage qu'un navire laisse derrière lui et qu'on peut remonter. Il ne
## dit pas quel navire l'a laissé, ni à qui il appartient.

## Place sur le réseau : les vues en portent des centaines.
const BYTES: int = 7
const PRECISION: float = 10.0

var position: Vector2
## Sens de la marche.
var heading: float
var is_wide: bool
## De 1, juste derrière le navire, à 0 quand la trace a disparu.
var freshness: float = 1.0


func copy() -> WakeTrail:
	var trail := WakeTrail.new()
	trail.position = position
	trail.heading = heading
	trail.is_wide = is_wide
	trail.freshness = freshness
	return trail


static func pack(trails: Array[WakeTrail]) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(trails.size() * BYTES)
	for index: int in trails.size():
		var trail: WakeTrail = trails[index]
		var at: int = index * BYTES
		bytes.encode_s16(at, roundi(trail.position.x * PRECISION))
		bytes.encode_s16(at + 2, roundi(trail.position.y * PRECISION))
		bytes.encode_u8(at + 4, roundi(wrapf(trail.heading, 0.0, TAU) / TAU * 256.0) % 256)
		bytes.encode_u8(at + 5, int(trail.is_wide))
		bytes.encode_u8(at + 6, roundi(clampf(trail.freshness, 0.0, 1.0) * 255.0))
	return bytes


static func unpack(bytes: PackedByteArray) -> Array[WakeTrail]:
	var trails: Array[WakeTrail] = []
	for at: int in range(0, bytes.size() - BYTES + 1, BYTES):
		var trail := WakeTrail.new()
		trail.position = Vector2(bytes.decode_s16(at), bytes.decode_s16(at + 2)) / PRECISION
		trail.heading = bytes.decode_u8(at + 4) / 256.0 * TAU
		trail.is_wide = bytes.decode_u8(at + 5) == 1
		trail.freshness = bytes.decode_u8(at + 6) / 255.0
		trails.append(trail)
	return trails
