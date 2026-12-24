class_name BowlingPinsetter
extends Node3D
## The machine over the pins. In front, a bar sweeps and a table of ten cups
## lifts the standing pins and puts them back where they stood. Behind, a wheel
## brings fallen pins up from the pit.

signal finished

const HIGH := 0.62 # How far the table lifts.
const RING := 0.6
const WHEEL := Vector3(-0.2, 0.755, -20.5)
const BAR_FRONT := -17.99
const BAR_BACK := -19.75
const BAR_UP := 0.72

static var _wheel_mesh: ArrayMesh

var busy := false
## Taken apart, and never runs.
var broken := false

var _pins: BowlingPins
var _table: Node3D
var _bar: Node3D
var _wheel: Node3D
var _motor: Node3D
var _roller: Node3D
var _lamp: MeshInstance3D
var _lift_ball: MeshInstance3D
var _noise: AudioStreamPlayer3D
var _carried: Array[BowlingPin] = []
var _swept: Array[BowlingPin] = []
var _holding := false
var _spin := 0.0
var _tween: Tween


func _init(pins: BowlingPins, is_broken: bool) -> void:
	name = "Pinsetter"
	_pins = pins
	broken = is_broken


## `prop` makes the parts, so they share the house way of making them.
func build(prop: Prop) -> void:
	var steel := "#9a9ea1 r0.35 m1"
	_table = prop.pivot(Vector3(0, HIGH, 0), self)
	var middle := (BowlingPlay.HEAD_PIN * 2 - BowlingPlay.ROW * 3) / 2.0
	prop.box(Vector3(1.34, 0.03, 1.06), Vector3(0, 0.53, middle), "#1d6b6e r0.45", _table)
	prop.box(Vector3(1.4, 0.06, 0.05), Vector3(0, 0.54, middle + 0.53), steel, _table)
	for number: int in 10:
		var at := BowlingPlay.spot(number + 1)
		prop.lathe([Vector2(0.03, 0.13), Vector2(0.052, 0.1), Vector2(0.056, 0.0), Vector2(0.05, 0.0), Vector2(0.046, 0.1), Vector2(0.028, 0.12)],
				Vector3(at.x, 0.4, at.z), "#23211f r0.5", _table)
	_bar = prop.pivot(Vector3(0, BAR_UP, BAR_FRONT), self)
	prop.rounded(Vector3(1.48, 0.17, 0.035), 0.015, Vector3(0, 0.115, 0), "#efe2c6 r0.45", _bar)
	prop.box(Vector3(1.44, 0.035, 0.04), Vector3(0, 0.115, 0.002), "#d4622a r0.4", _bar)
	for x: float in [-0.7, 0.7]:
		prop.box(Vector3(0.03, 0.62, 0.02), Vector3(x, 0.45, -0.03), steel, _bar)
	_build_back(prop, steel)
	set_process(false)


## The wheel, motor and rack that people see from the corridor.
func _build_back(prop: Prop, steel: String) -> void:
	_wheel = prop.pivot(WHEEL, self)
	if _wheel_mesh == null:
		_wheel_mesh = _make_wheel()
	prop.part(_wheel_mesh, Vector3.ZERO, _wheel)
	for i: int in 9:
		if i in [2, 5]:
			continue
		var pin := BowlingPin.look()
		_wheel.add_child(pin)
		var angle := TAU * (i + 0.5) / 9.0
		pin.transform = Transform3D(Basis(Vector3.BACK, angle) * Basis(Vector3.BACK, PI / 2.0),
				Vector3(sin(-angle), cos(angle), 0) * 0.47)
		pin.translate_object_local(Vector3(0, -0.19, 0))
	for i: int in 3: # On their way forward down the chute.
		var pin := BowlingPin.look()
		add_child(pin)
		pin.position = Vector3(-0.39, 1.478 + 0.034 * i, -20.35 - 0.135 * i)
		pin.rotation = Vector3(0, 0, -PI / 2.0)
		if broken and i > 0:
			pin.hide()
	_motor = prop.pivot(Vector3(0.63, 0.27, -20.74), self)
	prop.cylinder(0.065, 0.05, Vector3.ZERO, steel, _motor).rotation.x = PI / 2.0
	prop.box(Vector3(0.09, 0.018, 0.056), Vector3.ZERO, "#23211f r0.6", _motor)
	_roller = prop.pivot(Vector3(0, 0.12, -20.78), self)
	prop.cylinder(0.045, 1.55, Vector3.ZERO, "#3b3630 r0.8", _roller).rotation.z = PI / 2.0
	prop.box(Vector3(1.5, 0.012, 0.1), Vector3.ZERO, "#5b5348 r0.8", _roller)
	_lamp = prop.cylinder(0.016, 0.012, Vector3(0.74, 1.655, -20.91), "#1f3a28 r0.3", self)
	_lamp.rotation.x = PI / 2.0
	prop.words("PINWELL AUTOMATIC", 0.13, Vector3(0.12, 1.96, -20.888), Color("1d4a4c"), "sign", self).rotation.y = PI
	prop.words("POWER", 0.022, Vector3(0.68, 1.655, -20.913), Color("efe2c6"), "sign", self).rotation.y = PI
	_lift_ball = BowlingBall.look(12)
	_lift_ball.hide()
	add_child(_lift_ball)
	var belt: Array[Vector3] = [Vector3(0.63, 0.205, -20.76), Vector3(-0.2, 0.66, -20.76), Vector3(-0.29, 0.75, -20.76), Vector3(-0.22, 0.85, -20.76),
			Vector3(-0.14, 0.85, -20.76), Vector3(0.68, 0.33, -20.76), Vector3(0.69, 0.25, -20.76), Vector3(0.63, 0.205, -20.76)]
	if broken:
		# The wheel leans in its frame, the belt hangs off a nail and the motor is open.
		_wheel.position += Vector3(0.1, -0.13, -0.12)
		_wheel.rotation = Vector3(-0.17, 0.1, 0.5)
		prop.tube([Vector3(0.36, 1.27, -20.89), Vector3(0.3, 0.9, -20.9), Vector3(0.33, 0.62, -20.9), Vector3(0.42, 0.58, -20.9),
				Vector3(0.46, 0.9, -20.9), Vector3(0.38, 1.27, -20.89)], 0.011, "#161616 r0.7", self)
		_motor.position += Vector3(-0.2, -0.2, -0.05)
		_motor.rotation.x = PI / 2.0
	else:
		prop.tube(belt, 0.011, "#161616 r0.7", self)
		var hub := prop.cylinder(0.095, 0.04, Vector3(0, 0, -0.26), steel, _wheel)
		hub.rotation.x = PI / 2.0
		_noise = prop.loop("loop_bowling_machine", Vector3(0, 1.0, -20.0), -9.0, 40.0, self)
		_shine("#36d07a r0.3 g2")


static func _make_wheel() -> ArrayMesh:
	var paint := Blocks.material("#c9682f r0.45 m0.2")
	var inner := Blocks.material("#8d9194 r0.4 m1")
	var pieces: Array[Mesh] = []
	var places: Array[Transform3D] = []
	var turned := Basis(Vector3.RIGHT, PI / 2.0)
	for z: float in [-0.14, 0.11]:
		# The near side is only a rim, so the pins in its pockets can be seen.
		var hole := 0.545 if z < 0.0 else 0.37
		pieces.append(Shapes.lathe(PackedVector2Array([Vector2(hole, 0), Vector2(RING, 0), Vector2(RING, 0.025), Vector2(hole, 0.025), Vector2(hole, 0)]), paint, 40))
		places.append(Transform3D(turned, Vector3(0, 0, z + 0.025)))
	pieces.append(Shapes.lathe(PackedVector2Array([Vector2(RING, -0.13), Vector2(RING + 0.012, -0.13), Vector2(RING + 0.012, 0.13), Vector2(RING, 0.13), Vector2(RING, -0.13)]), paint, 40))
	places.append(Transform3D(turned, Vector3.ZERO))
	for i: int in 9:
		pieces.append(Blocks.box_mesh(Vector3(0.012, 0.24, 0.22), "#8d9194 r0.4 m1"))
		var fin := Basis(Vector3.BACK, TAU * i / 9.0)
		places.append(Transform3D(fin, fin * Vector3(0, 0.49, 0)))
	for i: int in 3:
		pieces.append(Blocks.box_mesh(Vector3(0.05, 1.12, 0.02), "#8d9194 r0.4 m1"))
		places.append(Transform3D(Basis(Vector3.BACK, TAU * i / 6.0), Vector3(0, 0, -0.15)))
	var tools: Dictionary[Material, SurfaceTool] = {paint: SurfaceTool.new(), inner: SurfaceTool.new()}
	for material: Material in tools:
		tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[material].set_material(material)
	for i: int in pieces.size():
		var arrays := pieces[i].surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[pieces[i].surface_get_material(0)].append_from(plain, 0, places[i])
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(made)
	return made


## Clears what fell and leaves `next` standing. With `same`, those pins are up
## already: they are lifted out of the way and put back without being moved.
func cycle(next: Array[int], same: bool) -> void:
	busy = true
	_swept.clear()
	_carried.clear()
	for pin: BowlingPin in _pins.pins:
		pin.freeze = true
		if same and pin.number in next:
			_carried.append(pin)
		elif pin.out:
			_swept.append(pin)
	_spin = 1.0
	set_process(true)
	_noise.play()
	_shine("#ffb030 r0.3 g3")
	_tween = create_tween()
	_say("bowling_bar")
	_tween.tween_method(_move_bar.bind(BAR_FRONT), BAR_UP, 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if not _carried.is_empty():
		_lower()
		_tween.tween_callback(_grip)
		_raise()
	_say("bowling_sweep")
	_tween.tween_method(_sweep, BAR_FRONT, BAR_BACK, 0.75).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_sweep, BAR_BACK, BAR_FRONT, 0.55).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		if same:
			return
		_pins.rack(next)
		for pin: BowlingPin in _pins.pins:
			if pin.out:
				_carried.append(pin)
		_grip())
	_lower()
	_tween.tween_callback(_let_go)
	_raise()
	_tween.tween_method(_move_bar.bind(BAR_FRONT), 0.0, BAR_UP, 0.4).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		busy = false
		_shine("#36d07a r0.3 g2")
		finished.emit())


## The ball climbs the rails behind and leaves for the front.
func lift(pounds: int) -> void:
	_lift_ball.material_override = BowlingBall.skin(pounds)
	_lift_ball.position = Vector3(0.335, 0.18, -20.3)
	_lift_ball.show()
	_spin = 1.0
	set_process(true)
	var climb := create_tween()
	for at: Vector3 in [Vector3(0.335, 0.19, -20.6), Vector3(0.335, 0.8, -20.66), Vector3(0.335, 1.3, -20.6), Vector3(0.335, 1.42, -20.25)]:
		climb.tween_property(_lift_ball, ^"position", at, 0.3)
	climb.tween_callback(_lift_ball.hide)


func _lower() -> void:
	_say("bowling_table")
	_tween.tween_method(_set_table, HIGH, 0.0, 0.85).set_trans(Tween.TRANS_SINE)


func _raise() -> void:
	_tween.tween_method(_set_table, 0.0, HIGH, 0.75).set_trans(Tween.TRANS_SINE).set_delay(0.12)


func _say(id: String) -> void:
	_tween.tween_callback(func() -> void: Sounds.play(self, id, Vector3(0, 0.6, -18.6), -4.0))


func _grip() -> void:
	_holding = true
	_set_table(_table.position.y)


func _let_go() -> void:
	_holding = false
	_carried.clear()


func _set_table(height: float) -> void:
	_table.position.y = height
	if _holding:
		for pin: BowlingPin in _carried:
			pin.position.y = BowlingPlay.TOP + height


func _move_bar(height: float, z: float) -> void:
	_bar.position = Vector3(0, height, z)


## Pins the bar reaches slide along in front of it and drop into the pit.
func _sweep(z: float) -> void:
	var backward := z < _bar.position.z
	_bar.position.z = z
	if not backward:
		for pin: BowlingPin in _swept:
			pin.set_out(false)
		return
	for pin: BowlingPin in _swept:
		if pin.position.z > z - 0.1:
			var on_deck := pin.position.z > BowlingPlay.DECK_END
			pin.position.z = z - 0.1
			pin.rotate_y(0.04)
			if on_deck and pin.basis.y.y > 0.6: # One that was up on the gutter's edge.
				pin.basis = Basis(Vector3.RIGHT, -PI / 2.0)
		if pin.position.z < BowlingPlay.DECK_END:
			pin.position.y = maxf(pin.position.y - 0.012, -0.08)


func _process(delta: float) -> void:
	if not busy:
		_spin = move_toward(_spin, 0.0, delta * 0.45)
		if _spin <= 0.0 and not _lift_ball.visible:
			_noise.stop()
			set_process(false)
			return
	_noise.pitch_scale = 0.6 + 0.4 * _spin
	_wheel.rotate_z(-delta * 1.7 * _spin)
	_motor.rotate_z(-delta * 17.0 * _spin)
	_roller.rotate_x(delta * 6.0 * _spin)


func _shine(paint: String) -> void:
	(_lamp.mesh as CylinderMesh).material = Blocks.material(paint)
