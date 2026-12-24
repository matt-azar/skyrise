class_name MobyCraftLamps
extends Prop
## Where the crew fill their lamps (chapter 97): a copper cooler of the purest oil, and the
## old bottles and vials that serve for lamps. Each is filled, lit and put out by itself.

enum { EMPTY, FULL, LIT }

const TAP := Vector3(-0.55, 0.96, 0.3)
const COLORS: Array[String] = ["#3d5a48", "#5a4630", "#6f7d7c", "#3d5a48", "#4a5c70"]

var states: Array[int] = [LIT, EMPTY, LIT, EMPTY, FULL]

var _lamps: Array[Node3D] = []
var _oil: Array[MeshInstance3D] = []
var _flames: Array[MeshInstance3D] = []
var _uses: Array[Interactable] = []
var _stream: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in COLORS.size():
		var lamp_at := Vector3(-0.12 + 0.19 * i, 0.8, -0.04 + 0.13 * (i % 2))
		var one := pivot(lamp_at)
		var tall := [0.09, 0.07, 0.11, 0.075, 0.1][i] as float
		var made := BowlingAssembly.new()
		made.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.037, 0.008), Vector2(0.036, tall * 0.7), Vector2(0.016, tall * 0.92), Vector2(0.0155, tall), Vector2(0.019, tall + 0.004), Vector2(0.018, tall + 0.012), Vector2(0, tall + 0.012)], Vector3.ZERO, COLORS[i] + " r0.15", Vector3.ZERO, 14)
		made.cylinder(0.012, 0.018, Vector3(0, tall + 0.018, 0), MobyCraft.TIN, Vector3.ZERO, 10)
		made.cylinder(0.003, 0.016, Vector3(0, tall + 0.032, 0), "#3a332b r0.9", Vector3.ZERO, 5)
		part(made.build(), Vector3.ZERO, one)
		var oil := part(Shapes.lathe(PackedVector2Array([Vector2(0.0372, 0), Vector2(0.0372, tall * 0.42)]), Blocks.material("#c79a44 r0.15"), 14), Vector3(0, 0.012, 0), one)
		_oil.append(oil)
		_flames.append(MobyCraft.flame(one, Vector3(0, tall + 0.034, 0), 0.9))
		_lamps.append(one)
		_uses.append(handle("", Vector3(0.13, 0.22, 0.13), lamp_at + Vector3(0, 0.09, 0), func(_player: Player) -> void: _use(i)))
	var tap := BowlingAssembly.new()
	tap.tube([TAP + Vector3(0, 0, -0.08), TAP + Vector3(0, 0, -0.02), TAP + Vector3(0, -0.03, 0)], 0.01, MobyCraft.BRASS, 8)
	tap.box(Vector3(0.05, 0.012, 0.012), TAP + Vector3(0, 0.03, -0.045), MobyCraft.BRASS)
	tap.cylinder(0.006, 0.04, TAP + Vector3(0, 0.015, -0.045), MobyCraft.BRASS, Vector3.ZERO, 7)
	part(tap.build(), Vector3.ZERO)
	_stream = cylinder(0.004, 0.09, TAP + Vector3(0, -0.075, 0), "#c79a44 r0.15")
	_stream.hide()
	handle("Taste the oil", Vector3(0.42, 0.5, 0.42), Vector3(-0.55, 1.12, 0.02), func(_player: Player) -> void:
		_run_tap()
		Captions.say(self, "“It is sweet as early grass butter in April.”", 3.5))
	_show()


func _run_tap() -> void:
	sound("moby_craft_pour", TAP, -11.0, 1.5)
	_stream.show()
	get_tree().create_timer(0.8, false).timeout.connect(_stream.hide)


func _use(which: int) -> void:
	if _busy:
		return
	match states[which]:
		EMPTY:
			_busy = true
			var one := _lamps[which]
			var home := one.position
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(one, "position", Vector3(home.x, 0.98, 0.3), 0.2)
			tween.tween_property(one, "position", TAP + Vector3(0, -0.17, 0), 0.35)
			tween.tween_callback(_run_tap)
			tween.tween_interval(0.9)
			tween.tween_callback(func() -> void:
				states[which] = FULL
				_show())
			tween.tween_property(one, "position", Vector3(home.x, 0.98, 0.3), 0.35)
			tween.tween_property(one, "position", home, 0.2)
			tween.tween_callback(func() -> void:
				_busy = false
				sound("moby_craft_glass", home, -13.0))
			return
		FULL:
			states[which] = LIT
			sound("moby_craft_match", _lamps[which].position, -10.0)
			if not states.has(EMPTY) and not states.has(FULL):
				Captions.say(self, "All burning. In the merchant service they would dress in the dark.", 3.5)
		LIT:
			states[which] = FULL
			sound("moby_craft_blow", _lamps[which].position, -10.0)
	_show()


func _show() -> void:
	for i: int in states.size():
		_oil[i].visible = states[i] != EMPTY
		_flames[i].visible = states[i] == LIT
		_uses[i].prompt = ["Fill the lamp", "Light the lamp", "Put out the lamp"][states[i]]


func capture() -> Array:
	return states


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), states.size()):
		states[i] = clampi(int((state as Array)[i]), EMPTY, LIT)
	_show()
