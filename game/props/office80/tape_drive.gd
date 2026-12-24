extends Prop
## A reel-to-reel tape drive as tall as a man. The door opens, reels go on the
## left hub, and LOAD draws a loop of tape down into each vacuum column. The
## motor in the middle pulls the tape in jerks, and the big reels chase it.

enum State { STOPPED, LOADING, RUNNING, REWINDING, UNLOADING }

const LEFT := Vector3(-0.172, 1.47, 0.222)
const RIGHT := Vector3(0.172, 1.47, 0.222)
const COLUMN_TOP := 1.175
const COLUMN_X := 0.13
const LOOP_WIDTH := 0.062
const SHORT := 0.12
const LONG := 0.36
const AWAKE := 13.0 # Nobody sees the reels turn from further away.
const TAPE := "#2c1c14 r0.3"
const LAMPS := {"SELECT": "ffb000", "READY": "62f08a", "BUSY": "ff5a30"}

## Which drive this is, for the terminals.
@export var number := 1
## The reel it starts with, from data/office80/tapes.json, or empty.
@export var reel := ""
@export var starts_loaded := true

var state := State.STOPPED

var _door: Node3D
var _is_open := false
var _glass_handle: Interactable
var _hub: Interactable
var _left: Node3D
var _right: Node3D
var _threaded: Node3D
var _loops: Array[Node3D] = []
var _depths: Array[float] = [0.0, 0.0]
var _spins: Array[float] = [0.0, 0.0]
var _wanted: Array[float] = [0.0, 0.0]
var _pull := 0.0
var _next_pull := 0.0
var _clock := 0.0
var _hum: AudioStreamPlayer3D
var _winding: AudioStreamPlayer3D
var _music: AudioStreamPlayer3D
var _lamps: Dictionary[String, MeshInstance3D] = {}


func _ready() -> void:
	add_to_group(&"office80_tape_drives")
	_make_door()
	_make_panel()
	_make_tape()
	_hub = handle("", Vector3(0.27, 0.27, 0.04), LEFT, _use_hub)
	_hub.enabled = false
	_hum = loop("loop_office80_tape_run", Vector3(0, 1.2, 0.2), -13.0, 11.0)
	_winding = loop("loop_office80_tape_rewind", Vector3(0, 1.4, 0.2), -13.0, 11.0)
	_music = loop("loop_office80_tape_music", Vector3(0, 1.7, 0.3), -13.0, 9.0)
	_right = Office80Reel.make("")
	_right.position = RIGHT
	add_child(_right)
	_show_reel()
	_settle(State.RUNNING if not reel.is_empty() and starts_loaded else State.STOPPED)
	remember()


## The reel that can be read now, or "".
func ready_reel() -> String:
	return reel if state == State.RUNNING else ""


func capture() -> Dictionary:
	return {"reel": reel, "running": state != State.STOPPED and state != State.UNLOADING, "open": _is_open}


func restore(saved: Dictionary) -> void:
	reel = String(saved.get("reel", ""))
	if not Office80Tessera.reels().has(reel):
		reel = ""
	_show_reel()
	_settle(State.RUNNING if saved.get("running", false) and not reel.is_empty() else State.STOPPED)
	if saved.get("open", false) and state == State.STOPPED:
		_set_door(true, false)


func _make_door() -> void:
	_door = pivot(Vector3(-0.344, 0, 0.352))
	var steel := "#cfc4a8 r0.55"
	rounded(Vector3(0.69, 0.035, 0.022), 0.006, Vector3(0.344, 0.648, 0), steel, _door)
	rounded(Vector3(0.69, 0.035, 0.022), 0.006, Vector3(0.344, 1.662, 0), steel, _door)
	rounded(Vector3(0.032, 1.04, 0.022), 0.006, Vector3(0.016, 1.155, 0), steel, _door)
	rounded(Vector3(0.032, 1.04, 0.022), 0.006, Vector3(0.672, 1.155, 0), steel, _door)
	rounded(Vector3(0.012, 0.12, 0.022), 0.005, Vector3(0.672, 1.15, 0.018), "chrome", _door)
	var pane := box(Vector3(0.63, 0.99, 0.004), Vector3(0.344, 1.155, 0), "#a8b4ac r0.04 a0.10", _door)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass_handle = handle("Open the glass door", Vector3(0.69, 1.05, 0.03), Vector3(0.344, 1.155, 0.01),
			func(_player: Player) -> void: _use_door(), _door)


func _make_panel() -> void:
	words("TESSERA  %d" % number, 0.026, Vector3(-0.225, 1.77, 0.3515), Color("e6dcc0"), "sign")
	var x := -0.10
	for id: String in LAMPS:
		_lamps[id] = rounded(Vector3(0.042, 0.018, 0.006), 0.002, Vector3(x, 1.772, 0.352), "#3a2018 r0.4")
		words(id, 0.011, Vector3(x, 1.75, 0.352), Color("cfc4a8"), "sign")
		x += 0.052
	x = 0.115
	for button: Array in [["LOAD", "#c79a34 r0.5", _press_load], ["REWIND", "#cfc4a8 r0.5", _press_rewind], ["UNLOAD", "#b5562a r0.5", _press_unload]]:
		var cap := rounded(Vector3(0.062, 0.036, 0.016), 0.004, Vector3(x, 1.758, 0.356), button[1])
		words(button[0], 0.013, Vector3(0, 0, 0.0085), Color("26201a"), "sign", cap)
		var action: Callable = button[2]
		handle({"LOAD": "Load the tape", "REWIND": "Rewind", "UNLOAD": "Unload the tape"}[button[0]], Vector3(0.07, 0.06, 0.03), Vector3(x, 1.758, 0.362), func(_player: Player) -> void:
			sound("office80_panel_button", cap.position, -9.0)
			var push := create_tween()
			push.tween_property(cap, "position:z", 0.350, 0.05)
			push.tween_property(cap, "position:z", 0.356, 0.12)
			action.call())
		x += 0.078


## The tape itself: from reel to roller to column to head, and back.
func _make_tape() -> void:
	_threaded = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var loop_at := pivot(Vector3(side * COLUMN_X, COLUMN_TOP, 0.214), _threaded)
		_loops.append(loop_at)
		for edge: float in [-0.5, 0.5]:
			var strip := box(Vector3(0.0012, 1.0, 0.0125), Vector3.ZERO, TAPE, loop_at)
			strip.position.x = edge * LOOP_WIDTH
		var bend: Array[Vector2] = []
		for i: int in 11:
			bend.append(Vector2(-cos(PI * i / 10.0), -sin(PI * i / 10.0)) * LOOP_WIDTH / 2.0)
		for i: int in 11:
			bend.append(Vector2(cos(PI * i / 10.0), -sin(PI * i / 10.0)) * (LOOP_WIDTH / 2.0 - 0.0012))
		part(Shapes.prism(PackedVector2Array(bend), 0.0125, Blocks.material(TAPE)), Vector3.ZERO, loop_at)
		var way: Array[Vector2] = [
			Vector2(side * 0.262, 1.392), Vector2(side * 0.293, 1.262), Vector2(side * 0.283, 1.237), Vector2(side * 0.262, 1.232),
			Vector2(side * 0.194, 1.243), Vector2(side * 0.178, 1.243), Vector2(side * (COLUMN_X + LOOP_WIDTH / 2.0), 1.225), Vector2(side * (COLUMN_X + LOOP_WIDTH / 2.0), COLUMN_TOP),
		]
		var inner: Array[Vector2] = [
			Vector2(side * (COLUMN_X - LOOP_WIDTH / 2.0), COLUMN_TOP), Vector2(side * 0.1, 1.236), Vector2(side * 0.078, 1.2515), Vector2(side * 0.02, 1.2625), Vector2(0, 1.263),
		]
		for path: Array[Vector2] in [way, inner]:
			for i: int in path.size() - 1:
				var strip := box(Vector3(path[i].distance_to(path[i + 1]) + 0.001, 0.0012, 0.0125), Vector3.ZERO, TAPE, _threaded)
				var middle := (path[i] + path[i + 1]) / 2.0
				strip.position = Vector3(middle.x, middle.y, 0.222)
				strip.rotation.z = (path[i + 1] - path[i]).angle()


func _show_loops() -> void:
	for i: int in 2:
		var depth := maxf(_depths[i], 0.004)
		var parts := _loops[i].get_children()
		for strip: Node in parts.slice(0, 2):
			(strip as Node3D).scale.y = depth
			(strip as Node3D).position.y = -depth / 2.0
		(parts[2] as Node3D).position.y = -depth


func _show_reel() -> void:
	if _left != null:
		_left.queue_free()
		_left = null
	if not reel.is_empty():
		_left = Office80Reel.make(reel)
		_left.position = LEFT
		add_child(_left)


# Using it

func _use_door() -> void:
	if not _is_open and state != State.STOPPED:
		_press_unload()
		return
	_set_door(not _is_open)


func _set_door(open: bool, slowly := true) -> void:
	_is_open = open
	_glass_handle.prompt = "Close the glass door" if open else "Open the glass door"
	_hub.enabled = open
	var angle := -1.95 if open else 0.0
	if slowly:
		sound("office80_cabinet_latch", Vector3(0.3, 1.15, 0.35), -10.0, 1.1 if open else 0.95)
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(_door, "rotation:y", angle, 0.55)
	else:
		_door.rotation.y = angle


func _use_hub(player: Player) -> void:
	var offered := Office80Reel.carried(self)
	if state != State.STOPPED:
		return
	if not offered.is_empty() and reel.is_empty():
		Hands.of(player).discard()
		reel = offered
		_show_reel()
		sound("office80_cabinet_latch", LEFT, -12.0, 1.3)
	elif not reel.is_empty():
		var taken := reel
		reel = ""
		_show_reel()
		sound("office80_cabinet_latch", LEFT, -14.0, 1.5)
		if not offered.is_empty(): # Swap them.
			Hands.of(player).discard()
			reel = offered
			_show_reel()
		Hands.of(player).take(Office80Reel.held(taken))
	fact("office80_tape_drive")


func _press_load() -> void:
	if state != State.STOPPED:
		return
	if reel.is_empty():
		sound("office80_term_beep", Vector3(0, 1.75, 0.35), -12.0, 0.7)
		Captions.say(self, "Nothing to load. A reel goes on the left hub, behind the glass.")
		return
	if _is_open:
		_set_door(false)
	state = State.LOADING
	_clock = 0.0
	_threaded.show()
	sound("office80_tape_load", Vector3(0, 1.0, 0.25), -7.0)
	_show_lamps()


func _press_rewind() -> void:
	if state == State.RUNNING:
		state = State.REWINDING
		_clock = 0.0
		_hum.stop()
		_music.stop()
		_winding.play()
		_show_lamps()


func _press_unload() -> void:
	if state == State.RUNNING or state == State.REWINDING:
		state = State.UNLOADING
		_clock = 0.0
		_hum.stop()
		_music.stop()
		_winding.stop()
		sound("office80_tape_load", Vector3(0, 1.0, 0.25), -8.0, 1.25)
		_show_lamps()


## Goes straight to standing still or running.
func _settle(new_state: State) -> void:
	state = new_state
	_clock = 0.0
	var running := state == State.RUNNING
	_threaded.visible = running
	_depths.fill(0.24 if running else 0.0)
	_spins = [0.0, 0.0]
	_wanted = [0.0, 0.0]
	_pull = 0.0
	_show_loops()
	_show_lamps()
	_winding.stop()
	_hum.stop()
	_music.stop()
	if running:
		if _is_open:
			_set_door(false, false)
		_hum.play(randf() * 6.0)
		var plays := String(Office80Tessera.reels()[reel].get("plays", ""))
		if not plays.is_empty():
			_music.stream = Sounds.stream(plays)
			_music.play()


func _show_lamps() -> void:
	var lit := {
		"SELECT": state != State.STOPPED, "READY": state == State.RUNNING,
		"BUSY": state in [State.LOADING, State.REWINDING, State.UNLOADING],
	}
	for id: String in _lamps:
		var tint: String = LAMPS[id]
		(_lamps[id].mesh as ArrayMesh).surface_set_material(0, Blocks.material("#%s g1.2" % tint if lit[id] else "#%s r0.4" % Color(tint).darkened(0.75).to_html(false)))


func _process(delta: float) -> void:
	if _is_open:
		var offered := Office80Reel.carried(self)
		if reel.is_empty():
			_hub.prompt = "The left hub is empty" if offered.is_empty() else "Mount the reel"
		else:
			_hub.prompt = ("Take the %s" if offered.is_empty() else "Swap for the %s") % Office80Reel.title(reel)
	if state == State.STOPPED:
		return
	_clock += delta
	if state != State.RUNNING:
		_run_motors(delta)
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(global_position) < AWAKE * AWAKE:
		_run_tape(delta)


## Reading: the capstans pull in bursts, and each reel only turns when its own
## loop is too long or too short.
func _run_tape(delta: float) -> void:
	_next_pull -= delta
	if _next_pull <= 0.0:
		if _pull != 0.0 and randf() < 0.75:
			_pull = 0.0
			_next_pull = [0.04, 0.07, 0.12, 0.5].pick_random()
		else:
			_pull = 1.9 if randf() < 0.86 else -1.9
			_next_pull = randf_range(0.06, 0.34) if _pull > 0.0 else 0.09
	# The left loop is drained by the pull and fed by its reel. The right is the reverse.
	for i: int in 2:
		var depth := _depths[i]
		var filling := (1.0 if i == 0 else -1.0)
		if depth < SHORT:
			_wanted[i] = 3.0 * filling
		elif depth > LONG:
			_wanted[i] = -3.0 * filling
		elif absf(depth - (SHORT + LONG) / 2.0) < 0.03:
			_wanted[i] = 0.0
		_spins[i] = lerpf(_spins[i], _wanted[i], 1.0 - exp(-16.0 * delta))
		var change := _spins[i] - _pull if i == 0 else _pull - _spins[i]
		_depths[i] = clampf(depth + change * delta / 2.0, 0.03, 0.455)
	_turn_reels(delta)
	_show_loops()


func _run_motors(delta: float) -> void:
	match state:
		State.LOADING:
			_wanted = [1.1, -0.5]
			var fall := smoothstep(0.6, 1.4, _clock)
			_depths = [0.24 * fall, 0.24 * smoothstep(0.9, 1.7, _clock)]
			if _clock > 1.4:
				_wanted = [0.0, 0.0]
			if _clock > 2.1:
				_settle(State.RUNNING)
				return
		State.REWINDING:
			_wanted = [-7.5, -7.5]
			_depths = [lerpf(_depths[0], 0.2 + 0.02 * sin(_clock * 31.0), 0.1), lerpf(_depths[1], 0.2 + 0.02 * cos(_clock * 27.0), 0.1)]
			if _clock > 4.5:
				_settle(State.RUNNING)
				sound("office80_cabinet_latch", LEFT, -12.0, 0.8)
				return
		State.UNLOADING:
			_wanted = [-2.0, -2.0]
			var left := 1.0 - smoothstep(0.0, 0.8, _clock)
			_depths = [minf(_depths[0], 0.36 * left), minf(_depths[1], 0.36 * left)]
			_threaded.visible = _clock < 1.0
			if _clock > 1.7:
				_settle(State.STOPPED)
				_set_door(true)
				return
	for i: int in 2:
		_spins[i] = lerpf(_spins[i], _wanted[i], 1.0 - exp(-5.0 * delta))
	_turn_reels(delta)
	_show_loops()


func _turn_reels(delta: float) -> void:
	if _left != null:
		_left.rotation.z += _spins[0] / 0.113 * delta
	_right.rotation.z += _spins[1] / 0.085 * delta
