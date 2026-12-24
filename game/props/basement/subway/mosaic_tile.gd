extends Prop
## The tile that belongs in the larkspur mosaic.

const MOSAIC := preload("res://game/props/basement/subway/mosaic.gd")

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(&"subway_mosaic_tile")
	_shown = pivot(Vector3.ZERO)
	MOSAIC.slab(_shown)
	_handle = handle("Pick up the tile", Vector3(0.3, 0.14, 0.3), Vector3(0, 0.06, 0), func(player: Player) -> void:
		show_it(false)
		sound("subway_tile_set", Vector3.ZERO, -12.0)
		Hands.of(player).take(MOSAIC.held()))
	if Hands.has(self, MOSAIC.ID):
		FloorManager.when_complete(show_it.bind(false))


func show_it(here: bool) -> void:
	_shown.visible = here
	_handle.enabled = here
