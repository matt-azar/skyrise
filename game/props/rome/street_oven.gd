class_name RomeStreetOven
extends Prop
## The baker's oven. A loaf goes in pale and browns while nobody hurries it. Left too
## long it burns, and there is always more dough.

const GROUP := &"rome_street_oven"
const SECONDS := 50.0 # From dough to charcoal. Best at half.
const FLOOR := Vector3(0, 0.98, 0.35)
const HOLDS := 2

## How far each loaf inside has come, from 0 to 1.
var inside: Array[float] = []

var _loaves: Array[Node3D] = []
var _door: Interactable
var _smoke: GPUParticles3D
var _was := 0


static func word(baked: float) -> String:
	return "pale" if baked < 0.35 else "golden" if baked < 0.65 else "dark" if baked < 0.8 else "burnt"


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	RomeFlame.add(self, FLOOR + Vector3(-0.34, 0.0, -0.45), 0.3)
	RomeFlame.add(self, FLOOR + Vector3(0.34, 0.0, -0.5), 0.24)
	var fire := loop("loop_rome_fire", FLOOR, -13.0, 9.0)
	fire.autoplay = true
	fire.play()
	_door = handle("Look in the oven", Vector3(0.7, 0.55, 0.5), Vector3(0, 1.2, 0.55), _take)
	_smoke = RomeStreet.steam(self, FLOOR + Vector3(0, 0.25, 0.1), 0.2, 10, Color(0.15, 0.13, 0.12, 0.25))
	_smoke.emitting = false
	set_process(false)
	await FloorManager.breathe(self)
	RomeStreetLoaf.sliced() # So that the first loaf doesn't hold up a frame.


## Slides in a loaf from the table. Returns false if the oven is full.
func put_in() -> bool:
	if inside.size() >= HOLDS:
		return false
	inside.append(0.0)
	sound("rome_street_peel_in", FLOOR, -8.0)
	_show()
	return true


func _process(delta: float) -> void:
	for i: int in inside.size():
		inside[i] = minf(inside[i] + delta / SECONDS, 1.0)
	var now := floori((inside[0] if not inside.is_empty() else 0.0) * 40.0)
	if now != _was:
		_was = now
		for i: int in _loaves.size():
			RomeStreetLoaf.tint(_loaves[i], inside[i])
		_label()
		_smoke.emitting = inside.max() > 0.8


func _label() -> void:
	_door.prompt = "Take out the %s loaf" % word(inside[0]) if not inside.is_empty() else "Look in the oven"


func _take(player: Player) -> void:
	if inside.is_empty():
		Captions.say(self, "The oven is hot and empty. The dough is on the table.")
		return
	var baked := inside[0]
	inside.remove_at(0)
	Hands.of(player).take(RomeStreetLoaf.held(baked))
	sound("rome_street_peel_in", FLOOR, -8.0, 1.2)
	if word(baked) == "golden":
		Captions.say(self, "The crust crackles as it cools.")
	_show()


func _show() -> void:
	for old: Node3D in _loaves:
		old.queue_free()
	_loaves.clear()
	for i: int in inside.size():
		var loaf := RomeStreetLoaf.build(inside[i], 4)
		loaf.position = FLOOR + Vector3(-0.02 + 0.06 * i, 0.0, 0.08 - 0.28 * i)
		add_child(loaf)
		_loaves.append(loaf)
	_label()
	_smoke.emitting = not inside.is_empty() and inside.max() > 0.8
	set_process(not inside.is_empty())


func capture() -> Variant:
	return inside


func restore(state: Variant) -> void:
	inside.assign((state as Array).map(func(one: Variant) -> float: return float(one)))
	_show()
