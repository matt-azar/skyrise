extends Prop
## A cat's bed that is always warm. Hang a tag on the collar, and now and then
## something small jingles about between the shelves.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const EARSHOT := 12.0

## Where the collar has been heard, from the bed.
@export var walks: Array = []

var tag := ""

var _purr: AudioStreamPlayer3D
var _collar: Interactable
var _left := 0.0
var _next := 20.0
var _shown: Node3D


func _ready() -> void:
	remember()
	var ring: Array[Vector3] = []
	for i: int in 17:
		ring.append(Vector3(cos(TAU * i / 16.0) * 0.055, 0, sin(TAU * i / 16.0) * 0.055))
	var hook := pivot(Vector3(0.42, 0.26, 0.0))
	hook.rotation.x = PI / 2
	tube(ring, 0.007, "#a83c50 r0.6", hook)
	_shown = pivot(Vector3(0.42, 0.185, 0.0))
	handle("Feel the cushion", Vector3(0.56, 0.2, 0.44), Vector3(0, 0.1, 0), _feel)
	_collar = handle("Look at the collar", Vector3(0.18, 0.28, 0.14), Vector3(0.42, 0.22, 0), _on_collar)
	_purr = loop("loop_mall_purr", Vector3(0, 0.12, 0), -60.0, 9.0)


func capture() -> String:
	return tag


func restore(state: Variant) -> void:
	tag = String(state)
	_show()


func _feel(_player: Player) -> void:
	_left = 7.0
	_purr.play()
	Captions.say(self, "Warm." if tag.is_empty() else "Warm. There is a dent the shape of %s." % tag)


func _on_collar(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == &"pet_tag":
		tag = String(held.data.get("name", "FOLIO"))
		Hands.of(player).discard()
		sound("mall_jingle", _collar.position, -4.0)
		_show()
		_next = 6.0
		Facts.put("mall_east16.tag", tag)
		Captions.say(self, "It fits. The collar is somehow warm as well.")
	else:
		Captions.say(self, "A small red collar, with nothing hanging from it." if tag.is_empty() else "The tag says %s." % tag)


func _show() -> void:
	for old: Node in _shown.get_children():
		old.queue_free()
	if tag.is_empty():
		return
	cylinder(0.022, 0.003, Vector3.ZERO, "brass", _shown).rotation.x = PI / 2
	words(tag, 0.009, Vector3(0, 0, 0.0025), Color("2a1c14"), "bold", _shown)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_purr.volume_db = linear_to_db(clampf(minf(_left / 2.0, (7.0 - _left) / 0.8), 0.001, 1.0)) - 6.0
		if _left <= 0.0:
			_purr.stop()
	if tag.is_empty() or walks.is_empty() or not Stock.near(self, EARSHOT):
		return
	_next -= delta
	if _next < 0.0:
		_next = randf_range(18.0, 40.0)
		var from: Array = walks.pick_random()
		var at := Vector3(from[0], from[1], from[2])
		for i: int in 3:
			sound("mall_jingle", at + Vector3(randf_range(-0.4, 0.4), 0, 0) * i, -13.0 - i * 3.0, randf_range(0.95, 1.1))
			await get_tree().create_timer(0.45, false).timeout
