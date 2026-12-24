class_name LabPhysicsTunnel
extends Prop
## A wind tunnel with smoke. The lines are the real answer for smooth air around each
## shape, worked out when the shape, its angle or the wind changes. Behind blunt
## shapes, and a wing tipped too far, the air breaks up. Behind the Article it does not.
##
## The balance weighs lift and drag in ounces.

const MIDDLE := Vector3(0, 1.32, 0.0)
const HALF := Vector2(0.62, 0.25) # Of the window.
const STREAMS := 15
const STEPS := 78
const FASTEST := 100.0 # Feet a second.
const TIP := 24.0 # Degrees.
## Name, half length, half height, how blunt it is, and how much lift it has when level.
const MODELS: Array[Array] = [
	["Wing", 0.13, 0.019, 0.0, 0.35], ["Ball", 0.062, 0.062, 0.75, 0.0],
	["Brick", 0.1, 0.05, 1.0, 0.0], ["The Article, 1:75", 0.125, 0.03, 0.0, 0.0],
]

var model := 0
var angle := 0.0
var wind := 0.0 # The switch, 0 to 1.
var speed := 0.0 # What it has reached.

var _station: PropStation
var _models: Array[Node3D] = []
var _sting: Node3D
var _dials: Array[Node3D] = []
var _smoke := ArrayMesh.new()
var _look := ShaderMaterial.new()
var _sheet: MeshInstance3D
var _fan: Node3D
var _hum: AudioStreamPlayer3D
var _clock := 0.0
var _stale := true
var _drawn_at := -1.0


func _ready() -> void:
	remember()
	LabPhysicsKit.panel(self, "grid", HALF.x * 2.0, MIDDLE + Vector3(0, 0, -0.17)).scale.y = HALF.y / HALF.x * 2.0
	_sting = pivot(MIDDLE)
	for i: int in MODELS.size():
		var holder := pivot(Vector3.ZERO, _sting)
		_models.append(holder)
	part(Shapes.prism(_wing(), 0.26, Blocks.material("#e9e4d2 r0.35")), Vector3.ZERO, _models[0])
	ball(0.062, Vector3.ZERO, "#c8402c r0.35", _models[1])
	rounded(Vector3(0.2, 0.1, 0.16), 0.004, Vector3.ZERO, "#9c4a34 r0.9", _models[2])
	lathe([Vector2(0, -0.022), Vector2(0.05, -0.02), Vector2(0.1, -0.01), Vector2(0.125, 0), Vector2(0.1, 0.008), Vector2(0.05, 0.016), Vector2(0.04, 0.028), Vector2(0.022, 0.036), Vector2(0, 0.038)] as Array[Vector2],
			Vector3.ZERO, "#b9bcbd r0.2 m0.9", _models[3])
	var post := cylinder(0.005, 0.24, MIDDLE + Vector3(0, -0.125, -0.02), "#7f8486 r0.4 m0.8")
	post.name = "Post"
	_look.shader = preload("res://game/props/secret_lab/physics_smoke.gdshader")
	_sheet = part(_smoke, MIDDLE)
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visibility_range_end = 12.0
	for i: int in 3:
		_dials.append(LabPhysicsKit.dial(self, ["speed", "lift", "drag"][i], 0.075, Vector3(-0.2 + 0.2 * i, 0.83, 0.385)))
	LabPhysicsKit.label(self, "SMOKE TUNNEL", 0.035, Vector3(-0.98, 1.72, 0.36))
	_fan = pivot(Vector3(1.5, 1.32, 0))
	for i: int in 5:
		var blade := box(Vector3(0.012, 0.3, 0.085), Vector3.ZERO, "#8d8b80 r0.5", _fan)
		blade.basis = Basis(Vector3.RIGHT, TAU * i / 5.0) * Basis(Vector3.UP, 0.6)
		blade.position = Basis(Vector3.RIGHT, TAU * i / 5.0) * Vector3(0, 0.19, 0)
	_station = station("Run the wind tunnel", "[W] [S]  Wind      [A] [D]  Tip the model      [Space]  Next model      [Esc]  Step back",
			Vector3(1.24, 0.75, 0.2), Vector3(0, 1.2, 0.32), MIDDLE + Vector3(0, 0.02, 1.02), MIDDLE + Vector3(0, -0.13, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station._armed:
			change_model())
	_station.began.connect(func() -> void: set_process(true))
	var reel := handle("Change the model", Vector3(0.3, 0.3, 0.12), Vector3(-0.98, 1.4, 0.36), func(_by: Player) -> void: change_model())
	reel.name = "Reel"
	_hum = loop("loop_lab_physics_fan", Vector3(1.4, 1.3, 0), -60.0, 14.0)
	_sheet.hide()
	_look.set_shader_parameter(&"amount", 0.0)
	_show()
	_work_out()
	set_process(false)


func _wing() -> PackedVector2Array:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i: int in 15: # A classic wing: rounded in front, sharp behind.
		var x := i / 14.0
		var thick := 0.6 * (0.2969 * sqrt(x) - 0.126 * x - 0.3516 * x * x + 0.2843 * x * x * x - 0.1015 * x * x * x * x)
		var arch := 0.04 * sin(x * PI)
		top.append(Vector2(x - 0.5, arch + thick) * 0.26)
		if i > 0 and i < 14:
			low.append(Vector2(x - 0.5, arch * 0.6 - thick) * 0.26)
	low.reverse()
	top.append_array(low)
	return top


func capture() -> Variant:
	return {"model": model, "angle": angle}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	model = clampi(int(kept.get("model", 0)), 0, MODELS.size() - 1)
	angle = clampf(float(kept.get("angle", 0.0)), -TIP, TIP)
	_show()
	_stale = true
	_work_out()


func change_model() -> void:
	model = (model + 1) % MODELS.size()
	sound("lab_physics_clink", MIDDLE, -12.0)
	Captions.say(self, String(MODELS[model][0]) + ".", 2.0)
	_show()
	_stale = true
	set_process(true)


## For pictures: running, with one of the models tipped.
func demo(which: int, tip: float) -> void:
	model = which
	angle = tip
	wind = 0.7
	speed = 70.0
	_show()
	_stale = true
	set_process(true)


## How far the air has come loose behind the model, 0 to 1.
func breaking() -> float:
	if model == 3:
		return 0.0
	return maxf(float(MODELS[model][3]), smoothstep(13.0, 19.0, absf(angle)) if model == 0 else 0.0)


## Lift and drag in ounces, up and downwind.
func forces() -> Vector2:
	var flow := speed * 0.3048
	var press := 0.6 * flow * flow * 3.6 # Pascals times ounces in a newton
	var a := deg_to_rad(angle)
	match model:
		0:
			var lift := (float(MODELS[0][4]) + 5.2 * sin(a)) * lerpf(1.0, 0.45, breaking())
			return Vector2(lift, 0.03 + 0.5 * breaking() + 0.05 * lift * lift) * press * 0.0052
		1:
			return Vector2(0, 0.47) * press * 0.0121
		2:
			return Vector2(0.7 * sin(2.0 * a), 1.05 + 0.5 * absf(sin(a))) * press * 0.0145
	return Vector2.ZERO # The air does not seem to mind it.


func _show() -> void:
	for i: int in _models.size():
		_models[i].visible = i == model
	_sting.rotation.z = -deg_to_rad(angle) # Its nose is to the left.


func _process(delta: float) -> void:
	if _station.in_use():
		var stick := _station.stick()
		if stick.y != 0.0:
			wind = clampf(wind - stick.y * delta * 0.5, 0.0, 1.0)
		if stick.x != 0.0:
			angle = clampf(angle + stick.x * delta * 16.0, -TIP, TIP)
			_show()
			_stale = true
	elif wind > 0.0 and not LabPhysicsKit.is_near(self, 7.0):
		wind = 0.0
	speed = move_toward(speed, wind * FASTEST, delta * 34.0)
	if speed > 0.0 and not _hum.playing:
		_hum.play()
	var part_of := speed / FASTEST
	_hum.volume_db = lerpf(-36.0, -9.0, sqrt(part_of))
	_hum.pitch_scale = 0.4 + 0.8 * part_of
	_fan.rotate_x(minf(part_of * 26.0, 22.0) * delta)
	_clock += delta * (0.05 + part_of)
	_look.set_shader_parameter(&"clock", _clock)
	_look.set_shader_parameter(&"amount", clampf(part_of * 6.0, 0.0, 1.0))
	_sheet.visible = part_of > 0.0
	var push := forces()
	LabPhysicsKit.point(_dials[0], part_of)
	LabPhysicsKit.point(_dials[1], (push.x * _shiver(0.02) + 16.0) / 32.0)
	LabPhysicsKit.point(_dials[2], push.y * _shiver(0.03) / 16.0)
	if _stale:
		_work_out()
	if speed == 0.0 and wind == 0.0 and not _station.in_use():
		_hum.stop()
		set_process(false)


## Broken air makes the needles shake.
func _shiver(by: float) -> float:
	return 1.0 + by * breaking() * sin(_clock * 90.0)


# --- The lines. Air around an ellipse is air around a circle, with the plane stretched
# (Joukowski). The wing adds just enough turning that air leaves its back edge smoothly.

func _work_out() -> void:
	_stale = false
	var a: float = MODELS[model][1]
	var b: float = MODELS[model][2]
	var tip := -deg_to_rad(angle)
	var ring := (a + b) / 2.0
	var k := (a * a - b * b) / 4.0
	var turning := 0.0
	if model == 0:
		turning = 4.0 * PI * ring * sin(0.1 - tip) * lerpf(1.0, 0.35, breaking())
	var points := PackedVector3Array()
	var places := PackedVector2Array()
	var tints := PackedColorArray()
	var order := PackedInt32Array()
	var stride := HALF.x * 2.0 / (STEPS - 1)
	for s: int in STREAMS:
		var at := Vector2(-HALF.x, HALF.y * 0.86 * (2.0 * s / (STREAMS - 1) - 1.0))
		var first := points.size()
		var gone := 0.0
		for i: int in STEPS:
			var way := _flow(at, tip, ring, k, turning)
			var loose := breaking() * smoothstep(0.0, 0.16, at.x + a * 0.2) * exp(-pow(at.y / (maxf(b, a * absf(sin(tip))) * (1.5 + maxf(at.x, 0.0) * 2.2)), 2.0))
			var side := way.orthogonal() * 0.0042
			for edge: float in [1.0, -1.0]:
				points.append(Vector3(at.x + side.x * edge, at.y + side.y * edge, 0.0))
				places.append(Vector2(gone, 0.5 + edge * 0.5))
				tints.append(Color(loose, float(s) / STREAMS, 0))
			if i > 0:
				var n := first + i * 2
				order.append_array(PackedInt32Array([n - 2, n - 1, n, n, n - 1, n + 1]))
			var mid := at + way * stride * 0.5
			at += _flow(mid, tip, ring, k, turning) * stride
			if at.x > HALF.x or absf(at.y) > HALF.y:
				at = at.clamp(-HALF, HALF)
			gone += stride
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_TEX_UV] = places
	surface[Mesh.ARRAY_COLOR] = tints
	surface[Mesh.ARRAY_INDEX] = order
	_smoke.clear_surfaces()
	_smoke.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	_smoke.surface_set_material(0, _look)


## Which way the air goes at a point, 1 long.
func _flow(at: Vector2, tip: float, ring: float, k: float, turning: float) -> Vector2:
	var z := at.rotated(-tip) # As the model sees it.
	var root := _root(_times(z, z) - Vector2(4.0 * k, 0))
	var w := (z + root) / 2.0
	if (z - root).length() > (z + root).length():
		w = (z - root) / 2.0
	var far := w.length()
	if far < ring * 1.04: # Along the skin, not through it.
		w = w.normalized() * ring * 1.04 if far > 0.0001 else Vector2(-ring * 1.04, 0)
	var stream := Vector2.from_angle(tip) # e^(i tip); the wind blows at -tip to the model.
	var pull := stream - _over(Vector2.from_angle(-tip) * ring * ring, _times(w, w))
	pull += _over(Vector2(0, turning / TAU), w)
	var slope := Vector2(1, 0) - _over(Vector2(k, 0), _times(w, w))
	var v := _over(pull, slope) if slope.length() > 0.02 else pull
	return Vector2(v.x, -v.y).rotated(tip).normalized()


func _times(a: Vector2, b: Vector2) -> Vector2:
	return Vector2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x)


func _over(a: Vector2, b: Vector2) -> Vector2:
	return Vector2(a.x * b.x + a.y * b.y, a.y * b.x - a.x * b.y) / maxf(b.length_squared(), 1e-9)


func _root(z: Vector2) -> Vector2:
	return Vector2.from_angle(z.angle() / 2.0) * sqrt(z.length())
