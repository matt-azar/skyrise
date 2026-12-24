class_name RestBarBack
extends Prop
## The back bar: eight bottles to lift, smell and pour, two small glasses, two deep
## drawers and a speaking tube to the cellar. The room is at +Z.

const FACTS := "res://data/restaurant/bar_bottles.json"
const TOP := 0.9
const SPOTS: Array[float] = [-1.5, -1.3, -1.1, -0.86, 0.86, 1.1, 1.3, 1.5]
const GLASSES: Array[float] = [-0.2, 0.2]
const TUBE_AT := Vector3(0.585, 1.2, 0.13)
const CALLS: Array[String] = ["tube_1", "tube_2", "tube_3", "tube_4"]

var out: Array = [] ## Bottles that are not in their places.
var drawers := {"left": false, "right": false}
var poured: Array = ["", ""] ## What stands in the two small glasses.
var calls := 0

var _bottles: Array = []
var _shown: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _drawer: Dictionary[String, Node3D] = {}
var _drawer_handle: Dictionary[String, Interactable] = {}
var _glasses: Array[HotelGlass] = []
var _voice: Voice
var _busy := false


func _ready() -> void:
	remember()
	_bottles = Building.read_json(FACTS).bottles
	for i: int in _bottles.size():
		var facts: Dictionary = _bottles[i]
		var place := Vector3(SPOTS[i], TOP, 0.3)
		_shown[facts.id] = pivot(place)
		_draw(facts, _shown[facts.id])
		_handles[facts.id] = handle("", Vector3(0.15, 0.34, 0.15), place + Vector3(0, 0.17, 0), func(player: Player) -> void: _use_bottle(player, facts))
	await FloorManager.breathe(self)
	rounded(Vector3(0.62, 0.012, 0.2), 0.005, Vector3(0, TOP + 0.006, 0.33), "#c9c8c2 r0.22 m0.95")
	for i: int in 2:
		var glass := HotelGlass.new("rocks")
		glass.scale = Vector3.ONE * 0.78
		glass.position = Vector3(GLASSES[i], TOP + 0.012, 0.33)
		add_child(glass)
		_glasses.append(glass)
		handle("A small glass", Vector3(0.12, 0.13, 0.12), glass.position + Vector3(0, 0.05, 0), func(player: Player) -> void: use_glass(player, i))
	_build_drawer("left", -0.87)
	_build_drawer("right", 0.29)
	_build_tube()
	_show()
	Blocks.light_from_probes(self)


func _draw(facts: Dictionary, to: Node3D) -> void:
	const OUTLINES: Array[Array] = [
		[Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.01), Vector2(0.038, 0.17), Vector2(0.014, 0.225), Vector2(0.013, 0.29), Vector2(0, 0.292)],
		[Vector2(0, 0), Vector2(0.044, 0), Vector2(0.047, 0.02), Vector2(0.05, 0.12), Vector2(0.03, 0.165), Vector2(0.013, 0.185), Vector2(0.013, 0.24), Vector2(0, 0.242)],
		[Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.01), Vector2(0.03, 0.22), Vector2(0.012, 0.25), Vector2(0.012, 0.31), Vector2(0, 0.312)],
		[Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.05), Vector2(0.036, 0.11), Vector2(0.014, 0.15), Vector2(0.014, 0.23), Vector2(0.018, 0.245), Vector2(0, 0.25)],
	]
	var outline: Array[Vector2] = []
	outline.assign(OUTLINES[int(facts.shape)])
	lathe(outline, Vector3.ZERO, String(facts.glass) + " r0.07 g0.1", to)
	var tall := outline[-1].y
	cylinder(0.0115, 0.022, Vector3(0, tall + 0.008, 0), "#b48a5a r0.9", to)
	var wide := outline[3].x
	var at := 0.1 if int(facts.shape) != 3 else 0.055
	if int(facts.shape) == 3: # The label of a round bottle hangs on a chain.
		rounded(Vector3(0.052, 0.024, 0.002), 0.0008, Vector3(0, 0.105, 0.043), RestDish.GILT, to).rotation.x = -0.55
		var tag := words(String(facts.name), 0.0095, Vector3(0, 0.106, 0.0455), Color("2a1c14"), "serif_italic", to)
		tag.rotation.x = -0.55
	else:
		rounded(Vector3(0.06, 0.066, 0.004), 0.0015, Vector3(0, at, wide - 0.001), "#e9dfc2 r0.9", to)
		var label := words(String(facts.name).replace(" ", "\n"), 0.0115, Vector3(0, at, wide + 0.0015), Color("14464c"), "deco", to)
		label.line_spacing = -10.0
		label.visibility_range_end = 5.0


## The mouth of a bottle, from its foot.
func _tall(facts: Dictionary) -> float:
	return [0.292, 0.242, 0.312, 0.25][int(facts.shape)] + 0.02


func _use_bottle(player: Player, facts: Dictionary) -> void:
	var hands := Hands.of(player)
	var id := String(facts.id)
	if hands.item != null and hands.item.id == StringName("bar_bottle:" + id):
		hands.discard()
		out.erase(id)
		sound("hotel_clink", _shown[id].position, -18.0, 0.6)
	elif out.has(id):
		Captions.say(self, "The place for the %s. There is a ring in the dust." % String(facts.name).to_lower())
	else:
		out.append(id)
		sound("hotel_clink", _shown[id].position, -20.0, 0.7)
		_give(player, facts)
	_show()


func _give(player: Player, facts: Dictionary) -> void:
	var held := Held.new(StringName("bar_bottle:" + String(facts.id)), String(facts.name), Vector3(0.1, _tall(facts), 0.1))
	_draw(facts, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.25, -0.08)), Vector3(0.21, -0.36, -0.5))
	held.verb = "Smell"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "restaurant_bar_cork", Vector3(0.1, -0.1, -0.3), -12.0)
		Captions.say(by, String(facts.smell))
	Hands.of(player).take(held)


func use_glass(player: Player, i: int) -> void:
	if _busy:
		return
	var hands := Hands.of(player)
	var carried := String(hands.item.id) if hands.item != null else ""
	if not String(poured[i]).is_empty():
		if carried.begins_with("bar_bottle:"):
			Captions.say(self, "One thing at a time. This glass is full.")
			return
		var facts := _facts(poured[i])
		poured[i] = ""
		RestBarDrink.hand(player, "rocks", String(facts.name), String(facts.taste), Color(String(facts.liquid)))
		_show()
	elif carried.begins_with("bar_bottle:"):
		_pour(player, _facts(carried.get_slice(":", 1)), i)
	elif carried == "empty_glass":
		hands.discard()
		sound("hotel_clink", _glasses[i].position, -16.0)
		Captions.say(self, "Rinsed, dried and back where it was.")
	else:
		Captions.say(self, "A clean glass. It wants a bottle.")


func _pour(player: Player, facts: Dictionary, i: int) -> void:
	_busy = true
	var held := Hands.of(player).item
	held.hide()
	var bottle := pivot(Vector3.ZERO)
	_draw(facts, bottle)
	Blocks.light_from_probes(bottle)
	var tilt := Basis(Vector3.BACK, 1.75)
	var mouth := _glasses[i].position + Vector3(0.005, 0.1, 0)
	bottle.transform = Transform3D(tilt, mouth - tilt.y * _tall(facts))
	var speaker := loop("loop_restaurant_bar_trickle", mouth, -10.0, 8.0)
	speaker.play()
	var color := Color(String(facts.liquid))
	var tween := create_tween()
	tween.tween_method(func(amount: float) -> void: _glasses[i].fill(amount, color), 0.0, 0.9, 1.1)
	await tween.finished
	speaker.queue_free()
	bottle.queue_free()
	if is_instance_valid(held):
		held.show()
	poured[i] = facts.id
	_busy = false
	_show()


func _facts(id: String) -> Dictionary:
	for facts: Dictionary in _bottles:
		if facts.id == id:
			return facts
	return {}


# --- Drawers


func _build_drawer(id: String, x: float) -> void:
	var box_ := pivot(Vector3(x, 0.4, 0.404))
	_drawer[id] = box_
	rounded(Vector3(0.36, 0.28, 0.022), 0.006, Vector3.ZERO, "#5a2a17 r0.4", box_)
	tube([Vector3(-0.05, 0.02, 0.012), Vector3(-0.04, 0.005, 0.035), Vector3(0.04, 0.005, 0.035), Vector3(0.05, 0.02, 0.012)], 0.006, RestDish.GILT, box_)
	var inside := "#3a1e12 r0.8"
	box(Vector3(0.33, 0.008, 0.33), Vector3(0, -0.12, -0.175), inside, box_)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.008, 0.2, 0.33), Vector3(side * 0.165, -0.02, -0.175), inside, box_)
	box(Vector3(0.33, 0.2, 0.008), Vector3(0, -0.02, -0.335), inside, box_)
	if id == "left":
		for i: int in 14: # Corks, all of them dated.
			var cork := cylinder(0.011, 0.042, Vector3(-0.1 + 0.047 * (i % 5) + 0.01 * (i / 5), -0.1 + 0.018 * (i / 5), -0.07 - 0.05 * (i / 5)), "#c39a68 r0.95", box_)
			cork.rotation = Vector3(PI / 2.0, i * 1.1, 0)
		var screw := pivot(Vector3(0.03, -0.1, -0.25), box_)
		tube([Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0)], 0.009, "#6b3a1c r0.4", screw)
		var worm: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, 0.03)]
		for i: int in 20:
			worm.append(Vector3(cos(i * 1.2) * 0.004, sin(i * 1.2) * 0.004, 0.035 + i * 0.0028))
		tube(worm, 0.0018, "#a9adae r0.3 m0.85", screw)
	else:
		for i: int in 3: # Folded cloths, and a letter under them.
			rounded(Vector3(0.13, 0.016, 0.24), 0.007, Vector3(0.085, -0.105 + i * 0.017, -0.17), "#efece2 r0.95" if i != 1 else "#cfe0dd r0.95", box_)
		var letter := Document.new()
		letter.name = "Letter"
		letter.text = "restaurant_bar/letter"
		letter.position = Vector3(-0.07, -0.112, -0.17)
		letter.scale = Vector3.ONE
		box_.add_child(letter)
	_drawer_handle[id] = handle("", Vector3(0.36, 0.28, 0.07), Vector3(0, 0, 0.02), func(_player: Player) -> void: slide(id, not bool(drawers[id])), box_)


func slide(id: String, now: bool, instant := false) -> void:
	drawers[id] = now
	var to := 0.404 + (0.3 if now else 0.0)
	if instant:
		_drawer[id].position.z = to
	else:
		sound("drawer_open", _drawer[id].position, -14.0, 1.0 if now else 0.85)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawer[id], "position:z", to, 0.45)
	_show()


# --- The speaking tube


func _build_tube() -> void:
	lathe([Vector2(0.008, 0), Vector2(0.012, 0.0), Vector2(0.014, 0.03), Vector2(0.033, 0.055), Vector2(0.035, 0.06), Vector2(0.028, 0.057), Vector2(0.01, 0.034), Vector2(0.008, 0.0)], TUBE_AT, "#b8923f r0.26 m0.9").rotation.x = PI / 2.0
	tube([TUBE_AT, TUBE_AT + Vector3(0, 0, -0.03), TUBE_AT + Vector3(0, -0.05, -0.05), Vector3(TUBE_AT.x, TOP + 0.02, 0.08)], 0.011, "#b8923f r0.26 m0.9")
	words("Cellar", 0.018, TUBE_AT + Vector3(0, -0.055, 0.0), Color("d9b25c"), "script")
	_voice = Voice.add_to(self, TUBE_AT + Vector3(0, 0, 0.06), 0.0)
	handle("Blow into the tube", Vector3(0.12, 0.14, 0.14), TUBE_AT + Vector3(0, 0, 0.03), func(_player: Player) -> void: call_cellar())


func call_cellar() -> void:
	if _busy or _voice.is_speaking():
		return
	_busy = true
	sound("restaurant_bar_tube", TUBE_AT, -6.0)
	await get_tree().create_timer(1.6, false).timeout
	_busy = false
	_voice.speak("restaurant_bar/" + CALLS[mini(calls, CALLS.size() - 1)])
	calls = (calls + 1) % (CALLS.size() + 1)


func _show() -> void:
	for facts: Dictionary in _bottles:
		var id := String(facts.id)
		var gone := out.has(id)
		_shown[id].visible = not gone
		_handles[id].prompt = "Put a bottle back" if gone else "Lift the " + String(facts.name).get_slice(",", 0).to_lower()
	for i: int in _glasses.size():
		var facts := _facts(poured[i])
		_glasses[i].fill(0.0 if facts.is_empty() else 0.9, Color(String(facts.get("liquid", "#ffffff"))))
	for id: String in _drawer_handle:
		_drawer_handle[id].prompt = "Close the drawer" if drawers[id] else "Open the drawer"


func capture() -> Variant:
	return {"drawers": drawers, "poured": poured, "calls": calls}


## Bottles are back on the shelf by the next visit.
func restore(state: Variant) -> void:
	var from := state as Dictionary
	out.clear()
	for id: String in drawers:
		slide(id, bool((from.get("drawers", {}) as Dictionary).get(id, false)), true)
	var was: Array = from.get("poured", ["", ""])
	poured = [String(was[0]), String(was[1])]
	calls = int(from.get("calls", 0))
	_show()
