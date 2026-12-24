class_name MobyInnBar
extends Prop
## The bar, inside "the vast arched bone of the whale's jaw". Jonah is below, so the
## player pours. The tumblers are straight outside and taper within to a cheating
## bottom. Each mark up the side costs a penny, and the brim a shilling.

const TOP := 1.09
const PLACE := Vector3(-0.35, TOP, 0.10) # Where the tumbler stands.
const TALL := 0.135
const MARKS := 6
const SECONDS := 4.2 # To pour a glass full.
const BOTTLES: Array[Dictionary] = [
	{"name": "Rum", "color": "#5a2a10 r0.1 a0.88", "glass": "#3d2514 r0.2", "taste": "Rum. It goes down like a lit match."},
	{"name": "Gin and molasses", "color": "#160c06 r0.1 a0.96", "glass": "#2c3a2a r0.2", "taste": "Gin and molasses. “A sovereign cure for all colds and catarrhs whatsoever.” It looks like pitch, and it is trying."},
	{"name": "Peppermint cordial", "color": "#a9c4a0 r0.1 a0.6", "glass": "#54585a r0.25", "taste": "Peppermint. Nobody at the bar says a word about it."},
]

var bottle := 0
var level := 0.0 ## How high the glass is filled, from 0 to 1.
var drunk := 0

var _station: PropStation
var _glass: Node3D
var _liquid: MeshInstance3D
var _stream: MeshInstance3D
var _bottles: Array[Node3D] = []
var _pouring: AudioStreamPlayer3D
var _tip := 0.0
var _passed := 0
var _busy := false


func _ready() -> void:
	remember()
	MobyInnParts.add(self, "jaw", Vector3(0, 0, 0))
	MobyInnParts.add(self, "baleen", Vector3(0, 0, 0))
	_glass = pivot(PLACE)
	for spare: Vector3 in [Vector3(-0.62, TOP, 0.0), Vector3(-0.72, TOP, 0.09), Vector3(0.42, TOP, 0.16)]:
		part(HotelParts.shared("moby_inn_tumbler", _tumbler), spare)
	part(HotelParts.shared("moby_inn_tumbler", _tumbler), Vector3.ZERO, _glass)
	_liquid = part(null, Vector3(0, 0.012, 0), _glass)
	_stream = cylinder(0.0035, 1.0, Vector3.ZERO, "#5a2a10 r0.1 a0.88")
	_stream.hide()
	for i: int in BOTTLES.size():
		var stands := pivot(_home(i))
		part(HotelParts.shared("moby_inn_bar_bottle_%d" % i, func() -> Array:
			var out: Array = [HotelParts.lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.012), Vector2(0.043, 0.13), Vector2(0.016, 0.18), Vector2(0.0145, 0.245), Vector2(0.019, 0.247), Vector2(0.019, 0.262), Vector2(0, 0.262)] as Array[Vector2], 0, 0, 0, String(BOTTLES[i].glass))]
			out.append(HotelParts.cylinder(0.093, 0.055, 0, 0.05, 0, "#cfc4a4 r0.9"))
			return out), Vector3.ZERO, stands)
		words(String(BOTTLES[i].name).to_upper().replace(" ", "\n"), 0.013, Vector3(0, 0.078, 0.0475), Color("2a2018"), "serif_bold", stands)
		_bottles.append(stands)
	_pouring = loop("loop_pour", PLACE, -10.0, 8.0)
	_station = station("Take a tumbler", "[A] [D]  Bottle      Hold [Space]  Pour      [F]  Drink", Vector3(0.75, 0.42, 0.55), Vector3(-0.22, TOP + 0.18, 0.05), Vector3(-0.28, 1.50, 0.72), Vector3(-0.25, 1.17, 0.02))
	_station.field_of_view = 46.0
	_station.began.connect(func() -> void:
		set_process(true)
		if drunk == 0:
			Captions.say(self, "“Fill to this mark, and your charge is but a penny; to this a penny more.” The marks are pecked in the glass."))
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	# Jonah's note
	var card := pivot(Vector3(0.62, TOP + 0.10, 0.13))
	card.rotation = Vector3(-0.2, -0.25, 0.02)
	box(Vector3(0.27, 0.2, 0.008), Vector3.ZERO, "#cfc4a4 r1", card)
	words("Jonah is below\nwith the lamp oil.\nPour to a mark\nand it goes on the slate.\nP. C.", 0.026, Vector3(0, 0, 0.0055), Color("2a2018"), "hand", card)
	_choose(0)
	_fill()
	set_process(false)


func capture() -> Variant:
	return {"level": level, "bottle": bottle, "drunk": drunk}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	level = float(saved.get("level", 0.0))
	drunk = int(saved.get("drunk", 0))
	_choose(int(saved.get("bottle", 0)))
	_fill()


## What the glass as it stands would cost, in pence.
func price() -> int:
	if level < 0.03:
		return 0
	return 12 if level > 0.965 else clampi(ceili(level * MARKS - 0.12), 1, MARKS - 1)


func _home(i: int) -> Vector3:
	return Vector3(-0.17 + i * 0.13, TOP, -0.10)


func _choose(to: int) -> void:
	if level > 0.03 and to != bottle: # No mixing.
		Captions.say(self, "Drink that one first. Even here.")
		return
	bottle = posmod(to, BOTTLES.size())
	for i: int in _bottles.size():
		_bottles[i].position = _home(i) + (Vector3(0, 0, 0.05) if i == bottle else Vector3.ZERO)
	_stream.material_override = Blocks.material(String(BOTTLES[bottle].color))
	if _station.in_use():
		sound("hotel_clink", _home(bottle), -20.0)


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"left"):
		_choose(bottle - 1)
	elif event.is_action_pressed(&"right"):
		_choose(bottle + 1)
	elif event.is_action_pressed(&"use_held"):
		_drink()


func _process(delta: float) -> void:
	var pouring := _station.is_held() and not _busy and level < 1.0
	_tip = move_toward(_tip, 1.0 if pouring else 0.0, delta * 3.5)
	var held := _bottles[bottle]
	var over := PLACE + Vector3(0.20, 0.27, 0.0)
	var eased := smoothstep(0.0, 1.0, _tip)
	held.position = (_home(bottle) + Vector3(0, 0, 0.05)).lerp(over, eased)
	held.rotation.z = eased * 1.95
	var runs := pouring and _tip > 0.95
	_stream.visible = runs
	if runs:
		level = minf(level + delta / SECONDS, 1.0)
		_fill()
		var lip := held.transform * Vector3(0, 0.262, 0)
		var foot := PLACE.y + 0.012 + level * TALL * 0.92
		_stream.position = Vector3(PLACE.x + 0.006, (lip.y + foot) / 2.0, PLACE.z)
		_stream.scale.y = maxf(lip.y - foot, 0.01)
		if not _pouring.playing:
			_pouring.play()
		_pouring.pitch_scale = 0.9 + level * 0.5
		var marks := int(level * MARKS)
		if marks > _passed:
			_passed = marks
			Captions.say(self, "The Cape Horn measure. A shilling." if marks >= MARKS else ["", "A penny.", "Twopence.", "Threepence.", "Fourpence.", "Fivepence."][marks] as String, 1.6)
	elif _pouring.playing:
		_pouring.stop()


func _stop() -> void:
	_tip = 0.0
	_stream.hide()
	_pouring.stop()
	_bottles[bottle].position = _home(bottle) + Vector3(0, 0, 0.05)
	_bottles[bottle].rotation.z = 0.0
	set_process(false)


func _drink() -> void:
	if level < 0.03:
		Captions.say(self, "It is empty. It was nearly empty when it was full.")
		return
	_busy = true
	var cost := price()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_glass, "position", Vector3(-0.28, 1.42, 0.50), 0.5)
	tween.parallel().tween_property(_glass, "rotation:x", 0.9, 0.5)
	tween.tween_callback(sound.bind("slurp", Vector3(-0.28, 1.45, 0.5), -8.0))
	tween.tween_method(func(now: float) -> void:
		level = now
		_fill(), level, 0.0, 0.7)
	tween.tween_property(_glass, "position", PLACE, 0.45)
	tween.parallel().tween_property(_glass, "rotation:x", 0.0, 0.45)
	tween.tween_callback(func() -> void:
		sound("hotel_clink", PLACE, -12.0)
		_busy = false
		_passed = 0
		drunk += 1
		MobyInnParts.tally(self, "pence", cost)
		var after := String(BOTTLES[bottle].taste)
		if drunk == 1:
			after = "Straight outside. Within, it narrows to “a cheating bottom.” That was a thimbleful."
		elif cost == 12:
			after = "A shilling, gone. “Which you may gulp down.” You gulped it."
		Captions.say(self, after))


func _fill() -> void:
	_liquid.visible = level > 0.02
	if _liquid.visible:
		var high := level * TALL * 0.92
		_liquid.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(_inside(0), 0), Vector2(_inside(level), high), Vector2(0, high)]), Blocks.material(String(BOTTLES[bottle].color)), 16)


static func _inside(part_up: float) -> float:
	return lerpf(0.007, 0.0335, part_up)


static func _tumbler() -> Array:
	const GREEN := "#5f8f5a r0.08 a0.42"
	var parts: Array = [HotelParts.lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.038, TALL), Vector2(0.0345, TALL + 0.001), Vector2(_inside(0), 0.012), Vector2(0, 0.012)] as Array[Vector2], 0, 0, 0, GREEN)]
	for i: int in range(1, MARKS + 1):
		var y := 0.012 + float(i) / MARKS * TALL * 0.92 - (0.006 if i == MARKS else 0.0)
		for dash: int in 14: # Pecked, not drawn
			var turn := dash * TAU / 14.0 + sin(dash * 5.0 + i) * 0.05
			var made := HotelParts.box(0.009, 0.0022, 0.0012, 0, 0, 0, "#dfeed8 r0.8")
			made[1] = Transform3D(Basis(Vector3.UP, turn), Basis(Vector3.UP, turn) * Vector3(0, 0, 0.0385) + Vector3(0, y + sin(dash * 3.0 + i * 2.0) * 0.0008, 0))
			parts.append(made)
	return parts
