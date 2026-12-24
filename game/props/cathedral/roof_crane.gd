class_name CathedralRoofCrane
extends Prop
## The great treadwheel. The player walks in it to wind a load up out of the vault's pocket, then
## swings it in over the rail. The origin is on the floor under the wheel, whose axle runs along Z.

const AXLE := Vector3(0, 2.4, 0)
const RADIUS := 2.0 ## Where the feet go.
const DRUM := 0.21
const EYE := Vector3(0, 2.02, 0)
const LEAD := Vector3(-2.9, 3.0, 1.0) ## The first sheave, under the truss
const HOOK := Vector3(-6.1, 3.0, 1.0) ## The one over the pocket, on a trolley that runs along Z
const LOW := -1.3
const HIGH := 1.12
const LANDING := -0.85 ## The trolley's Z over the floor
const WALK := 1.25 ## Meters a second
const SLOTS: Array[Vector3] = [Vector3(-4.75, 0, -0.85), Vector3(-7.75, 0, -0.85), Vector3(-9.0, 0, -0.8), Vector3(-9.0, 0, -2.3)]
const LOADS: Array[String] = ["crate", "boss", "gull", "chair"]
const WORDS: Array[String] = ["Crate 10,902, from Sund. It has only taken since 1911.", "A boss for the crossing. The bell, and nobody to hang it.",
		"A stone gull. It is not on the list. It does not look sorry.", "An armchair. The label says: Tolliver, attic, and about time."]

## How many loads are up, and how high the next one hangs.
var landed := 0
var hung := LOW

var station_: PropStation
var _wheel: Node3D
var _trolley: Node3D
var _load: Node3D
var _ropes: Array[MeshInstance3D] = []
var _things: Array[Node3D] = []
var _solids: Array[CollisionShape3D] = []
var _seat: Seat
var _swing: Interactable
var _look := Vector2(1.45, -0.06)
var _speed := 0.0
var _turned := 0.0
var _teeth := 0
var _creak: AudioStreamPlayer3D
var _busy := false
var _told := false


func _ready() -> void:
	remember()
	_wheel = pivot(AXLE)
	part(CathedralRoof.mesh("wheel"), Vector3.ZERO, _wheel)
	_trolley = pivot(HOOK)
	var truck := BowlingAssembly.new()
	for side: float in [-0.17, 0.17]:
		truck.box(Vector3(0.05, 0.8, 0.09), Vector3(side, 0.32, 0), CathedralRoof.IRON)
		truck.cylinder(0.09, 0.05, Vector3(side, 0.75, 0), CathedralRoof.IRON, Vector3(0, 0, 90), 14)
	truck.box(Vector3(0.42, 0.06, 0.09), Vector3(0, 0.0, 0), CathedralRoof.IRON)
	part(truck.build(), Vector3.ZERO, _trolley)
	for at: Vector3 in [LEAD, HOOK]:
		var sheave := BowlingAssembly.new()
		sheave.lathe([Vector2(0, -0.04), Vector2(0.13, -0.04), Vector2(0.105, -0.012), Vector2(0.105, 0.012), Vector2(0.13, 0.04), Vector2(0, 0.04)], Vector3.ZERO, CathedralRoof.OAK, Vector3(90, 0, 0), 18)
		part(sheave.build(), Vector3.ZERO if at == HOOK else at, _trolley if at == HOOK else self)
	var line := CathedralRoof.rope_mesh(0.02)
	for i: int in 3:
		_ropes.append(part(line, Vector3.ZERO))
	_load = pivot(Vector3.ZERO)
	var hook := BowlingAssembly.new()
	hook.tube([Vector3(0, 0.34, 0), Vector3(0, 0.2, 0), Vector3(0.05, 0.14, 0), Vector3(0.05, 0.07, 0), Vector3(0, 0.03, 0), Vector3(-0.05, 0.07, 0)], 0.014, CathedralRoof.IRON, 7)
	part(hook.build(), Vector3(0, 0.75, 0), _load)
	for i: int in LOADS.size():
		var thing := pivot(Vector3.ZERO)
		_make(LOADS[i], thing)
		_things.append(thing)
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.72, 0.75, 0.66) if i != 3 else Vector3(0.8, 0.4, 0.66)
		solid.shape = shape
		solid.position = SLOTS[i] + Vector3.UP * shape.size.y / 2.0
		add_child(solid)
		_solids.append(solid)
	station_ = station("Step into the wheel", "[W]  Walk, wind up      [S]  Walk back, let down      [Mouse]  Look      [Esc]  Step out",
			Vector3(1.6, 1.5, 0.5), Vector3(0, 1.0, 0.62), EYE, EYE + Vector3.LEFT)
	station_.field_of_view = 78.0
	station_.began.connect(_begin)
	station_.finished.connect(func() -> void: _creak.stop())
	station_.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative * 0.0024 * Settings.mouse_sensitivity
			_look = Vector2(clampf(_look.x - by.x, -0.4, 3.5), clampf(_look.y - by.y, -0.9, 0.9)))
	_swing = handle("Swing it in", Vector3(0.9, 1.0, 0.9), Vector3.ZERO, func(_player: Player) -> void: _bring_in(), _load)
	_swing.position.y = 0.4
	_creak = loop("loop_cathedral_roof_wheel", AXLE, -5.0, 22.0)
	_show()


func _make(what: String, on: Node3D) -> void:
	var made := BowlingAssembly.new()
	match what:
		"crate":
			made.box(Vector3(0.6, 0.5, 0.52), Vector3(0, 0.29, 0), "#8d6f4a r0.85")
			for x: float in [-0.27, 0.27]:
				made.box(Vector3(0.09, 0.56, 0.57), Vector3(x, 0.29, 0), "#7a5d3c r0.85")
			for z: float in [-0.27, 0.27]:
				made.box(Vector3(0.6, 0.08, 0.03), Vector3(0, 0.06, z), "#7a5d3c r0.85")
				made.box(Vector3(0.6, 0.08, 0.03), Vector3(0, 0.52, z), "#7a5d3c r0.85")
			made.text("10,902", 0.13, Vector3(0, 0.32, 0.263), "#231c17 r0.9", "serif_bold")
			made.text("SUND", 0.07, Vector3(0, 0.2, 0.263), "#231c17 r0.9", "serif_bold")
		"boss":
			var stone := part(CathedralRoof.mesh("boss_bell"), Vector3(0, 0.02, 0), on)
			stone.rotation.y = 0.4
			for x: float in [-0.2, 0.2]:
				made.box(Vector3(0.09, 0.03, 0.7), Vector3(x, 0.01, 0), "#7a5d3c r0.85")
		"gull":
			var stone := part(CathedralRoof.mesh("gull"), Vector3(0, 0.05, 0), on)
			stone.scale = Vector3.ONE * 1.25
			made.box(Vector3(0.5, 0.05, 0.45), Vector3(0, 0.025, 0), "#7a5d3c r0.85")
		"chair":
			made.rounded(Vector3(0.62, 0.16, 0.6), 0.05, Vector3(0, 0.34, 0.02), "cathedral_cobalt_loose")
			made.rounded(Vector3(0.7, 0.2, 0.62), 0.03, Vector3(0, 0.18, 0), "#4a2c1e r0.6")
			made.rounded(Vector3(0.64, 0.66, 0.15), 0.06, Vector3(0, 0.66, -0.27), "cathedral_cobalt_loose", Vector3(-9, 0, 0))
			for x: float in [-0.35, 0.35]:
				made.rounded(Vector3(0.13, 0.34, 0.62), 0.05, Vector3(x, 0.42, 0.0), "cathedral_cobalt_loose")
				for z: float in [-0.24, 0.24]:
					made.cylinder(0.02, 0.09, Vector3(x * 0.85, 0.045, z), CathedralRoof.OAK, Vector3.ZERO, 8)
			_seat = Seat.new()
			_seat.name = "Seat"
			_seat.size = Vector3(0.6, 0.95, 0.6)
			_seat.position = Vector3(0, 0.43, 0.04)
			_seat.enabled = false
			on.add_child(_seat)
	part(made.build(), Vector3.ZERO, on)
	var sling := BowlingAssembly.new()
	for x: float in [-0.3, 0.3]:
		sling.tube([Vector3(x, 0.05, 0), Vector3(x * 1.1, 0.5, 0), Vector3(0, 0.84, 0)], 0.012, CathedralRoof.ROPE, 5)
	part(sling.build(), Vector3.ZERO, on).name = "Sling"


func capture() -> Dictionary:
	return {"landed": landed, "hung": hung}


func restore(state: Dictionary) -> void:
	landed = clampi(int(state.get("landed", 0)), 0, LOADS.size())
	hung = clampf(float(state.get("hung", LOW)), LOW, HIGH)
	_show()


## Puts everything where it stands when nothing moves.
func _show() -> void:
	for i: int in LOADS.size():
		var up := i < landed
		_things[i].visible = i <= landed
		_solids[i].disabled = not up
		(_things[i].get_node(^"Sling") as Node3D).visible = not up
		_set_parent(_things[i], self if up else _load)
		_things[i].transform = Transform3D(Basis(Vector3.UP, [0.0, 0.0, 0.5, 0.35][i]), SLOTS[i]) if up else Transform3D.IDENTITY
	_seat.enabled = landed > 3
	_trolley.position = HOOK
	_hang()


func _set_parent(node: Node3D, to: Node3D) -> void:
	if node.get_parent() != to:
		node.get_parent().remove_child(node)
		to.add_child(node)


func _hang() -> void:
	_load.position = Vector3(_trolley.position.x, hung, _trolley.position.z)
	CathedralRoof.stretch(_ropes[0], AXLE + Vector3(0, DRUM, 1.0), LEAD + Vector3(0.06, 0.1, 0))
	CathedralRoof.stretch(_ropes[1], LEAD + Vector3(0, 0.12, 0), _trolley.position + Vector3(0.05, 0.1, 0))
	CathedralRoof.stretch(_ropes[2], _load.position + Vector3.UP * 1.08, _trolley.position + Vector3(-0.1, 0, 0))
	_swing.enabled = is_up() and not _busy and landed < LOADS.size()


func is_up() -> bool:
	return hung >= HIGH - 0.01


func _begin() -> void:
	_look = Vector2(1.45, -0.06)
	_told = false
	if landed >= LOADS.size():
		Captions.say(self, "Nothing left down there. It still turns nicely.", 3.0)


func _process(delta: float) -> void:
	var walking := -station_.stick().y if station_.in_use() else 0.0
	if _busy or (walking > 0.0 and is_up() and landed < LOADS.size()) or (walking < 0.0 and hung <= LOW):
		walking = 0.0
	_speed = move_toward(_speed, walking * WALK, delta * 1.6)
	if absf(_speed) > 0.001:
		var by := _speed * delta / RADIUS
		_turned += by
		# Facing -X and walking forward brings the treads ahead down toward the feet.
		_wheel.rotation.z = wrapf(_wheel.rotation.z + by, -PI, PI)
		if landed < LOADS.size():
			hung = clampf(hung + by * DRUM, LOW, HIGH)
			_hang()
		var tooth := floori(_turned / 0.22)
		if tooth != _teeth:
			_teeth = tooth
			if _speed > 0.0:
				sound("cathedral_roof_pawl", AXLE + Vector3(0, -0.3, 1.3), -13.0, randf_range(0.95, 1.05))
			if tooth % 3 == 0:
				sound("cathedral_roof_tread", AXLE - Vector3(0, RADIUS, 0), -12.0, randf_range(0.9, 1.1))
	if absf(_speed) > 0.05 != _creak.playing:
		_creak.playing = absf(_speed) > 0.05
	_creak.pitch_scale = clampf(absf(_speed) / WALK, 0.5, 1.1)
	if station_.in_use():
		var bob := sin(_turned * RADIUS / 0.7 * PI) * 0.025
		station_.aim(global_transform * Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, 0)), EYE + Vector3(0, bob, 0)))
		if is_up() and landed < LOADS.size() and not _told:
			_told = true
			sound("cathedral_roof_pawl", AXLE, -4.0, 0.7)
			Captions.say(self, "The pawl drops and holds. Step out and swing it in.", 4.0)


func _bring_in() -> void:
	if _busy or not is_up():
		return
	_busy = true
	_swing.enabled = false
	sound("cathedral_roof_trolley", _trolley.position, -5.0)
	var which := landed
	var way := create_tween()
	way.tween_method(func(z: float) -> void:
		_trolley.position.z = z
		_hang(), HOOK.z, LANDING, 2.0).set_trans(Tween.TRANS_SINE)
	way.tween_method(func(to: float) -> void:
		hung = to
		_hang(), HIGH, 0.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await way.finished
	sound("cathedral_roof_block", _load.position, -3.0, 0.8)
	Captions.say(self, WORDS[which], 5.0)
	fact("cathedral_crane_" + LOADS[which])
	# Somebody tidies it to one side, and hooks the next one on, once nobody looks.
	var here := Cathedral.of(self)
	if here != null:
		await here.when_unseen(self, _load.position + Vector3.UP * 0.4, func() -> void: pass)
	if not is_inside_tree():
		return
	landed = which + 1
	hung = LOW
	_busy = false
	_show()
