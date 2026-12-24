extends Prop
## A chest for things that Rome did not have and the play does: a clock that strikes, hats,
## a book with pages, a chimney pot and a nightcap.

const S := "rome_tiring_"

var _lid: Node3D
var _open := false
var _use: Interactable
var _things: Array[Interactable] = []
var _voice: Voice
var _hand: Node3D
var _worn: Dictionary[String, MeshInstance3D] = {}
var _heights: Dictionary[MeshInstance3D, float] = {} # Where each thing lies with the lid up. Under it, they are packed lower.


func _ready() -> void:
	add_to_group(RomeTiringWorn.GROUP)
	_lid = pivot(Vector3(0, 0.56, -0.32))
	var lid: Array = [[RomeTiringShapes.block(1.3, 0.05, 0.66), Vector3(0, 0.025, 0.33), "#5f3a20"]]
	for x: float in [-0.5, 0.0, 0.5]:
		lid.append([RomeTiringShapes.block(0.05, 0.058, 0.67), Vector3(x, 0.025, 0.33), "#34322f"])
	part(RomeTiringShapes.joined(lid), Vector3.ZERO, _lid)
	_use = handle("Open the chest of errors", Vector3(1.32, 0.12, 0.7), Vector3(0, 0.58, 0.02), _toggle)
	handle("Read the lid", Vector3(1.2, 0.5, 0.05), Vector3(0, 0.3, 0.35), func(_player: Player) -> void: Captions.say(self, "Painted on the front: NOT IN ROME. IN THE PLAY."))
	words("NOT IN ROME", 0.085, Vector3(0, 0.36, 0.337), Color("e0cd9c"), "serif_bold")
	words("in the play", 0.07, Vector3(0, 0.26, 0.337), Color("e0cd9c"), "hand")
	var clock: Array = [[RomeTiringShapes.block(0.26, 0.4, 0.15), Vector3(0, 0.2, 0), "#7a4a26"], [RomeTiringShapes.block(0.3, 0.03, 0.18), Vector3(0, 0.41, 0), "#5a3418"], [RomeTiringShapes.rod(0.1, 0.01, -1.0, 28), RomeTiringShapes.at(0, 0.26, 0.078, Vector3(90, 0, 0)), "#e9dcba"], [RomeTiringShapes.ball(0.1, 0.09, 0.1, 14), Vector3(0, 0.46, 0), "#b8923f"]]
	for i: int in 12:
		clock.append([RomeTiringShapes.block(0.007, 0.02 if i % 3 else 0.03, 0.003), RomeTiringShapes.at(sin(TAU * i / 12.0) * 0.082, 0.26 + cos(TAU * i / 12.0) * 0.082, 0.085, Vector3(0, 0, -30.0 * i)), "#2a201a"])
	var box := part(RomeTiringShapes.joined(clock), Vector3(-0.44, 0.24, -0.05))
	_hand = pivot(Vector3(0, 0.26, 0.088), box)
	part(RomeTiringShapes.joined([[RomeTiringShapes.block(0.01, 0.075, 0.004), Vector3(0, 0.03, 0), "#1b1613"]]), Vector3.ZERO, _hand)
	_hand.rotation.z = -PI / 2.0
	_thing("Make the clock strike", Vector3(0.28, 0.5, 0.24), Vector3(-0.44, 0.52, -0.02), _strike)
	_wearable("top", Vector3(-0.13, 0.42, 0.06), Vector3(0.05, 0.2, 0))
	var book := part(RomeTiringGoods.item("book"), Vector3(0.14, 0.4, 0.12))
	book.rotation = Vector3(0.25, 0.3, 0)
	_thing("Open the book with pages", Vector3(0.22, 0.2, 0.26), Vector3(0.14, 0.47, 0.13), func(_player: Player) -> void:
		sound("page", Vector3(0.1, 0.5, 0), -4.0)
		_voice.speak("rome_tiring/leaf"))
	_wearable("pot", Vector3(0.45, 0.5, -0.08), Vector3(0, 0, 0.12))
	_wearable("nightcap", Vector3(0.38, 0.4, 0.2), Vector3(0.1, 0.5, 0))
	_voice = Voice.add_to(self, Vector3(0, 0.8, 0.2))
	for thing: MeshInstance3D in [box, book, _worn["top"], _worn["pot"], _worn["nightcap"]] as Array[MeshInstance3D]:
		_heights[thing] = thing.position.y
	remember()
	_show(false)
	show_clothes()


func _thing(prompt: String, size: Vector3, at: Vector3, action: Callable) -> Interactable:
	var made := handle(prompt, size, at, action)
	_things.append(made)
	return made


func _wearable(id: String, at: Vector3, turned: Vector3) -> void:
	var made := part(RomeTiringClothes.hat(id), at)
	made.rotation = turned
	_worn[id] = made
	var use_it := _thing("", Vector3(0.27, 0.3, 0.24), at + Vector3(0, 0.02, 0.02), func(player: Player) -> void:
		sound(S + "cloth" if id != "pot" else S + "pound", at, -8.0)
		RomeTiringWorn.change(player, id))
	made.set_meta(&"use", use_it)


func show_clothes() -> void:
	for id: String in _worn:
		var on := RomeTiringWorn.hat_on(self) == id
		_worn[id].visible = not on
		(_worn[id].get_meta(&"use") as Interactable).prompt = ("Put back " if on else "Try on ") + String(RomeTiringClothes.HATS[id][1])


func _toggle(_player: Player) -> void:
	_show(not _open)
	sound(S + "lid", Vector3(0, 0.6, 0), -4.0)


func _show(now: bool) -> void:
	_open = now
	_use.prompt = "Shut the chest" if now else "Open the chest of errors"
	for use_it: Interactable in _things:
		use_it.enabled = now
		use_it.collision_layer = Interactable.LAYER if now else 0
	(_use.get_child(0) as CollisionShape3D).position = Vector3(0, 0.22, -0.4) if now else Vector3.ZERO
	var tween := create_tween()
	tween.tween_property(_lid, "rotation:x", -1.75 if now else 0.0, 0.8 if is_node_ready() else 0.0).set_trans(Tween.TRANS_SINE)
	for thing: MeshInstance3D in _heights:
		tween.parallel().tween_property(thing, "position:y", _heights[thing] - (0.0 if now else 0.21), 0.6 if is_node_ready() else 0.0).set_trans(Tween.TRANS_SINE)


func _strike(_player: Player) -> void:
	for i: int in 3:
		get_tree().create_timer(i * 0.95, false).timeout.connect(func() -> void: sound(S + "clock", Vector3(-0.44, 0.7, 0), -3.0))
	var tween := _hand.create_tween()
	tween.tween_property(_hand, "rotation:z", _hand.rotation.z - TAU, 2.6).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.5)
	tween.tween_callback(func() -> void: _voice.speak("rome_tiring/clock"))


func capture() -> Dictionary:
	return {"open": _open}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("open", false)))
