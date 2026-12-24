class_name PierFoodTaffy
extends Prop
## A pulling machine. Hang a batch on the hooks and throw the lever: two geared arms
## stretch the taffy and fold it over until it is pale and full of air.

const FLAVORS: Array[Array] = [["strawberry", "#dc7f88"], ["peppermint", "#8fc0a4"], ["molasses", "#b07a42"], ["vanilla", "#e2cf9c"]]
const AXLES := 0.15 # From the middle to each arm.
const FRONT := -0.545
const HIGH := 1.37
const REACH := 0.21 # To the outer hook of an arm.
const SHORT := 0.1 # To its inner one.
const DONE := 14.0 # Seconds of pulling.
const PIECES := 12
const GIVES_UP := 60.0 # It stops by itself.

var flavor := -1
var pulled := 0.0
var pieces := 0
var running := false

var _arms: Array[Node3D] = []
var _paint: ShaderMaterial
var _rope: MeshInstance3D
var _lever: Node3D
var _switch: Interactable
var _cut: Interactable
var _batches: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _speed := 0.0
var _turned := 0.6
var _ran := 0.0
var _motor: AudioStreamPlayer3D
var _stretch := 0


func _ready() -> void:
	remember()
	for side: int in 2:
		var x := AXLES * (1.0 if side == 1 else -1.0)
		var arm := pivot(Vector3(x, HIGH, FRONT))
		var made := BowlingAssembly.new()
		_gear(made, side)
		made.cylinder(0.016, 0.1, Vector3(0, 0, -0.03), PierFood.STEEL, Vector3(90, 0, 0), 14)
		made.cylinder(0.034, 0.036, Vector3(0, 0, 0.022), "#8f3f34 r0.4 m0.65", Vector3(90, 0, 0), 18)
		# A flat arm that narrows to its ends, with a hook standing out from each
		made.prism(PackedVector2Array([Vector2(-SHORT - 0.014, -0.012), Vector2(-0.03, -0.024), Vector2(0.03, -0.024), Vector2(REACH + 0.014, -0.012), Vector2(REACH + 0.018, 0), Vector2(REACH + 0.014, 0.012), Vector2(0.03, 0.024), Vector2(-0.03, 0.024), Vector2(-SHORT - 0.014, 0.012), Vector2(-SHORT - 0.018, 0)]), 0.014, Vector3(0, 0, 0.03), "#8f3f34 r0.4 m0.65")
		for out: float in [REACH, -SHORT]:
			made.cylinder(0.0085, 0.12, Vector3(out, 0, 0.09), PierFood.STEEL, Vector3(90, 0, 0), 12)
			made.ball(Vector3.ONE * 0.024, Vector3(out, 0, 0.152), PierFood.STEEL, Vector3.ZERO, 12)
			made.cylinder(0.014, 0.01, Vector3(out, 0, 0.039), "#a8874a r0.4 m0.65", Vector3(90, 0, 0), 6)
		part(made.build(), Vector3.ZERO, arm)
		_arms.append(arm)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/pier/food_taffy.gdshader")
	_rope = part(_strands(5, 60, 10), Vector3.ZERO)
	_rope.material_override = _paint
	_lever = pivot(Vector3(0.34, 1.21, -0.58))
	var lever := BowlingAssembly.new()
	lever.tube([Vector3.ZERO, Vector3(0, 0.1, 0.02), Vector3(0, 0.16, 0.04)], 0.008, PierFood.STEEL)
	lever.ball(Vector3.ONE * 0.034, Vector3(0, 0.17, 0.043), "#8f3f34 r0.4 m0.65")
	part(lever.build(), Vector3.ZERO, _lever)
	_switch = handle("Start the puller", Vector3(0.12, 0.28, 0.16), Vector3(0.36, 1.32, -0.54), func(_player: Player) -> void: run(not running))
	_cut = handle("", Vector3(0.6, 0.46, 0.18), Vector3(-0.03, 1.36, -0.45), _cut_piece)
	for i: int in FLAVORS.size():
		var at := Vector3(-0.24 + 0.145 * i, 0.985, -0.14)
		var batch := pivot(at)
		var made := BowlingAssembly.new()
		made.rounded(Vector3(0.115, 0.045, 0.13), 0.02, Vector3.ZERO, String(FLAVORS[i][1]) + " r0.35")
		made.rounded(Vector3(0.09, 0.03, 0.1), 0.014, Vector3(0.004, 0.026, -0.004), String(FLAVORS[i][1]) + " r0.35", Vector3(0, 9, 0))
		part(made.build(), Vector3.ZERO, batch)
		_batches.append(batch)
		_uses.append(handle("Hang up the " + String(FLAVORS[i][0]) + " taffy", Vector3(0.13, 0.09, 0.15), at + Vector3.UP * 0.02, func(_player: Player) -> void: hang(i)))
	_motor = loop("loop_pier_food_puller", Vector3(0, 1.4, -0.6), -9.0, 13.0)
	_turn(0.0)
	_show()
	set_process(false)
	PierFood.small(self, 9.0)


## Twenty square teeth on a rim with spokes. The two mesh in the middle.
static func _gear(into: BowlingAssembly, side: int) -> void:
	var teeth := 20
	var rim := PackedVector2Array()
	for i: int in teeth:
		var middle := TAU * (i + 0.5 * side) / teeth
		for corner: Array in [[-0.29, 0.143], [-0.16, 0.157], [0.16, 0.157], [0.29, 0.143]]:
			rim.append(Vector2.from_angle(middle + TAU * float(corner[0]) / teeth) * float(corner[1]))
	into.prism(rim, 0.016, Vector3(0, 0, -0.042), "#a8874a r0.4 m0.65")
	for i: int in 5: # Dark hollows between the spokes
		var angle := TAU * (i + 0.5) / 5.0
		into.cylinder(0.033, 0.0175, Vector3(cos(angle) * 0.088, sin(angle) * 0.088, -0.042), "#1d1b19 r0.4 m0.65", Vector3(90, 0, 0), 14)


static func _strands(count: int, steps: int, sides: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand: int in count:
		var first := strand * (steps + 1) * (sides + 1)
		for j: int in steps + 1:
			for i: int in sides + 1:
				tool.set_uv(Vector2(float(i) / sides, float(j) / steps))
				tool.set_uv2(Vector2(float(strand) / (count - 1), 0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(0.01 * i, 0.01 * j, 0))
		for j: int in steps:
			for i: int in sides:
				var a := first + j * (sides + 1) + i
				for corner: int in [a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1]:
					tool.add_index(corner)
	var made := tool.commit()
	made.custom_aabb = AABB(Vector3(-0.45, 0.9, -0.65), Vector3(0.9, 0.8, 0.35))
	return made


func capture() -> Variant:
	return [flavor, pulled, pieces]


func restore(state: Variant) -> void:
	flavor = int(state[0])
	pulled = float(state[1])
	pieces = int(state[2])
	_show()


func hang(which: int) -> void:
	flavor = which
	pulled = 0.0
	pieces = PIECES
	sound("pier_food_floss", Vector3(0, HIGH, -0.45), -4.0, 0.6)
	var batch := _batches[which]
	var home := batch.position
	batch.position = Vector3(0, HIGH, -0.4)
	batch.scale = Vector3.ONE * 0.4
	var tween := create_tween()
	tween.tween_property(batch, "position", home, 0.35).set_delay(0.05)
	tween.parallel().tween_property(batch, "scale", Vector3.ONE, 0.35)
	_show()


func run(now: bool) -> void:
	running = now
	_ran = 0.0
	sound("pier_rusty_start" if now else "pier_food_switch", _lever.position, -9.0, 1.5 if now else 0.8)
	create_tween().tween_property(_lever, "rotation:x", 0.7 if now else 0.0, 0.2)
	if now:
		_motor.play()
		fact("pier_taffy")
		set_process(true)
	_show()


func _show() -> void:
	_rope.visible = pieces > 0
	_paint.set_shader_parameter(&"bulk", float(pieces) / PIECES * 0.75 + 0.25)
	_paint.set_shader_parameter(&"pulled", clampf(pulled / DONE, 0.0, 1.0))
	if flavor >= 0:
		_paint.set_shader_parameter(&"color", Color(String(FLAVORS[flavor][1])))
	_switch.prompt = "Stop the puller" if running else "Start the puller"
	_cut.enabled = pieces > 0
	_cut.prompt = "Cut a piece" if pulled >= DONE else "Taste it early"
	for use: Interactable in _uses:
		use.enabled = not running


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 1.0 if running else 0.0, delta / 1.2)
	_turn(delta * 1.9 * _speed)
	_motor.pitch_scale = 0.5 + 0.5 * _speed
	_motor.volume_db = lerpf(-24.0, -9.0, _speed)
	if running:
		_ran += delta
		if pieces > 0 and pulled < DONE:
			pulled += delta
			_paint.set_shader_parameter(&"pulled", clampf(pulled / DONE, 0.0, 1.0))
			if pulled >= DONE:
				sound("desk_bell", Vector3(0, 1.6, -0.6), -10.0, 0.9)
				Captions.say(self, "Pale all through. It's ready to cut.", 3.0)
				_show()
		if _ran > GIVES_UP:
			run(false)
	elif _speed <= 0.0:
		_motor.stop()
		set_process(false)


func _turn(by: float) -> void:
	_turned += by
	_arms[0].rotation.z = _turned
	_arms[1].rotation.z = PI / 2.0 - _turned # A quarter turn apart, so the arms pass between each other.
	var way := [Vector3(cos(_turned), sin(_turned), 0), Vector3(sin(_turned), cos(_turned), 0)]
	var middle := FRONT + 0.092
	var left := Vector3(-AXLES, HIGH, middle)
	var right := Vector3(AXLES, HIGH, middle)
	_paint.set_shader_parameter(&"hooks", PackedVector3Array([left + way[0] * REACH, right - way[1] * SHORT, left - way[0] * SHORT, right + way[1] * REACH]))
	if pieces > 0 and floori(_turned / PI) != _stretch: # A fold every half turn
		_stretch = floori(_turned / PI)
		sound("pier_food_stretch", Vector3(0, HIGH, -0.45), -15.0, randf_range(0.85, 1.15))


func _cut_piece(player: Player) -> void:
	pieces -= 1
	sound("click", Vector3(0, HIGH, -0.45), -6.0, 1.5)
	Hands.of(player).take(serve(flavor, pulled >= DONE))
	_show()


## A piece twisted in waxed paper.
static func serve(which: int, ready: bool) -> Held:
	var held := Held.new(&"taffy", "%s taffy" % String(FLAVORS[which][0]).capitalize(), Vector3(0.09, 0.03, 0.03))
	var candy := MeshInstance3D.new()
	var made := BowlingAssembly.new()
	var pale := Color(String(FLAVORS[which][1])).lerp(Color("f2e6d2"), 0.5 if ready else 0.0)
	made.cylinder(0.011, 0.045, Vector3(0, 0.013, 0), "#%s r0.4" % pale.to_html(false), Vector3(0, 0, 90), 12)
	for i: int in 4:
		var angle := TAU * i / 4.0
		made.tube([Vector3(-0.0228, 0.013 + sin(angle) * 0.008, cos(angle) * 0.008), Vector3(0.0228, 0.013 + sin(angle + 1.2) * 0.0085, cos(angle + 1.2) * 0.0085)], 0.0016, "#a8503f r0.4", 5)
	candy.mesh = made.build()
	held.add_child(candy)
	var paper := BowlingAssembly.new()
	paper.cylinder(0.0128, 0.048, Vector3(0, 0.013, 0), "#efe8d8 r0.4 a0.45", Vector3(0, 0, 90), 14)
	for side: float in [-1.0, 1.0]:
		paper.lathe([Vector2(0.003, 0), Vector2(0.008, 0.008), Vector2(0.017, 0.022), Vector2(0.016, 0.022), Vector2(0.006, 0.008)], Vector3(side * 0.024 + side * 0.011, 0.002, 0), "#efe8d8 r0.4 a0.45", Vector3(0, 0, -90.0 * side), 9)
	var wrap := MeshInstance3D.new()
	wrap.mesh = paper.build()
	held.add_child(wrap)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.35, 0.15)), Vector3(0.13, -0.17, -0.32))
	held.mass = 0.05
	held.data["gone"] = true
	PierFood.edible(held, "Unwrap", 4, "pier_food_chew", func(left: int) -> void:
		if left == 3:
			wrap.hide()
			held.verb = "Chew"
			Captions.carry(held, held.title + "     [F]  Chew     [Q]  Put down")
		else:
			candy.scale = Vector3(left / 3.0, 1, 1), func(player: Player) -> void:
		Captions.say(player, "Salt, sugar, and a little machine oil." if ready else "Like biting a candle.", 3.0))
	return held
