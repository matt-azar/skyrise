class_name HotelUnseenCat
extends HotelStory
## Mrs. Strand's cat, Biscuit. There is a bowl to fill, and a purr that is
## never quite where you look. The origin is under the bowl.

## Warm places, from the bowl: [x, y, z, ...].
@export var places: Array = [-1.3, 0.05, -3.0, -4.7, 0.62, -3.2, -2.9, 0.62, -4.9]

var full := false

var _milk: MeshInstance3D
var _bowl: Interactable
var _pet: Interactable
var _purr: AudioStreamPlayer3D
var _hush := 0.0
var _place := 0
var _busy := false


func _ready() -> void:
	_milk = cylinder(0.062, 0.004, Vector3(0, 0.032, 0), "#f6f1e4 r0.25")
	_bowl = handle("Fill the bowl", Vector3(0.24, 0.16, 0.2), Vector3(0.05, 0.08, 0), func(_by: Player) -> void: _fill())
	_pet = handle("Pet the cat", Vector3(0.42, 0.3, 0.42), Vector3.ZERO, func(_by: Player) -> void: _stroke())
	_purr = loop("loop_hotel_purr", Vector3.ZERO, -10.0, 5.0)
	begin_story()
	_go_to(0)
	_show_kept()


func _show_kept() -> void:
	full = bool(kept.get("full", false))
	_milk.visible = full
	_bowl.prompt = "It is full" if full else "Fill the bowl"


func _spot(i: int) -> Vector3:
	return Vector3(places[i * 3], places[i * 3 + 1], places[i * 3 + 2])


func _go_to(place: int) -> void:
	_place = place
	_pet.position = _spot(place) + Vector3(0, 0.12, 0)
	_purr.position = _pet.position


func _entered(_visit: bool) -> void:
	_go_to(randi_range(0, places.size() / 3 - 1))
	if count("petted") > 0 or full:
		_purr.play()
	if full:
		_wait_for_milk()


func _left() -> void:
	_purr.stop()


func _fill() -> void:
	if full:
		Captions.say(self, "Biscuit. The name is painted on the bowl.")
		return
	kept["full"] = true
	sound("hotel_slosh", Vector3.ZERO, -16.0, 1.4)
	_show_kept()
	_wait_for_milk()


## The bowl is only ever emptied behind the player's back.
func _wait_for_milk() -> void:
	if _busy:
		return
	_busy = true
	await pause(6.0)
	for i: int in 400:
		if not is_inside_tree() or not inside:
			break
		if not watched(Vector3(0, 0.05, 0)):
			kept["full"] = false
			_show_kept()
			sound("hotel_cat_bell", Vector3(0.1, 0.1, 0.1), -14.0)
			await pause(1.6)
			if inside:
				_go_to((_place + 1) % (places.size() / 3))
				_purr.play()
			break
		await pause(0.4)
	_busy = false


func _stroke() -> void:
	var times := tally("petted")
	if not _purr.playing:
		_purr.play()
	Captions.say(self, ["There is nothing here. It is warm, and purring.", "Something pushes its head into your hand.", "It turns around twice and lies down again.", "It has had enough."][(times - 1) % 4])
	if times % 4 == 0: # Off it goes.
		_purr.stop()
		sound("hotel_cat_bell", _pet.position, -12.0)
		await pause(1.4)
		if inside:
			_go_to((_place + 1) % (places.size() / 3))
			_purr.play()
