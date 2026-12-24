class_name RestStopPump
extends Prop
## A gasoline pump with number wheels. Lift the nozzle, put it in the car, and
## it fills by itself. It always stops at the same sum.

const PRICE := 0.729
const STOPS_AT := 7.20
const PER_SECOND := 0.62 # Dollars.
const HOSE := 6.2
const SIDES := 6
const RINGS := 18
const HOOK := Vector3(0.43, 0.98, 0.0)
const ROOT := Vector3(0.3, 1.62, 0.0)
const DIGIT := Vector2(0.045, 0.075)

@export var number := 1

var sale := 0.0 # Dollars.
var lifted := false
var flowing := false

var _wheels: Array[MeshInstance3D] = []
var _cradle: Node3D
var _nozzle: Held
var _in: Node3D # Where the nozzle is when it is in a car.
var _hose: MeshInstance3D
var _handle: Interactable
var _motor: AudioStreamPlayer3D
var _turned := 0.0 # What the wheels show, catching up with `sale`.
var _dinged := 0
var _shape: ImmediateMesh


func _ready() -> void:
	remember()
	add_to_group(&"reststop_pump")
	var face := ShaderMaterial.new()
	face.shader = load("res://game/props/reststop/wheel.gdshader") as Shader
	face.set_shader_parameter(&"digits", load("res://art/textures/reststop/digits.png"))
	for side: float in [1.0, -1.0]:
		var front := pivot(Vector3.ZERO)
		front.rotation.y = 0.0 if side > 0.0 else PI
		for row: int in 2:
			for i: int in 5:
				var quad := QuadMesh.new()
				quad.size = DIGIT
				quad.material = face
				# Dollars have two places after the point, gallons three.
				var gap := 0.018 if i > (2 if row == 0 else 1) else 0.0
				var wheel := part(quad, Vector3(-0.13 + i * 0.05 + gap, 1.33 - row * 0.115, 0.238), front)
				_wheels.append(wheel)
			var x := -0.13 + (2.5 if row == 0 else 1.5) * 0.05 + 0.009
			ball(0.006, Vector3(x, 1.30 - row * 0.115, 0.24), "#e8f0ee g0.6", front)
	_cradle = pivot(HOOK)
	_nozzle = make_nozzle()
	_shape = ImmediateMesh.new()
	_hose = part(_shape, Vector3.ZERO)
	_hose.visibility_range_end = 30.0
	_hose.custom_aabb = AABB(Vector3(-7, -0.2, -7), Vector3(14, 3, 14))
	_handle = handle("", Vector3(0.3, 0.75, 0.62), Vector3(0.38, 1.1, 0), _on_handle)
	handle("Read the pump", Vector3(0.56, 0.5, 0.5), Vector3(-0.02, 1.27, 0), func(_player: Player) -> void:
		Captions.say(self, "%s for %.3f gallons. Pay inside." % [("$%.2f" % sale), sale / PRICE] if sale > 0.0 else "Regular, 72.9. Leaded or otherwise."))
	_motor = loop("loop_reststop_pump", Vector3(0, 0.8, 0), -15.0, 12.0)
	_hang()
	_show_wheels()


func capture() -> Variant:
	return sale


func restore(state: Variant) -> void:
	sale = float(state)
	_turned = sale
	_show_wheels()


func make_nozzle() -> Held:
	var held := Held.new(&"reststop_nozzle", "Nozzle", Vector3(0.08, 0.2, 0.3))
	held.verb = "Squeeze"
	held.on_use = func(_player: Player) -> void:
		sound("reststop_clunk", Vector3(0, 1, 0), -10.0, 1.4)
		Captions.say(self, "A drip, and a smell of 1974. It wants a tank.")
	held.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0.2, 0)), Vector3(0.2, -0.26, -0.42))
	Blocks.add_mesh(held, "Grip", Blocks.rounded_mesh(Vector3(0.045, 0.06, 0.17), 0.015, "#1a1c1c r0.6"), Vector3(0, 0.1, 0.04))
	Blocks.add_mesh(held, "Guard", Shapes.tube(PackedVector3Array([Vector3(0, 0.08, 0.12), Vector3(0, 0.02, 0.09), Vector3(0, 0.02, -0.02), Vector3(0, 0.08, -0.05)]), 0.007, Blocks.material("#c4c8c8 r0.3 m0.9")), Vector3.ZERO)
	Blocks.add_mesh(held, "Spout", Shapes.tube(PackedVector3Array([Vector3(0, 0.1, -0.04), Vector3(0, 0.115, -0.12), Vector3(0, 0.095, -0.2), Vector3(0, 0.06, -0.26)]), 0.012, Blocks.material("#c4c8c8 r0.25 m1")), Vector3.ZERO)
	return held


## Puts the nozzle in a tank. `mouth` is a node at the filler, pointing in along -Z.
func fill(mouth: Node3D) -> void:
	_in = mouth
	if _nozzle.get_parent() != null:
		_nozzle.get_parent().remove_child(_nozzle)
	mouth.add_child(_nozzle)
	_nozzle.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.08, 0.16))
	Blocks.light_from_probes(_nozzle)
	sound("reststop_clunk", Vector3(0, 1, 0), -8.0)
	flowing = sale < STOPS_AT
	if flowing:
		_motor.play()


## Takes it out again, into the player's hands.
func pull(player: Player) -> void:
	_stop()
	_in = null
	Hands.of(player).take(_nozzle)


func _on_handle(player: Player) -> void:
	if not lifted:
		lifted = true
		sale = 0.0
		_dinged = 0
		sound("reststop_nozzle", HOOK, -6.0)
		Hands.of(player).take(_nozzle)
		if _in != null:
			_in = null
	elif Hands.carried(self) == _nozzle:
		Hands.of(player).give()
		_hang()
		sound("reststop_nozzle", HOOK, -6.0, 0.9)
	elif _in != null:
		Captions.say(self, "It is still in the car.")
	_describe()


func _hang() -> void:
	_stop()
	lifted = false
	_in = null
	if _nozzle.get_parent() != null:
		_nozzle.get_parent().remove_child(_nozzle)
	_cradle.add_child(_nozzle)
	_nozzle.transform = Transform3D(Basis.from_euler(Vector3(-1.15, -PI / 2.0, 0)), Vector3(0.05, -0.02, 0))
	Blocks.light_from_probes(_nozzle)
	_describe()
	_draw_hose()


func _describe() -> void:
	_handle.prompt = "Hang up the nozzle" if lifted else "Lift the nozzle"


func _stop() -> void:
	flowing = false
	if _motor != null:
		_motor.stop()


func _process(delta: float) -> void:
	if flowing:
		sale = minf(sale + PER_SECOND * delta, STOPS_AT)
		if int(sale / PRICE) > _dinged:
			_dinged = int(sale / PRICE)
			sound("reststop_ding", Vector3(0, 1.4, 0), -10.0)
		var car := _in.get_meta(&"car") as Object if _in != null and _in.has_meta(&"car") else null
		if car != null:
			car.call(&"take_fuel", PER_SECOND * delta / STOPS_AT)
		if sale >= STOPS_AT:
			_stop()
			sound("reststop_clunk", Vector3(0, 1, 0), -4.0)
	if not is_equal_approx(_turned, sale):
		_turned = move_toward(_turned, sale, delta * (9.0 if sale < _turned else 1.2))
		_show_wheels()
	if lifted:
		_watch_hose()
		_draw_hose()


## The nozzle comes home when it is dropped or carried too far.
func _watch_hose() -> void:
	if not _nozzle.is_inside_tree():
		return
	var holder := _nozzle.get_parent()
	var far := to_global(ROOT).distance_to(_nozzle.global_position) > HOSE
	if holder is Hands and far:
		(holder as Hands).give()
		Captions.say(self, "The hose is only so long.")
	elif holder is Hands.Dropped:
		holder.remove_child(_nozzle)
		holder.queue_free()
	else:
		return
	_hang()
	sound("reststop_nozzle", HOOK, -6.0, 0.9)


func _draw_hose() -> void:
	var end := HOOK + Vector3(0.05, 0.05, 0.1)
	if lifted and _nozzle.is_inside_tree():
		end = to_local(_nozzle.global_transform * Vector3(0, 0.09, 0.13))
	var sag := maxf(0.02, 0.9 - ROOT.distance_to(end) * 0.12)
	var low := (ROOT + end) / 2.0
	low.y = maxf(minf(ROOT.y, end.y) - sag, 0.03 if ROOT.distance_to(end) > 1.0 else 0.35)
	var points: Array[Vector3] = []
	for i: int in RINGS:
		var t := float(i) / (RINGS - 1)
		var a := ROOT.lerp(Vector3(low.x, low.y - (ROOT.y - low.y) * 0.1, low.z), t)
		var at := a.lerp(Vector3(low.x, low.y, low.z).lerp(end, t), t)
		at.y = maxf(at.y, 0.025)
		points.append(at)
	_shape.clear_surfaces()
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES, Blocks.material("#15181a r0.5"))
	for i: int in RINGS - 1:
		var way := (points[i + 1] - points[i]).normalized()
		var side := way.cross(Vector3(0.1, 0.3, 0.95)).normalized()
		var up := side.cross(way)
		for j: int in SIDES:
			var out := [side * cos(TAU * j / SIDES) + up * sin(TAU * j / SIDES), side * cos(TAU * (j + 1) / SIDES) + up * sin(TAU * (j + 1) / SIDES)]
			for corner: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
				var normal: Vector3 = out[corner[1]]
				_shape.surface_set_normal(normal)
				_shape.surface_add_vertex(points[corner[0]] + normal * 0.017)
	_shape.surface_end()


func _show_wheels() -> void:
	for side: int in 2:
		for row: int in 2:
			var amount := _turned * 100.0 if row == 0 else _turned / PRICE * 1000.0
			for i: int in 5:
				# The last wheel turns smoothly and each next one as it passes nine.
				var place := amount / pow(10.0, 4 - i)
				var whole := floorf(place)
				var share := place - whole
				var step := pow(0.1, 4 - i) if i < 4 else 1.0
				var turn := fmod(whole, 10.0) + (share if i == 4 else clampf((share - (1.0 - step)) / step, 0.0, 1.0))
				_wheels[side * 10 + row * 5 + i].set_instance_shader_parameter(&"turn", turn)


func _exit_tree() -> void:
	if _nozzle != null and is_instance_valid(_nozzle) and _nozzle.get_parent() is Hands:
		(_nozzle.get_parent() as Hands).discard()
	elif _nozzle != null and is_instance_valid(_nozzle) and _nozzle.get_parent() == null:
		_nozzle.free()
