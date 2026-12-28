class_name PaintDisplay
extends Node3D
## Rendu peint, posé sur l'image. Le style cartoon n'en garde que le trait d'encre des navires et des
## bâtiments : ses îles sont déjà dessinées, et ces passes sur tout l'écran coûtent cher.


func _ready() -> void:
	for layer: Node3D in [$Land, $Sea, $Plants]:
		layer.visible = not ArtStyle.is_cartoon
