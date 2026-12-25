class_name SignScale
extends Node
## Garde aux textes, icônes et repères la même taille à l'écran quand on zoome.
## Vue de très loin, ils rapetissent pour ne pas couvrir la carte.

## Zoom pour lequel ces repères sont dessinés.
const REFERENCE: float = 90.0
const MAX_FACTOR: float = 1.6

## Hauteur du modèle que ces repères surmontent.
var above: float = 0.0:
	set(value):
		above = value
		_factor = 0.0

var _signs: Dictionary[Node3D, Transform3D] = {}
var _factor: float = 1.0


## Suit le zoom pour ces enfants de `parent`. Vus de près, ceux qui sont en
## hauteur restent au-dessus d'un modèle haut de `height`.
static func follow(parent: Node3D, signs: Array[Node3D], height: float = 0.0) -> SignScale:
	var scaler := SignScale.new()
	scaler.above = height
	for shown: Node3D in signs:
		scaler._signs[shown] = shown.transform
	parent.add_child(scaler)
	return scaler


func _ready() -> void:
	_process(0.0)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var factor: float = minf(camera.size / REFERENCE, MAX_FACTOR)
	if is_equal_approx(factor, _factor):
		return
	_factor = factor
	for shown: Node3D in _signs:
		shown.transform = _signs[shown].scaled(Vector3.ONE * factor)
		if _signs[shown].origin.y > 0.0:
			shown.position.y += above * maxf(1.0 - factor, 0.0)
