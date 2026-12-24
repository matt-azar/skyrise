class_name HotelBallTrunk
extends Prop
## A trunk of stage props. The lid opens, and what is inside can be used.

var is_open := false

var _lid: Node3D
var _latch: Interactable
var _inside: Array[Interactable] = []


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.5, -0.28))
	rounded(Vector3(1.0, 0.14, 0.56), 0.05, Vector3(0, 0.07, 0.28), "#3a2a20 r0.6", _lid)
	for x: float in [-0.38, 0.0, 0.38]:
		rounded(Vector3(0.05, 0.15, 0.575), 0.05, Vector3(x, 0.07, 0.28), "hotel_brass", _lid)
	_latch = handle("Open the trunk", Vector3(1.0, 0.2, 0.2), Vector3(0, 0.5, 0.26), func(_player: Player) -> void: _swing(not is_open))
	var wand := pivot(Vector3(0.18, 0.4, 0.05))
	wand.rotation.y = 0.5
	_wand(wand)
	_inside.append(handle("Take the magic wand", Vector3(0.36, 0.1, 0.12), Vector3(0, 0.03, 0), _take_wand, wand))
	var skull := pivot(Vector3(-0.28, 0.38, -0.08))
	ball(0.075, Vector3(0, 0.08, 0), "#e2d8bc r0.7", skull)
	rounded(Vector3(0.075, 0.05, 0.08), 0.02, Vector3(0, 0.02, 0.03), "#e2d8bc r0.7", skull)
	for x: float in [-0.027, 0.027]:
		ball(0.018, Vector3(x, 0.075, 0.062), "#1a1614 r0.9", skull)
	_inside.append(handle("Ask the skull", Vector3(0.17, 0.18, 0.17), Vector3(0, 0.07, 0), func(_player: Player) -> void: _ask(skull), skull))
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_latch.prompt = "Close the trunk" if now else "Open the trunk"
	for thing: Interactable in _inside:
		thing.collision_layer = Interactable.LAYER if now else 0
	var turn := -1.75 if now else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	sound("door_open" if now else "door_close", Vector3(0, 0.5, 0), -10.0, 0.8)
	create_tween().tween_property(_lid, "rotation:x", turn, 0.7).set_trans(Tween.TRANS_SINE)


func _ask(skull: Node3D) -> void:
	sound("click", skull.position, -8.0, 0.7)
	var nod := create_tween()
	nod.tween_property(skull, "rotation:x", 0.25, 0.12)
	nod.tween_property(skull, "rotation:x", 0.0, 0.3)
	Captions.say(self, ["Plaster. The teeth are real.", "It has the first line of every play written inside.", "It looks the other way.", "On the bottom: PROPERTY OF THE LAST ACT."].pick_random())


func _wand(parent: Node3D) -> void:
	for piece: Array in [[0.28, 0.0, "#141418 r0.25"], [0.04, 0.15, "#efe8d6 r0.4"], [0.04, -0.15, "#efe8d6 r0.4"]]:
		var stick := cylinder(0.008, piece[0], Vector3(piece[1], 0.01, 0), piece[2], parent)
		stick.rotation.z = PI / 2.0


func _take_wand(player: Player) -> void:
	if Hands.has(self, "wand"):
		return
	var wand := Held.new(&"wand", "Magic wand", Vector3(0.34, 0.03, 0.03))
	_wand(wand)
	wand.verb = "Wave"
	wand.pose = Transform3D(Basis.from_euler(Vector3(0.3, 1.9, 0.5)), Vector3(0.2, -0.18, -0.4))
	wand.on_use = func(by: Player) -> void:
		var waves := int(wand.data.get("waves", 0)) + 1
		wand.data["waves"] = waves
		Sounds.play(by, "right", Vector3(0, 1.4, 0), -14.0, 1.2)
		var hats := by.get_tree().get_nodes_in_group(&"hotel_ball_restless")
		if waves % 3 == 0 and not hats.is_empty():
			for thing: Node in hats:
				if Hotel.of(by) != null and not Hotel.of(by).is_watched((thing as Node3D).global_position + Vector3.UP * 0.5):
					thing.call(&"shift")
			Captions.say(by, "Something scrapes across a floor, somewhere behind you.")
		else:
			Captions.say(by, "Nothing happens here." if waves % 3 == 1 else "Nothing happens here either.")
	Hands.of(player).take(wand)
