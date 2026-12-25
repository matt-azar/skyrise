class_name LibHallRest
extends Prop
## A sloped rest for a book. It holds whatever the reader brings.

const SLOPE := Transform3D(Basis(Vector3.RIGHT, 0.6632), Vector3(0, 0.032, 0.085))

var volume: LibVolume

var _put: Interactable


func _ready() -> void:
	_put = handle("", Vector3(0.36, 0.2, 0.26), Vector3(0, 0.1, 0), _use)
	_tell()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if volume != null:
		var given := volume
		volume = null
		hands.take(given)
	elif hands.item is LibVolume:
		volume = hands.give() as LibVolume
		add_child(volume)
		volume.transform = SLOPE.translated_local(Vector3(0, 0, -volume.size.z / 2.0))
		Blocks.light_from_probes(volume)
	else:
		Captions.say(self, "You have no book to put on the rest.", 2.0)
		return
	sound("moby_library_shelve", Vector3.ZERO, -12.0, randf_range(0.9, 1.1))
	_tell()


func _tell() -> void:
	_put.prompt = "Take %s" % volume.title if volume != null else "Put a book on the rest"
