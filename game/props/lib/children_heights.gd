class_name LibChildrenHeights
extends Prop
## The door post where children have been measured since 1911. The player can be, too.
## The origin is on the floor against the wall, and it faces +Z.

const TALL := 3.72
## Name, day and meters, in the order they were written.
const MARKS: Array[Array] = [
	["Nora", "1912", 1.02, "3a3430"], ["Walter", "1919", 1.335, "27477f"], ["Edwin", "1931", 3.55, "3a3430"], ["Ruth", "1940", 0.94, "27477f"], ["Sal", "1947", 1.43, "3a3430"],
	["Nora", "1958", 1.17, "3a3430"], ["June", "1963", 1.38, "a33a2c"], ["Bea", "1963", 1.24, "a33a2c"], ["Priya", "1994", 1.09, "3f6b4c"], ["Ned", "1999", 1.29, "a33a2c"]]
const CROWN := 0.11 ## From the eyes to the top of the head.

var own: Array = [] ## The player's marks, in meters.

var _own: Node3D


func _ready() -> void:
	remember()
	box(Vector3(0.24, TALL, 0.018), Vector3(0, TALL / 2 + 0.02, 0.009), "#e2d6b8 r0.7")
	for x: float in [-0.13, 0.13]:
		box(Vector3(0.022, TALL + 0.04, 0.03), Vector3(x, TALL / 2 + 0.02, 0.015), "lib_oak_loose")
	var ticks: Array[Array] = []
	for i: int in int(TALL / 0.05):
		var long := 0.05 if i % 10 == 0 else (0.032 if i % 2 == 0 else 0.018)
		ticks.append([Ironwork.box(Vector3(long, 0.0025, 0.001), 0.0, "#6a5a44 r0.8"), Vector3(-0.118 + long / 2, 0.02 + i * 0.05, 0.0186)])
	part(Ironwork.join(ticks, "lib_children_ticks"), Vector3.ZERO)
	var last: Dictionary = {}
	for one: Array in MARKS:
		var key := snappedf(one[2], 0.01)
		var row := int(last.get(key, 0))
		last[key] = row + 1
		_write("%s  %s" % [one[0], one[1]], one[2], Color(String(one[3])), self, row)
	_own = pivot(Vector3.ZERO)
	handle("Be measured", Vector3(0.3, 1.3, 0.06), Vector3(0, 1.25, 0.03), measure)


func _write(text: String, high: float, color: Color, parent: Node3D, row := 0) -> void:
	if row == 0:
		box(Vector3(0.19, 0.003, 0.001), Vector3(0.02, high, 0.0188), "#%s r0.8" % color.to_html(false), parent)
	var label := words(text, 0.027, Vector3(0.02, high + 0.016 + row * 0.024, 0.0195), color, "hand", parent)
	label.rotation.z = 0.02 * sin(high * 40.0 + row)


## Marks the top of the player's head.
func measure(player: Player) -> void:
	var high := player.camera.global_position.y - global_position.y + CROWN
	own.append(snappedf(high, 0.001))
	while own.size() > 3:
		own.pop_front()
	sound("lib_children_pencil", Vector3(0, high, 0.05), -7.0)
	var inches := roundi(high / 0.0254)
	Captions.say(self, "You are %d feet %d inches tall." % [inches / 12, inches % 12], 3.0)
	_show()


func _show() -> void:
	for old: Node in _own.get_children():
		old.queue_free()
	var last: Dictionary = {}
	for high: float in own:
		var key := snappedf(high, 0.02)
		var row := int(last.get(key, 0))
		last[key] = row + 1
		_write("You", high, Color("3f6b4c"), _own, row)


func capture() -> Variant:
	return own


func restore(state: Variant) -> void:
	own = []
	for one: Variant in state:
		own.append(float(one))
	_show()
