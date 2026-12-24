class_name HauntedFortune
extends HauntedAtticProp
## A wax fortune-teller in a glass case. For a penny from the saucer she turns
## her head, passes a hand over the cards and prints one. She knows who in the
## house still wants something.

const CARD := &"fortune"

var told := 0
var waiting := ""

var _head: Node3D
var _hand: Node3D
var _chest: Node3D
var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _slot: Interactable
var _tongue: Node3D
var _voice: Voice
var _busy := false
var _clock := 0.0
var _awake := 0.0


func _ready() -> void:
	remember()
	_chest = pivot(Vector3(0, 1.0, -0.12))
	_figure()
	_bulb = paint(Color("ffd08a"), 0.05)
	for x: float in [-0.3, 0.3]:
		part(HauntedShapes.sphere(Vector3.ONE * 0.05, _bulb, 12), Vector3(x, 1.93, 0.13))
	_light = lamp(Vector3(0, 1.78, 0.2), Color("ffb870"), 0.0, 1.7)
	_light.visible = false
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.3))
	for i: int in 5: # Pennies in the saucer.
		cylinder(0.014, 0.003, Vector3(0.52 + sin(i * 2.0) * 0.02, 0.795 + i * 0.003, 0.18 + cos(i * 3.0) * 0.02), "#8a5a34 r0.4 m0.8")
	handle("Give her a penny", Vector3(0.3, 0.5, 0.3), Vector3(0.42, 0.95, 0.28), func(_by: Player) -> void: ask())
	_tongue = pivot(Vector3(-0.24, 0.78, 0.31))
	box(Vector3(0.1, 0.004, 0.14), Vector3(0, 0, 0.03), "#efe4c8 r0.9", _tongue)
	_slot = handle("Take the card", Vector3(0.22, 0.2, 0.24), Vector3(-0.24, 0.8, 0.36), _take)
	_show_card()
	set_process(false)


func _figure() -> void:
	var wax := "#dcb894 r0.35"
	lathe([Vector2(0.24, 0), Vector2(0.23, 0.12), Vector2(0.21, 0.26), Vector2(0.2, 0.34), Vector2(0.1, 0.41), Vector2(0.055, 0.45)], Vector3.ZERO, "haunted_velvet_plum", _chest).scale.z = 0.7
	for i: int in 9: # A shawl with a fringe of coins.
		var angle := -1.25 + i * 0.31
		cylinder(0.014, 0.003, Vector3(sin(angle) * 0.215, 0.25 - cos(angle) * 0.04, cos(angle) * 0.158), "haunted_brass", _chest).rotation.x = PI / 2.0
	_head = pivot(Vector3(0, 0.44, 0), _chest)
	thing("res://art/models/marble_bust_01/marble_bust_01.gltf", Vector3(0, -0.27, 0.0), 0.0, 1.0, _head)
	for mesh: Node in _head.find_children("*", "MeshInstance3D", true, false):
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color("d8b28c")
		skin.roughness = 0.38
		(mesh as MeshInstance3D).material_override = skin
	lathe([Vector2(0.115, 0), Vector2(0.135, 0.04), Vector2(0.12, 0.1), Vector2(0.06, 0.13), Vector2(0, 0.135)], Vector3(0, 0.16, -0.03), "haunted_velvet_green", _head)
	ball(0.018, Vector3(0, 0.2, 0.105), "#8a1c2c r0.1 m0.3", _head)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.2, 0.3, 0), Vector3(side * 0.27, 0.1, 0.1), Vector3(side * 0.13, 0.03, 0.27)], 0.045, "haunted_velvet_plum", _chest)
	for side: float in [-1.0, 1.0]:
		var hand := pivot(Vector3(side * 0.13, 0.03, 0.28), _chest)
		part(HauntedShapes.sphere(Vector3(0.055, 0.03, 0.08), Blocks.material(wax), 12), Vector3.ZERO, hand)
		for i: int in 4:
			tube([Vector3(-0.018 + i * 0.012, 0, 0.03), Vector3(-0.02 + i * 0.013, 0.004, 0.06), Vector3(-0.022 + i * 0.014, -0.012, 0.085)], 0.006, wax, hand)
		if side < 0.0:
			_hand = hand
	for i: int in 5:
		var card := box(Vector3(0.05, 0.002, 0.08), Vector3(-0.13 + i * 0.065, -0.018, 0.35), "#8a2030 r0.6" if i != 2 else "#efe4c8 r0.8", _chest)
		card.rotation.y = 0.12 * (i - 2)


func ask() -> void:
	if _busy:
		return
	if not waiting.is_empty():
		Captions.say(self, "Your card is in the slot.")
		return
	_busy = true
	sound("hotel_coin", Vector3(0.4, 0.95, 0.3), -8.0)
	_light.visible = true
	set_process(true)
	fact("haunted_attic_fortune")
	var act := create_tween().set_trans(Tween.TRANS_SINE)
	act.tween_property(self, ^"_awake", 1.0, 0.8)
	act.tween_callback(sound.bind("haunted_attic_gears", Vector3(0, 0.9, 0), -10.0))
	act.tween_callback(func() -> void: _voice.speak("haunted_attic/fortune_%d" % (told % 3 + 1)))
	act.tween_property(_hand, ^"position:x", 0.1, 1.5)
	act.parallel().tween_property(_hand, ^"position:y", 0.09, 0.7)
	act.tween_property(_hand, ^"position:x", -0.13, 1.5)
	act.tween_property(_hand, ^"position:y", 0.03, 0.4)
	act.tween_interval(0.5)
	act.tween_callback(_print)
	act.tween_interval(1.4)
	act.tween_property(self, ^"_awake", 0.0, 1.5)
	act.tween_callback(func() -> void:
		_busy = false
		_light.visible = false
		set_process(false))


## Every other card is about somebody who is not at rest.
func fortune() -> String:
	var hints := words_hints()
	var at_home := house()
	if told % 2 == 0 and at_home != null:
		var left: Array = hints.keys().filter(func(id: String) -> bool: return not at_home.is_rested(id))
		if not left.is_empty():
			return String(hints[left[(told / 2) % left.size()]])
	var all := words_for("fortunes")
	return String(all[(told * 5 + 3) % all.size()])


func _print() -> void:
	waiting = fortune()
	told += 1
	sound("haunted_attic_card", _tongue.position, -6.0)
	_show_card()


func _show_card() -> void:
	_tongue.visible = not waiting.is_empty()
	allow(_slot, not waiting.is_empty())


func _take(by: Player) -> void:
	var held := Held.new(CARD, "Fortune card", Vector3(0.12, 0.004, 0.19))
	var flat := pivot(Vector3(0, 0.002, 0), held)
	flat.rotation.x = -PI / 2.0
	sheet(Vector2(0.13, 0.2), Blocks.material("#e9dcb8 r0.9"), Vector3.ZERO, flat)
	for y: float in [0.089, -0.089]:
		sheet(Vector2(0.112, 0.0015), Blocks.material("#7a2030 r0.9"), Vector3(0, y, 0.0006), flat)
	words("YOUR FORTUNE", 0.013, Vector3(0, 0.074, 0.001), Color("7a2030"), "deco", flat)
	var text := words(waiting, 0.0118, Vector3(0, -0.004, 0.001), Color("2c2220"), "serif", flat)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.width = 0.105 / text.pixel_size
	words("No. %d" % (told + 64), 0.01, Vector3(0, -0.078, 0.001), Color("7a2030"), "serif", flat)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.32), Vector3(0.08, -0.08, -0.3))
	Hands.of(by).take(held)
	waiting = ""
	_show_card()
	sound("page", _tongue.position, -14.0, 1.3)


func _process(delta: float) -> void:
	_clock += delta
	_light.light_energy = _awake * 0.8 * (0.92 + 0.08 * sin(_clock * 13.0))
	_bulb.emission_energy_multiplier = 0.05 + _awake * 3.0
	_chest.position.y = 1.0 + sin(_clock * 1.8) * 0.005 * _awake
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var at := to_local(player.camera.global_position) - Vector3(0, 1.5, 0)
		_head.rotation.y = lerp_angle(_head.rotation.y, clampf(atan2(at.x, at.z), -0.8, 0.8) * _awake, 1.0 - exp(-delta * 2.2))
	_head.rotation.x = 0.16 * (1.0 - _awake)


func capture() -> Variant:
	return [told, waiting]


func restore(state: Variant) -> void:
	told = int(state[0])
	waiting = String(state[1])
	_show_card()
