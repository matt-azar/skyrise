extends PenthouseRoom
## Two basins side by side, each with a hot and a cold tap, and one cake of soap.

const HOT := &"penthouse_hot_water"
const TOP := 0.86
const APART := 0.42

var _streams: Array[MeshInstance3D] = []
var _hiss: Array[AudioStreamPlayer3D] = []
var _handles: Array[Interactable] = []
var _on: Array[bool] = [false, false, false, false] # Hot and cold, left then right.
var _soap: Node3D
var _dish: Interactable


func _ready() -> void:
	for sink: int in 2:
		var x := (sink * 2 - 1) * APART
		var stream := cylinder(0.008, 0.16, Vector3(x, TOP + 0.13, -0.035), "#d8ecf4 r0.05 a0.5")
		stream.hide()
		_streams.append(stream)
		_hiss.append(loop("loop_water_tap", Vector3(x, TOP + 0.1, 0), -14.0, 9.0))
		for side: int in 2:
			var at := Vector3(x + (side * 2 - 1) * 0.12, TOP + 0.055, -0.2)
			var cross := pivot(at)
			for turn: int in 2:
				rounded(Vector3(0.062, 0.012, 0.012), 0.005, Vector3.ZERO, "pent_brass", cross).rotation.y = turn * PI / 2.0
			cylinder(0.013, 0.008, Vector3(0, 0.009, 0), "#efe6d0 r0.3", cross)
			merge_parts(cross)
			words("HC"[side], 0.012, at + Vector3(0, 0.0145, 0), Color("6a2a1c") if side == 0 else Color("24405a"), "deco").rotation.x = -PI / 2.0
			var number := sink * 2 + side
			_handles.append(handle("", Vector3(0.09, 0.09, 0.09), at, func(_player: Player) -> void:
				sound(S + "tap", at, -12.0, 1.1)
				create_tween().tween_property(cross, "rotation:y", cross.rotation.y + (1.2 if not _on[number] else -1.2), 0.25)
				_turn(number)))
	_soap = pivot(Vector3(0, TOP + 0.024, 0.02))
	_soap.add_child(_bar())
	_dish = handle("Take the soap", Vector3(0.13, 0.08, 0.1), Vector3(0, TOP + 0.03, 0.02), _use_dish)
	_show()


## Fills a cup, if that is what is being held.
func _turn(number: int) -> void:
	_on[number] = not _on[number]
	var held := Hands.carried(self)
	if _on[number] and held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Captions.say(self, "Filled to the top.")
	_show()


func _show() -> void:
	for sink: int in 2:
		var flow := int(_on[sink * 2]) + int(_on[sink * 2 + 1])
		_streams[sink].visible = flow > 0
		_streams[sink].scale = Vector3(0.7 + 0.35 * flow, 1, 0.7 + 0.35 * flow)
		if flow > 0 and not _hiss[sink].playing:
			_hiss[sink].play()
		elif flow == 0:
			_hiss[sink].stop()
	for i: int in 4:
		_handles[i].prompt = ("Turn off the %s tap" if _on[i] else "Turn on the %s tap") % ["hot", "cold"][i % 2]
	if _on[0] or _on[2]:
		add_to_group(HOT)
	elif is_in_group(HOT):
		remove_from_group(HOT)


func _bar() -> Node3D:
	var bar := Node3D.new()
	rounded(Vector3(0.078, 0.028, 0.05), 0.012, Vector3(0, 0.014, 0), "#a9bfa8 r0.35", bar)
	words("V", 0.026, Vector3(0, 0.029, 0), Color("7d977c"), "deco", bar).rotation.x = -PI / 2.0
	return bar


func _use_dish(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"soap":
		hands.discard()
		_soap.show()
		_dish.prompt = "Take the soap"
		sound(S + "glass", _soap.position, -14.0)
		return
	if not _soap.visible: # It was put down somewhere else.
		Captions.say(self, "An empty dish, still wet.")
		return
	_soap.hide()
	_dish.prompt = "Put back the soap"
	var soap := Held.new(&"soap", "Soap", Vector3(0.08, 0.03, 0.05))
	soap.add_child(_bar())
	soap.verb = "Smell"
	soap.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.15, -0.17, -0.38))
	soap.on_use = func(by: Player) -> void:
		if _on.has(true) and near(1.6):
			Captions.say(by, "It lathers. Your hands were already clean.")
			Sounds.play(by.camera, S + "cloth", Vector3(0, -0.2, -0.3), -10.0, 1.4)
		else:
			Captions.say(by, ["Cedar and lime.", "Somebody else's clean shirt.", "The V has hardly worn down at all."].pick_random())
	hands.take(soap)
	sound(S + "piece_up", _dish.position, -10.0)
