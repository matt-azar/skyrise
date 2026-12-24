class_name CathedralBellsClock
extends Prop
## The great clock's works: a going train with a pendulum and dead-beat escapement, a
## striking train with its count wheel and fly, and two weights to wind up. It keeps the
## computer's time once somebody has set it right. The origin is on the floor under the
## middle of the works, the front faces +X, and the dial is on the wall behind.
##
## The pendulum beats once in 1.5 seconds, so the escape wheel of 30 teeth turns in 90.
## Third 20/100 of that, center 15/120 of that, once in an hour, and the great wheel
## 24/144 of that. Places are (z, y), as in tools/cathedral/bells_clock.py.

signal struck(hour: int)

const GROUP := &"cathedral_bells_clock"
const FOLDER := "res://art/models/cathedral_bells/"
const GREAT := Vector2(-1.04, 1.45)
const CENTER := Vector2(-0.62, 1.58)
const THIRD := Vector2(-0.36, 1.653)
const ESCAPE := Vector2(-0.30, 1.854)
const PALLETS := Vector2(-0.30, 2.066)
const STRIKE := Vector2(0.95, 1.42)
const LOCKING := Vector2(0.65, 1.557)
const FLY := Vector2(0.50, 1.7125)
const COUNT := Vector2(1.07, 1.611)
const HANG := Vector3(-0.62, 2.62, -0.30)
const BEAT := 1.5
const SWING := 2.4 # Degrees to each side
const BLOW := 2.6 # Seconds between blows of the hour
const DAYS := 8.0
const LOW := 0.3 # Of the weights
const HIGH := 3.35
const TURNS := 14.0 # Of the crank, from bottom to top
const PULLEY := 4.42
const SET_AT := Vector3(0.262, 1.32, -0.05)
const TRUE_AT := Vector3(0.262, 1.32, -0.33)

@export var dial := Vector3(-2.5, 2.45, -0.62)

## The share of its line each weight has left, going and striking.
var wound: Array[float] = [0.09, 0.14]
## Seconds the hands are away from the right time.
var offset := -7.0 * 60.0

var _wheels: Dictionary[String, Node3D] = {}
var _weights: Array[Node3D] = []
var _lines: Array[MeshInstance3D] = []
var _cranks: Array[PropStation] = []
var _handles: Array[Node3D] = []
var _turned: Array[float] = [0.0, 0.0]
var _hands: Array[Node3D] = [] # Minute and hour, on the great dial and the two little ones.
var _pendulum: Node3D
var _setting: PropStation
var _now := 0.0 # Seconds the clock has gone since it was loaded, for the wheels
var _beats := -1
var _left := 0 # Blows still to strike
var _until := 0.0
var _blow_turn := 0.0 # Turns of the locking wheel
var _shown := -1
var _hour_at := -1
var _click := 0.0
var _oiled := 0.0
var _lever: Node3D
var _caught := false
var _pushed := 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	var scene := (load(FOLDER + "wheels.glb") as PackedScene).instantiate()
	for each: Array in [["great", GREAT, 0.0], ["center", CENTER, 0.10], ["third", THIRD, -0.03], ["escape", ESCAPE, 0.10], ["pallets", PALLETS, 0.10],
			["strike", STRIKE, 0.0], ["locking", LOCKING, 0.10], ["fly", FLY, 0.12], ["count", COUNT, 0.27]]:
		var at := each[1] as Vector2
		_wheels[each[0]] = _put(scene, each[0], Vector3(each[2], at.y, at.x))
	_pendulum = _put(scene, "pendulum", HANG)
	var hung: Array[Vector3] = [Vector3(-0.2, 0, -3.42), Vector3(-0.2, 0, 1.95)]
	for i: int in 2:
		_weights.append(_put(scene, "weight", hung[i]))
		var barrel: Vector2 = [GREAT, STRIKE][i]
		var up: Array[Vector3] = [Vector3(-0.2, barrel.y, barrel.x + 0.115), Vector3(-0.2, PULLEY, barrel.x + 0.115)]
		tube(up, 0.006, "cathedral_bells_steel")
		var over: Array[Vector3] = [Vector3(-0.2, PULLEY + 0.07, barrel.x + 0.185), Vector3(-0.2, PULLEY + 0.07, hung[i].z)]
		tube(over, 0.006, "cathedral_bells_steel")
		for z: float in [barrel.x + 0.185, hung[i].z + (0.07 if i == 0 else -0.07)]:
			var wheel := cylinder(0.07, 0.03, Vector3(-0.2, PULLEY, z), "cathedral_oak_loose")
			wheel.rotation.z = PI / 2.0
			box(Vector3(0.06, 0.3, 0.03), Vector3(-0.2, PULLEY + 0.13, z), "cathedral_iron")
		var line := cylinder(0.006, 1.0, hung[i], "cathedral_bells_steel")
		_lines.append(line)
		# A crank stands ready on each barrel.
		var turning := _put(scene, "crank", Vector3(0.40, barrel.y, barrel.x))
		_handles.append(turning)
		var side := [-1.0, 1.0][i] as float
		var hold := station(["Wind the going weight", "Wind the striking weight"][i], "[Space]  Hold to wind", Vector3(0.5, 0.7, 0.24), Vector3(0.46, barrel.y, barrel.x), Vector3(1.6, 1.72, barrel.x + 0.35 * side), Vector3(0.0, 1.62, barrel.x - 0.35 * side))
		hold.name = ["WindGoing", "WindStriking"][i]
		hold.rotation.y = PI / 2.0
		hold.view.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0)) * hold.view.transform
		_cranks.append(hold)
	# Bevels and rods carry the hour to the dial.
	var foot := Vector3(-0.82, CENTER.y, CENTER.x)
	var line_up := tube([Vector3(foot.x, foot.y - 0.03, foot.z), Vector3(foot.x, dial.y + 0.03, foot.z)], 0.012, "cathedral_bells_steel")
	line_up.name = "Rod"
	tube([Vector3(-0.5, foot.y, foot.z), Vector3(foot.x + 0.06, foot.y, foot.z)], 0.012, "cathedral_bells_steel")
	tube([Vector3(foot.x - 0.06, dial.y, foot.z), Vector3(dial.x + 0.05, dial.y, dial.z)], 0.012, "cathedral_bells_steel")
	for each: Array in [["bevel_a", foot + Vector3(0.06, 0, 0), 0.0], ["bevel_b", foot + Vector3(0, 0.06, 0), 90.0], ["bevel_c", Vector3(foot.x, dial.y - 0.06, foot.z), 90.0], ["bevel_d", Vector3(foot.x - 0.06, dial.y, foot.z), 0.0]]:
		var stand := pivot(each[1])
		stand.rotation_degrees.z = each[2]
		_wheels[each[0]] = _put(scene, "bevel", Vector3.ZERO, stand)
	scene.free()
	_build_dial()
	_build_setting()
	handle("Let it strike", Vector3(0.14, 0.4, 0.2), Vector3(0.34, 1.82, 0.12), func(_player: Player) -> void: _trip())
	_build_lever()
	for id: String in _wheels:
		(_wheels[id] as MeshInstance3D).visibility_range_end = 14.0
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	_turn_wheels()
	_show_weights()
	_show_hands(true)


func _put(scene: Node, id: String, at: Vector3, parent: Node3D = self) -> Node3D:
	return part((scene.get_node(NodePath(id)) as MeshInstance3D).mesh, at, parent)


# --- Time

## Seconds since midnight by the computer.
static func right_time() -> float:
	var clock := Time.get_datetime_dict_from_system()
	return float(clock.hour) * 3600.0 + float(clock.minute) * 60.0 + float(clock.second)


## What the hands say, in seconds since midnight.
func _hands_at() -> float:
	return fposmod(right_time() + offset, 86400.0)


func is_going() -> bool:
	return wound[0] > 0.0


func is_right() -> bool:
	return absf(offset) < 45.0


func _tick() -> void:
	var here := is_near()
	if not is_going():
		offset -= 0.5 # The hands stay where they stopped.
	else:
		wound[0] = maxf(wound[0] - 0.5 / (DAYS * 86400.0), 0.0)
	var hour := int(_hands_at() / 3600.0)
	if _hour_at >= 0 and hour != _hour_at and is_going() and not _setting.in_use():
		strike(posmod(hour - 1, 12) + 1)
	_hour_at = hour
	if here:
		_show_hands()
	if here != is_processing():
		set_process(here or _left > 0)


## The room is small and closed, so the works stand still while nobody is in it.
func is_near() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var at := to_local(camera.global_position)
	return at.y > -0.5 and at.y < 5.0 and at.length() < 9.0


func _process(delta: float) -> void:
	if is_going():
		_now += delta
		var beat := int(_now / BEAT)
		if beat != _beats:
			_beats = beat
			sound("cathedral_bells_tick" if beat % 2 == 0 else "cathedral_bells_tock", Vector3(0, ESCAPE.y, ESCAPE.x), -10.0 if _now > _oiled else -16.0, randf_range(0.99, 1.01))
	_turn_cranks(delta)
	_run_strike(delta)
	_turn_wheels()


func oil() -> void:
	_oiled = _now + 600.0


func _turn_wheels() -> void:
	# The wheel stands, then drops half a tooth just after the pendulum passes the middle.
	var phase := _now / BEAT
	_pendulum.rotation.x = deg_to_rad(SWING * cos(PI * phase))
	_wheels["pallets"].rotation.x = _pendulum.rotation.x * 1.3
	var steps := floorf(phase - 0.5) + smoothstep(0.0, 0.12, fposmod(phase - 0.5, 1.0))
	var escape := TAU * steps / 60.0
	_wheels["escape"].rotation.x = escape
	var third := _mesh(escape, 20, 100, ESCAPE, THIRD)
	_wheels["third"].rotation.x = third
	var center := _mesh(third, 15, 120, THIRD, CENTER)
	_wheels["center"].rotation.x = center
	_wheels["great"].rotation.x = _mesh(center, 24, 144, CENTER, GREAT)
	for id: String in ["bevel_a", "bevel_b", "bevel_c", "bevel_d"]:
		_wheels[id].rotation.x = center * (1.0 if id in ["bevel_a", "bevel_c"] else -1.0)
	var locking := TAU * _blow_turn
	_wheels["locking"].rotation.x = locking
	_wheels["fly"].rotation.x = _mesh(locking, 96, 12, LOCKING, FLY)
	var barrel := _mesh(locking, 12, 120, LOCKING, STRIKE)
	_wheels["strike"].rotation.x = barrel
	_wheels["count"].rotation.x = _mesh(barrel, 10, 78, STRIKE, COUNT)
	if _lever != null:
		var lift := fposmod(_blow_turn, 1.0)
		_lever.rotation.x = -0.24 * smoothstep(0.35, 0.92, lift) * (1.0 - smoothstep(0.96, 1.0, lift))


## The angle of a wheel driven by another, so that teeth meet gaps.
static func _mesh(angle: float, teeth: int, driven: int, from: Vector2, to: Vector2) -> float:
	var toward := atan2(to.y - from.y, from.x - to.x)
	return toward + PI - PI / driven + float(teeth) / driven * (toward - angle)


# --- Winding

func _turn_cranks(delta: float) -> void:
	for i: int in 2:
		if _cranks[i].is_held() and wound[i] < 1.0:
			var step := minf(delta * 0.95, (1.0 - wound[i]) * TURNS) # Turns
			wound[i] = minf(wound[i] + step / TURNS, 1.0)
			if wound[i] > 0.9985:
				wound[i] = 1.0
			_turned[i] += step
			_click += step
			if _click > 0.125:
				_click = 0.0
				sound("cathedral_bells_pawl", _handles[i].position, -9.0, randf_range(0.96, 1.04))
			if wound[i] >= 1.0:
				_on_top(i)
			_show_weights()
		_handles[i].rotation.x = TAU * _turned[i]


func _on_top(i: int) -> void:
	sound("cathedral_bells_lift", _weights[i].position, -6.0)
	_cranks[i].say_hint("The weight is at the top.")
	if wound[1 - i] < 0.97:
		Captions.say(self, "That is the %s weight, up for eight days. The %s one is still low." % (["going", "striking"] if i == 0 else ["striking", "going"]))
	else:
		Captions.say(self, "Both weights are up. Good for eight days." + ("" if is_right() else " The hands are %s." % _error()))
		Cathedral.keep(self, "clockwork")


func _error() -> String:
	var minutes := roundi(wrapf(offset, -43200.0, 43200.0) / 60.0)
	return "%d minute%s %s" % [absi(minutes), "" if absi(minutes) == 1 else "s", "slow" if minutes < 0 else "fast"]


func _show_weights() -> void:
	for i: int in 2:
		var y := lerpf(LOW, HIGH, wound[i])
		_weights[i].position.y = y
		_lines[i].position.y = (y + 0.72 + PULLEY) / 2.0
		_lines[i].scale.y = PULLEY - y - 0.72


# --- Hands

func _build_dial() -> void:
	var glass := StandardMaterial3D.new()
	var shade := Gradient.new()
	shade.colors = PackedColorArray([Color("c9d3e6"), Color("9fb0d2"), Color("5f74a6")])
	shade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var light := GradientTexture2D.new()
	light.gradient = shade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.36)
	light.fill_to = Vector2(1.0, 0.9)
	light.width = 256
	light.height = 256
	glass.albedo_texture = light
	glass.emission_enabled = true
	glass.emission_texture = light
	glass.emission_energy_multiplier = 0.75
	glass.roughness = 0.35
	part(_disc(1.16, glass), dial + Vector3(-0.03, 0, 0))
	var scene := (load(FOLDER + "hands.glb") as PackedScene).instantiate()
	for i: int in 2:
		_hands.append(_put(scene, ["minute", "hour"][i], dial + Vector3(-0.02 + 0.045 + 0.02 * i, 0, 0)))
	var boss := cylinder(0.06, 0.09, dial + Vector3(0.07, 0, 0), "cathedral_bells_brass")
	boss.rotation.z = PI / 2.0
	# Two little dials on the works: one to set the hands by, and one that is always right.
	for k: int in 2:
		var at: Vector3 = [SET_AT, TRUE_AT][k]
		var plate := cylinder(0.105, 0.012, at, "#d9cfb2 r0.5")
		plate.rotation.z = PI / 2.0
		var rim := part(Shapes.lathe(PackedVector2Array([Vector2(0.1, -0.012), Vector2(0.118, -0.012), Vector2(0.118, 0.012), Vector2(0.1, 0.012)]), Blocks.material("cathedral_bells_brass")), at)
		rim.rotation.z = PI / 2.0
		for hour: int in 12:
			var way := Vector2(sin(TAU * hour / 12.0), cos(TAU * hour / 12.0))
			var mark := box(Vector3(0.002, 0.02, 0.004 if hour % 3 else 0.009), at + Vector3(0.0065, way.y * 0.084, -way.x * 0.084), "#1d1a18 r0.6")
			mark.rotation.x = -TAU * hour / 12.0
		var name_plate := words(["HANDS", "TRUE"][k], 0.022, at + Vector3(0.0075, -0.035, 0), Color("1d1a18"), "serif_bold")
		name_plate.rotation.y = PI / 2.0
		name_plate.visibility_range_end = 6.0
		for i: int in 2:
			var small := _put(scene, ["minute", "hour"][i], at + Vector3(0.010 + 0.003 * i, 0, 0))
			small.scale = Vector3(0.12, 0.092, 0.12)
			_hands.append(small)
	scene.free()


## A round pane with its picture stretched over it, facing +X.
func _disc(radius: float, material: Material) -> ArrayMesh:
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.RIGHT])
	var marks := PackedVector2Array([Vector2(0.5, 0.5)])
	var corners := PackedInt32Array()
	for i: int in 65:
		var way := Vector2.from_angle(TAU * i / 64.0)
		points.append(Vector3(0, way.y, -way.x) * radius)
		normals.append(Vector3.RIGHT)
		marks.append(Vector2(0.5 + way.x * 0.5, 0.5 - way.y * 0.5))
		if i > 0:
			corners.append_array([0, i + 1, i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


func _build_setting() -> void:
	_setting = station("Set the hands", "[Left] [Right]  Move the hands      Set them by the little clock beside them", Vector3(0.6, 0.3, 0.14), Vector3(0.31, 1.32, -0.2), Vector3(1.02, 1.5, -0.19), Vector3(0.26, 1.33, -0.19))
	_setting.name = "Setting"
	_setting.rotation.y = PI / 2.0
	_setting.view.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0)) * _setting.view.transform
	_setting.field_of_view = 45.0


func _show_hands(silent := false) -> void:
	var seconds := _hands_at()
	if int(seconds) / 6 == _shown and not _setting.in_use():
		return
	_shown = int(seconds) / 6
	var minute := TAU * fposmod(seconds, 3600.0) / 3600.0
	var hour := TAU * fposmod(seconds, 43200.0) / 43200.0
	# The big dial faces the street, so in here its hands go round the other way.
	_hands[0].rotation.x = minute
	_hands[1].rotation.x = hour
	_hands[2].rotation.x = -minute
	_hands[3].rotation.x = -hour
	var right := right_time()
	_hands[4].rotation.x = -TAU * fposmod(right, 3600.0) / 3600.0
	_hands[5].rotation.x = -TAU * fposmod(right, 43200.0) / 43200.0
	if not silent and _setting.in_use():
		_setting.say_hint("[Left] [Right]  Move the hands      %s" % ("The hands are right" if is_right() else "The hands are " + _error()))


## Moves the hands by some minutes. They catch at the right time, and it returns true.
func set_by(minutes: float) -> bool:
	var before := wrapf(offset, -43200.0, 43200.0)
	offset = wrapf(before + minutes * 60.0, -43200.0, 43200.0)
	var caught := absf(before) > 45.0 and (is_right() or signf(before) != signf(offset)) and absf(offset) < 7200.0
	if caught:
		offset = 0.0
		sound("cathedral_bells_pawl", SET_AT, -6.0, 1.2)
		Captions.say(self, "Right to the minute.", 3.0)
	_hour_at = int(_hands_at() / 3600.0)
	_shown = -1
	_show_hands()
	return caught


func _physics_process(delta: float) -> void:
	if not _setting.in_use():
		return
	var push := _setting.stick().x
	if is_zero_approx(push):
		_caught = false
		_pushed = 0.0
	elif not _caught: # Once they are right, let go before they move on.
		_pushed += delta
		_caught = set_by(push * delta * lerpf(2.0, 40.0, clampf(_pushed / 2.5, 0.0, 1.0)))


# --- Striking

func _build_lever() -> void:
	_lever = pivot(Vector3(0.12, 1.9, 0.98))
	box(Vector3(0.02, 0.03, 0.62), Vector3(0, 0, -0.1), "cathedral_bells_steel", _lever)
	box(Vector3(0.05, 0.05, 0.05), Vector3(0, 0, 0.2), "cathedral_iron", _lever)
	box(Vector3(0.03, 0.26, 0.04), Vector3(0.12, 1.78, 0.98), "cathedral_bells_paint")
	tube([Vector3(0.12, 1.9, 1.18), Vector3(0.12, 4.68, 1.18)], 0.004, "cathedral_bells_steel") # The wire up to the hammer
	# What lets the train go.
	box(Vector3(0.012, 0.3, 0.02), Vector3(0.33, 1.78, 0.12), "cathedral_bells_steel")
	ball(0.022, Vector3(0.33, 1.95, 0.12), "cathedral_bells_brass")


func _trip() -> void:
	if _left > 0:
		Captions.say(self, "It has to finish counting.")
		return
	if wound[1] <= 0.0:
		Captions.say(self, "The striking weight is on the floor. Wind it.")
		return
	strike(posmod(int(_hands_at() / 3600.0) - 1, 12) + 1)


## Strikes an hour on the tenor.
func strike(hour: int) -> void:
	if _left > 0 or wound[1] <= 0.0:
		return
	_left = hour
	_until = 1.1
	set_process(true)
	if is_near():
		sound("cathedral_bells_lift", Vector3(0.1, 1.5, STRIKE.x), -8.0)
	struck.emit(hour)
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"hour", {"hour": hour})


func _run_strike(delta: float) -> void:
	if _left <= 0:
		return
	var before := floorf(_blow_turn)
	if _until > 0.0:
		_until -= delta
		if _until > 0.0:
			return
		if is_near():
			sound("cathedral_bells_train", Vector3(0, 1.6, FLY.x), -13.0)
	_blow_turn += delta / BLOW
	if floorf(_blow_turn) > before: # The lever drops, and the hammer falls.
		_left -= 1
		wound[1] = maxf(wound[1] - 1.0 / (156.0 * DAYS), 0.0)
		_show_weights()
		if is_near():
			sound("cathedral_bells_hammer", Vector3(0.1, 1.9, 1.0), -8.0)
			if _left > 0:
				sound("cathedral_bells_train", Vector3(0, 1.6, FLY.x), -13.0)
		var ring := CathedralBellsRing.of(self)
		if ring != null:
			ring.hammer()
		if _left <= 0:
			_blow_turn = roundf(_blow_turn)


func capture() -> Variant:
	return {"wound": wound, "offset": offset, "at": Time.get_unix_time_from_system()}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	var away := maxf(Time.get_unix_time_from_system() - float(saved.get("at", Time.get_unix_time_from_system())), 0.0)
	var kept: Array = saved.get("wound", wound)
	offset = float(saved.get("offset", offset))
	var could_go := float(kept[0]) * DAYS * 86400.0
	wound = [maxf(float(kept[0]) - away / (DAYS * 86400.0), 0.0), maxf(float(kept[1]) - minf(away, could_go) / (DAYS * 86400.0), 0.0)]
	if away > could_go: # It ran down, and stopped where it was.
		offset = wrapf(offset - (away - could_go), -43200.0, 43200.0)
	_hour_at = -1
	_shown = -1
	_show_weights()
	_show_hands(true)
