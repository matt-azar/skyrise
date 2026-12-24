class_name RomeStreetPot
extends Prop
## The stew over the cookshop's fire. What goes in it goes in every bowl, from the
## pot and from the jar at the counter, and people will say something about it.

const GROUP := &"rome_street_pot"
const POT := Vector3(-0.35, 0.98, 0.12)
## What stands on the shelf: name, color of the pieces, color it turns the broth, what it is on the shelf.
const GOODS: Array[Array] = [
	["onions", "#e2cfa0 r0.4", "#8a5a2a"], ["lentils", "#8c5a2c r0.7", "#7a4a20"], ["sausage", "#8a3324 r0.4", "#6e3318"],
	["fish sauce", "#4a2a12 r0.2", "#3e2410"], ["honey", "#d89a2c r0.2", "#a8691e"], ["pepper", "#221c18 r0.8", "#5a3c1e"],
]
const FULL := 3

## Which goods are in it, by number, each once.
var inside: Array[int] = [1]

var _soup: MeshInstance3D
var _bits: Node3D
var _spoon: Node3D
var _shelf: Array[Interactable] = []
var _busy := false
var _stirred := 0


static func of(from: Node) -> RomeStreetPot:
	return from.get_tree().get_first_node_in_group(GROUP) as RomeStreetPot


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	for i: int in GOODS.size():
		var at := Vector3(0.42 + (i % 3) * 0.3, 1.02 if i < 3 else 1.42, 0.0)
		_shelf.append(handle("Add the " + String(GOODS[i][0]), Vector3(0.26, 0.3, 0.3), at + Vector3(0, 0.12, 0.02), func(_player: Player) -> void: add(i)))
	_soup = cylinder(0.215, 0.01, POT + Vector3(0, 0.235, 0), "#7a4a20 r0.3")
	_bits = pivot(POT + Vector3(0, 0.243, 0))
	_spoon = pivot(POT + Vector3(0, 0.1, 0))
	var made := BowlingAssembly.new()
	made.tube([Vector3(0.05, 0, 0), Vector3(0.12, 0.25, 0), Vector3(0.21, 0.5, 0)], 0.011, "#8a6238 r0.7")
	part(made.build(), Vector3.ZERO, _spoon)
	handle("Stir the stew", Vector3(0.5, 0.45, 0.5), POT + Vector3(0, 0.25, 0.02), func(_player: Player) -> void: stir())
	RomeStreet.steam(self, POT + Vector3(0, 0.27, 0), 0.16, 10)
	var bubbling := loop("loop_rome_street_simmer", POT, -14.0, 9.0)
	bubbling.autoplay = true
	bubbling.play()
	_show()


func add(which: int) -> void:
	if _busy:
		return
	if inside.has(which):
		Captions.say(self, "The %s went in already. You can tell." % GOODS[which][0])
		return
	_busy = true
	if inside.size() >= FULL:
		inside.pop_front()
	inside.append(which)
	var bit := pivot(_shelf[which].position)
	for i: int in 4:
		ball(0.016, Vector3(randf_range(-0.03, 0.03), randf_range(-0.02, 0.02), randf_range(-0.03, 0.03)), GOODS[which][1], bit)
	var from := bit.position
	var to := POT + Vector3(0, 0.25, 0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: bit.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.25, 0.0, 1.0, 0.45)
	tween.tween_callback(func() -> void:
		bit.queue_free()
		sound("rome_street_plop", POT, -8.0)
		_busy = false
		_show())


func stir() -> void:
	if _busy:
		return
	_busy = true
	_stirred += 1
	sound("rome_street_ladle", POT, -10.0, 0.8)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	tween.tween_property(_spoon, "rotation:y", _spoon.rotation.y - TAU * 1.5, 1.7)
	tween.tween_property(_bits, "rotation:y", _bits.rotation.y - 2.4, 2.2)
	tween.chain().tween_callback(func() -> void: _busy = false)
	Captions.say(self, "%s. %s" % [recipe().title, ["It gives a slow, thoughtful bubble.", "Something in there turns over and goes back to sleep.", "It wants another hour. It has wanted another hour since spring."][_stirred % 3]])


## What a bowl of it is like.
func recipe() -> Dictionary:
	var has := func(which: int) -> bool: return inside.has(which)
	var paint: String = GOODS[inside[-1]][2] if not inside.is_empty() else "#7a5a30"
	var bits: Array = inside.filter(func(i: int) -> bool: return i != 3 and i != 4).map(func(i: int) -> String: return GOODS[i][1])
	var title := "Bowl of stew"
	var lines: Array = ["Hot and brown. A working stew.", "Hot and brown. It tastes of getting off your feet."]
	if has.call(3) and has.call(4):
		title = "Sweet fish stew"
		lines = ["Fish and honey. The rich pay extra for this.", "Fish and honey. You would have to be reclining."]
	elif has.call(2) and has.call(5):
		title = "Pepper sausage stew"
		lines = ["It fights back.", "It fights back. A legion could march on it. One has."]
	elif has.call(0) and has.call(1) and has.call(2):
		title = "The good stew"
		lines = ["Oh, that’s good. That’s how it’s meant to go.", "Oh, that’s good. You could stay here until the whole thing blows over."]
	elif has.call(3):
		title = "Fish sauce stew"
		lines = ["The fish was a while ago.", "The fish was a while ago. The seat helps."]
	elif has.call(4):
		title = "Honeyed stew"
		lines = ["Dinner and dessert, and neither one is sure.", "Dinner and dessert, sitting down like a family."]
	elif has.call(5):
		title = "Pepper stew"
		lines = ["Hot twice.", "Hot twice. Good thing you’re sitting."]
	elif has.call(0):
		title = "Onion stew"
		lines = ["Plain, and a little sad. That’s the onions.", "If you have tears, prepare to shed them now. That’s the onions."]
	return {"title": title, "paint": paint + " r0.35", "bits": bits if not bits.is_empty() else [GOODS[1][1]], "lines": lines}


func _show() -> void:
	(_soup.mesh as Mesh).surface_set_material(0, Blocks.material(recipe().paint))
	for old: Node in _bits.get_children():
		old.queue_free()
	var made := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var bits: Array = recipe().bits
	for i: int in 26:
		var at := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 0.19
		made.ball(Vector3(0.032, 0.014, 0.026) * dice.randf_range(0.6, 1.1), Vector3(at.x, 0, at.y), bits[i % bits.size()], Vector3(0, dice.randf() * 180, 0), 8)
	part(made.build(), Vector3.ZERO, _bits)
	Blocks.light_from_probes(_bits)


func capture() -> Variant:
	return inside


func restore(state: Variant) -> void:
	inside.assign((state as Array).map(func(one: Variant) -> int: return int(one)))
	_show()
