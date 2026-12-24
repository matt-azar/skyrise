class_name PocketScreen
extends ArcadeStation
## The little screen of the Halfmoon Pocket. Its scores go wherever it goes.

const KEY := "halfmoon_pocket"


func _ready() -> void:
	super()
	collision_layer = 0 # The hand holds it, so there is nothing to point at.


func station_key() -> String:
	return KEY


func _exit_tree() -> void:
	super()
	if game != null and game.state == ArcadeGame.State.PLAYING: # Put down in the middle of a game.
		game._enter(ArcadeGame.State.TITLE)


func _place_view(field: float) -> void:
	super(field)
	view.position.z *= 1.5
	view.position.y = -0.012
