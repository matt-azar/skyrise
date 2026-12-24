class_name HauntedLinenChute
extends HauntedSleep
## A laundry chute to the cellar. What is dropped in really lands there. With
## empty hands you can listen.

const MOUTH := Vector3(0, 1.15, 0.05)
const HEARD: Array[String] = ["Cold air, coming up. It smells of soap and stone.", "Four floors down, something is being folded.", "You listen. You have the feeling it is listening back."]

var _flap: Node3D
var _voice: Voice
var _times := 0
var _busy := false


func _ready() -> void:
	_flap = pivot(Vector3(0, 0.94, 0.07))
	rounded(Vector3(0.46, 0.42, 0.022), 0.008, Vector3(0, 0.21, 0), "haunted_wood", _flap)
	rounded(Vector3(0.36, 0.32, 0.01), 0.004, Vector3(0, 0.21, 0.013), "haunted_wood", _flap)
	tube([Vector3(-0.06, 0.34, 0.012), Vector3(-0.05, 0.34, 0.04), Vector3(0.05, 0.34, 0.04), Vector3(0.06, 0.34, 0.012)] as Array[Vector3], 0.006, "haunted_brass", _flap)
	fuse(_flap)
	words("LINEN ONLY", 0.032, Vector3(0, 0.2, 0.019), Color("c8a860"), "deco", _flap)
	_voice = Voice.add_to(self, MOUTH)
	handle("Laundry chute", Vector3(0.48, 0.46, 0.12), MOUTH + Vector3(0, 0, 0.05), _on_used)


func _on_used(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var empty := Hands.of(player).item == null
	sound("hotel_hatch", MOUTH, -8.0, 0.85)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_flap, "rotation:x", 1.0, 0.3)
	var hands := Hands.of(player)
	if hands.item != null:
		var held := hands.give()
		sound("hotel_chute", MOUTH, -6.0, 0.9)
		Captions.say(self, "Down it goes. A long time later, it lands.")
		if house() != null:
			house().tell(&"chute", {"what": held.title})
		if not await pause(1.9):
			held.queue_free()
			return
		_land(held)
	elif _times == 1:
		_voice.speak(VOICES + "chute")
		await pause(3.0)
	else:
		say_next(HEARD, _times if _times == 0 else _times - 1)
		await pause(1.6)
	_times += 1 if empty else 0
	if not is_inside_tree():
		return
	create_tween().tween_property(_flap, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	_busy = false


## On the cellar floor, straight below.
func _land(held: Held) -> void:
	var floors := FloorManager.containing(self)
	if floors == null:
		held.queue_free()
		return
	var storeys := Building.storeys("haunted_house").size()
	var down := Building.lift("haunted_house", 2) - Building.lift("haunted_house", 0) if storeys > 2 else 0.0
	var dropped := Hands.Dropped.new(held)
	floors.floor_root.add_child(dropped)
	dropped.global_position = to_global(Vector3(0, 1.4, 0.7)) - Vector3(0, down, 0)
