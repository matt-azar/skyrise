extends Prop
## The Starlight Garden's words, its strings of bulbs, and the paper lanterns.

const LANTERNS: Array[Array] = [["#d8735c", 0.0], ["#d9b25c", 0.14], ["#7fae9e", -0.1], ["#d8735c", 0.1], ["#cfc0a0", -0.04], ["#d9b25c", 0.06]]
const HANGS := [Vector3(-4.0, 2.72, 5.4), Vector3(4.4, 2.72, 5.4)] # Along the south windows.
const CORD := Vector3(1.75, 1.6, -4.4)

## Where each wire of bulbs begins and ends: x, y, z twice.
@export var strings: Array = []

var lit := false

var _bulbs: PierBulbs
var _paper: Array[StandardMaterial3D] = []
var _glow: OmniLight3D
var _cord: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	add_to_group(&"pier_food_bulbs")
	var places := PackedVector3Array()
	for wire: Array in strings:
		var from := Vector3(wire[0], wire[1], wire[2])
		var to := Vector3(wire[3], wire[4], wire[5])
		var count := roundi(from.distance_to(to) / 0.36)
		for i: int in range(1, count):
			var t := float(i) / count
			places.append(from.lerp(to, t) + Vector3.DOWN * (1.6 * t * (1.0 - t) + 0.045))
	_bulbs = PierBulbs.at(self, places, Color("ffbe6e"), 0.0, 0.036)
	var made := BowlingAssembly.new()
	made.text("APPLES & TAFFY", 0.25, Vector3(2.9, 3.185, -3.642), "#e2d2aa r0.7", "sign")
	made.text("DIP YOUR OWN  •  PULL YOUR OWN", 0.075, Vector3(2.9, 0.515, -3.2265), "#7a3a30 r0.7", "sign_light")
	made.text("CLOUD PIER", 0.042, Vector3(3.75, 1.08, -3.838), "#7a3a30 r0.7", "sign")
	made.text("PULL TILL PALE", 0.022, Vector3(3.75, 1.118, -3.838), "#7a3a30 r0.7", "sign_light")
	_words_on_drum(made)
	part(made.build(), Vector3.ZERO)
	_make_lanterns()


func _words_on_drum(made: BowlingAssembly) -> void:
	var at := Vector3(3.15 + 0.95 - 0.157, 0.12 + 0.36, 0.75 + 0.05)
	made.text("SERENADERS", 0.085, at + Vector3(0, -0.02, 0), "#7a3a30 r0.7", "deco", Vector3(0, -90, 0))
	made.text("THE MARCHBANKS", 0.05, at + Vector3(0, 0.12, 0), "#2a3752 r0.7", "sign_light", Vector3(0, -90, 0))


func _make_lanterns() -> void:
	for i: int in LANTERNS.size():
		var paint := Blocks.paint(String(LANTERNS[i][0]) + " r0.9").duplicate() as StandardMaterial3D
		paint.emission = Color(String(LANTERNS[i][0])).lerp(Color("ffb060"), 0.35)
		_paper.append(paint)
	var wire: Array[Vector3] = []
	for i: int in 17:
		var t := i / 16.0
		wire.append((HANGS[0] as Vector3).lerp(HANGS[1] as Vector3, t) + Vector3.DOWN * 1.2 * t * (1.0 - t))
	tube(wire, 0.005, "#1a1715 r0.95")
	for i: int in LANTERNS.size():
		var t := (i + 0.75) / (LANTERNS.size() + 0.5)
		var at := (HANGS[0] as Vector3).lerp(HANGS[1] as Vector3, t) + Vector3.DOWN * (1.2 * t * (1.0 - t) + 0.36)
		var outline := PackedVector2Array([Vector2(0.05, 0), Vector2(0.055, 0.01)])
		for j: int in 13: # Pleats
			var high := j / 12.0
			outline.append(Vector2(0.055 + 0.085 * sin(PI * (0.08 + 0.84 * high)) + (0.004 if j % 2 else -0.002), 0.015 + 0.25 * high))
		outline.append(Vector2(0.05, 0.28))
		var lantern := part(Shapes.lathe(outline, _paper[i], 16), at)
		lantern.rotation.z = LANTERNS[i][1]
	_glow = lamp(Vector3(0.2, 2.1, 4.7), Color("ffb070"), 0.0, 5.0)
	_glow.hide()
	# A cord on the stand's post
	_cord = pivot(CORD)
	tube([Vector3(0, 0.85, 0), Vector3(0, -0.12, 0)], 0.003, "#cfc0a0 r0.8", _cord)
	ball(0.018, Vector3(0, -0.13, 0), "#a8503f r0.75", _cord)
	_use = handle("Light the lanterns", Vector3(0.16, 0.5, 0.16), CORD + Vector3(0, -0.05, 0), func(_player: Player) -> void:
		var pull := create_tween()
		pull.tween_property(_cord, "position:y", CORD.y - 0.06, 0.1)
		pull.tween_property(_cord, "position:y", CORD.y, 0.2)
		sound("pier_food_chain", CORD, -6.0)
		_light(not lit))


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = not bool(state)
	_light(not lit)


## They come on one after another.
func _light(now: bool) -> void:
	lit = now
	_use.prompt = "Put out the lanterns" if now else "Light the lanterns"
	_glow.visible = now
	_glow.light_energy = 0.8
	for i: int in _paper.size():
		var paint := _paper[i]
		if not now:
			paint.emission_enabled = false
			continue
		create_tween().tween_callback(func() -> void:
			if lit:
				paint.emission_enabled = true
				paint.emission_energy_multiplier = 0.9).set_delay(0.18 * i)


## Someone played their song.
func dance() -> void:
	_bulbs.chase(2.6)
	create_tween().tween_callback(_bulbs.chase.bind(0.0)).set_delay(12.0)
