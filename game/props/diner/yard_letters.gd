class_name DinerYardLetters
extends Prop
## Spare neon letters on a board. Touch one and it lights, if only while somebody
## is there to see it. The right five say where they came from.

const LETTERS: Array[String] = ["C", "O", "M", "E", "T", "D", "I", "N", "E", "R"]
const COLORS: Array[Color] = [Color("ff5fa2"), Color("4fe0ff")]

var lit: Array[bool] = []

var _glows: Array[StandardMaterial3D] = []
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for i: int in LETTERS.size():
		var at := Vector3((i % 5 - 2) * 0.19, 0.18 - 0.3 * (i / 5), 0.035)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("d8dbe0")
		glow.roughness = 0.15
		glow.emission_enabled = true
		glow.emission = COLORS[i / 5]
		glow.emission_energy_multiplier = 0.0
		_glows.append(glow)
		var mesh := TextMesh.new()
		mesh.text = LETTERS[i]
		mesh.font = Lettering.font("neon")
		mesh.font_size = 64
		mesh.pixel_size = 0.0036
		mesh.depth = 0.012
		mesh.curve_step = 3.0
		mesh.material = glow
		var letter := part(mesh, at)
		letter.visibility_range_end = 0.0
		letter.rotation.z = [0.05, -0.03, 0.0, 0.08, -0.05, 0.0, 0.04, -0.06, 0.0, 0.05][i]
		lit.append(false)
		handle("Touch the letter", Vector3(0.17, 0.26, 0.08), at, func(_by: Player) -> void: touch(i)).name = "Letter%d" % (i + 1)
	_hum = loop("loop_diner_yard_neon", Vector3.ZERO, -18.0, 5.0)
	Blocks.light_from_probes(self)


func touch(i: int) -> void:
	lit[i] = not lit[i]
	sound("switch", Vector3((i % 5 - 2) * 0.19, 0, 0), -14.0, 1.6)
	_show(i, true)
	if lit.all(func(one: bool) -> bool: return one):
		Captions.say(self, "COMET DINER. It isn't plugged in.")
		fact("diner_letters")


func _show(i: int, stutter := false) -> void:
	_hum.playing = lit.has(true)
	var glow := _glows[i]
	var to := 2.6 if lit[i] else 0.0
	if not stutter or not lit[i]:
		glow.emission_energy_multiplier = to
		return
	var start := create_tween()
	for strike: float in [1.8, 0.1, 2.4, 0.3, to]:
		start.tween_property(glow, ^"emission_energy_multiplier", strike, 0.05)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), lit.size()):
		lit[i] = bool(state[i])
		_show(i)
