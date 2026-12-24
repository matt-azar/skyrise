class_name TrickCan
extends Prop
## The can with the film from the trick stage. Take it down to the projector.

var _can: Node3D
var _take: Interactable


func _ready() -> void:
	_can = pivot(Vector3.ZERO)
	_can.add_child(Reels.can(Theater.TRICK))
	_can.visible = false
	_take = handle("Take the trick film", Vector3(0.4, 0.14, 0.4), Vector3(0, 0.05, 0), _on_taken)
	Blocks.light_from_probes(self)


func _process(_delta: float) -> void:
	var film := TrickFilm.of(self)
	var ready_now := film != null and film.has_film()
	_can.visible = ready_now
	_take.prompt = "Take the trick film" if ready_now else "Nothing filmed yet"


func _on_taken(player: Player) -> void:
	if not _can.visible:
		sound("film_can", Vector3.UP * 0.1, -14.0, 1.2)
		return
	sound("film_can", Vector3.UP * 0.1, -4.0)
	Hands.of(player).take(Reels.held(Theater.TRICK))
