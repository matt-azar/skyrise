class_name CathedralPipesVoicing
extends Prop
## The voicing jack: a small chest where a new pipe is given its voice. Its mouth can only be cut higher, never
## lower, so a pipe can be spoiled. Those worth keeping go in the rack beside it and can be blown again.

const WINDS := Vector2(40, 115) # Millimeters of water
const KEEPS := 6
const PIPE_AT := Vector3(0, 0.94, 0.02)
const MOUTH := 0.054 # Half its width, of the model in parts.glb
const MOUTH_Y := 0.3
const MOUTH_Z := 0.0533
const OPEN := 0.064 # How high the hole in the model is, for the highest mouth

## Where the pipes that were kept stand.
@export var rack_at := Vector3(1.0, 0.98, -0.02)

var cut := CathedralPipesTone.LOWEST_CUT
var nicks := 0
var wind := 75.0
var is_sounding := false
var kept: Array = [] # [cut, nicks, wind, tin]
var tin := 0.5

var _station: PropStation
var _pipe: MeshInstance3D
var _plain: Mesh
var _spotted: Mesh
var _lip: MeshInstance3D # The sheet of the upper lip, which hides as much of the hole as is not cut
var _sheet: Mesh
var _marks: Array[MeshInstance3D] = []
var _needle: Node3D
var _voice: AudioStreamPlayer3D
var _rack: Node3D
var _said := ""


func _ready() -> void:
	remember()
	var parts := CathedralPipesKit.meshes()
	_plain = parts["pipe"]
	_spotted = parts["pipe_spotted"]
	_pipe = part(_spotted, PIPE_AT)
	_sheet = CathedralPipesKit.tool("lip")
	_lip = part(_sheet, Vector3.ZERO, _pipe)
	for i: int in CathedralPipesTone.MOST_NICKS:
		var x := (i - (CathedralPipesTone.MOST_NICKS - 1) / 2.0) * MOUTH * 1.85 / CathedralPipesTone.MOST_NICKS
		var mark := box(Vector3(0.0016, 0.014, 0.003), Vector3(x, MOUTH_Y - 0.007, MOUTH_Z), "#080706 r1", _pipe)
		mark.visibility_range_end = 5.0
		_marks.append(mark)
	_needle = pivot(Vector3(0.32, 1.13, 0.143))
	box(Vector3(0.003, 0.078, 0.0015), Vector3(0, 0.026, 0), "#7d1d2a r0.5", _needle)
	_rack = pivot(rack_at)
	_voice = loop("loop_cathedral_pipes_principal", PIPE_AT + Vector3(0, 0.4, 0.1), -10.0, 10.0)
	_station = station("Voice a pipe", "", Vector3(0.6, 1.1, 0.4), PIPE_AT + Vector3(0, 0.5, 0), PIPE_AT + Vector3(0.16, 0.5, 0.72), PIPE_AT + Vector3(0.05, 0.34, 0))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void:
		var sheet := _blank()
		if sheet >= 0.0:
			tin = sheet
		_show()
		_tell())
	_station.finished.connect(_hush)
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return {"cut": cut, "nicks": nicks, "wind": wind, "tin": tin, "kept": kept}


func restore(state: Variant) -> void:
	cut = float(state.get("cut", cut))
	nicks = int(state.get("nicks", nicks))
	wind = float(state.get("wind", wind))
	tin = float(state.get("tin", tin))
	kept = (state.get("kept", []) as Array).duplicate(true)
	_show()
	_fill_rack()


## The tin in the last sheet the player planed, or -1. It makes the next pipe.
func _blank() -> float:
	var here := Cathedral.of(self)
	return float(here.memory.get("pipes_blank", -1.0)) if here != null else -1.0


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		speak(not is_sounding)
	elif event.is_action_pressed(&"left"):
		raise_mouth()
	elif event.is_action_pressed(&"right"):
		add_nick()
	elif event.is_action_pressed(&"forward"):
		set_wind(wind + 5.0)
	elif event.is_action_pressed(&"back"):
		set_wind(wind - 5.0)
	elif event.is_action_pressed(&"extra"):
		finish()


func speak(on: bool) -> void:
	is_sounding = on
	if on:
		_voice.stream = CathedralPipesTone.steady(cut, nicks, wind)
		_voice.play()
		_said = CathedralPipesTone.character(cut, nicks, wind)
		Captions.say(self, CathedralPipesTone.SAYS[_said], 4.0)
	else:
		_voice.stop()


func raise_mouth() -> void:
	if cut >= CathedralPipesTone.HIGHEST_CUT:
		Captions.say(self, "The mouth can't be cut any higher.", 3.0)
		return
	cut = minf(cut + 0.02, CathedralPipesTone.HIGHEST_CUT)
	sound("cathedral_pipes_cut", PIPE_AT + Vector3(0, 0.3, 0), -8.0, randf_range(0.95, 1.05))
	_changed()


func add_nick() -> void:
	if nicks >= CathedralPipesTone.MOST_NICKS:
		return
	nicks += 1
	sound("cathedral_pipes_nick", PIPE_AT + Vector3(0, 0.3, 0), -8.0, randf_range(0.93, 1.07))
	_changed()


func set_wind(now: float) -> void:
	wind = clampf(now, WINDS.x, WINDS.y)
	_changed()


## Puts the pipe in the rack if it speaks, or back in the pot, and takes a new one.
func finish() -> void:
	speak(false)
	var what := CathedralPipesTone.character(cut, nicks, wind)
	if what in ["screamer", "sigh"]:
		Captions.say(self, "The pipe was melted down. A new one is on the jack.", 3.0)
		sound("cathedral_pipes_slab", PIPE_AT, -10.0, 1.4)
	else:
		kept.append([cut, nicks, wind, tin])
		if kept.size() > KEEPS:
			kept.pop_front()
		_fill_rack()
		sound("cathedral_pipes_tap", rack_at, -8.0)
		Captions.say(self, "The pipe is in the rack. A new one is on the jack.", 3.0)
	cut = CathedralPipesTone.LOWEST_CUT
	nicks = 0
	_show()
	_tell()


func _changed() -> void:
	_show()
	_tell()
	if is_sounding:
		var before := _said
		_voice.stream = CathedralPipesTone.steady(cut, nicks, wind)
		_voice.play()
		_said = CathedralPipesTone.character(cut, nicks, wind)
		if _said != before:
			Captions.say(self, CathedralPipesTone.SAYS[_said], 4.0)


func _hush() -> void:
	speak(false)


func _tell() -> void:
	_station.say_hint("[Space]  Sound     [A]  Cut the mouth higher     [D]  Nick     [W] [S]  Wind: %d mm     [Q]  Finish the pipe" % int(wind))


func _show() -> void:
	_pipe.mesh = _spotted if tin > 0.33 and tin < 0.68 else _plain
	var high := cut * MOUTH * 2.0
	_set_lip(_lip, _pipe.mesh, high)
	for i: int in _marks.size(): # Spread along the edge as they are added
		_marks[i].visible = (i * 5) % _marks.size() < nicks
	_needle.rotation.z = lerpf(0.9, -0.9, (wind - WINDS.x) / (WINDS.y - WINDS.x))


func _set_lip(lip: MeshInstance3D, pipe: Mesh, high: float) -> void:
	lip.position = Vector3(0, MOUTH_Y + high, MOUTH_Z - 0.0026)
	lip.scale.y = OPEN + 0.004 - high
	lip.material_override = pipe.surface_get_material(0)


func _fill_rack() -> void:
	for old: Node in _rack.get_children():
		_rack.remove_child(old)
		old.queue_free()
	for i: int in kept.size():
		var one: Array = kept[i]
		var at := Vector3(i * 0.1, 0, 0)
		var pipe := part(_spotted if float(one[3]) > 0.33 and float(one[3]) < 0.68 else _plain, at, _rack)
		pipe.scale = Vector3(0.5, 0.5 - 0.02 * i, 0.5)
		_set_lip(part(_sheet, Vector3.ZERO, pipe), pipe.mesh, float(one[0]) * MOUTH * 2.0)
		var use := handle("Blow your pipe", Vector3(0.09, 0.6, 0.12), at + Vector3(0, 0.3, 0), func(_player: Player) -> void: _blow(one, at), _rack)
		use.name = "Kept%d" % i


func _blow(one: Array, at: Vector3) -> void:
	var puff := loop("loop_cathedral_pipes_principal", at + Vector3(0, 0.3, 0.05), -40.0, 10.0, _rack)
	puff.stream = CathedralPipesTone.steady(float(one[0]), int(one[1]), float(one[2]))
	puff.play()
	var move := puff.create_tween()
	move.tween_property(puff, "volume_db", -9.0, 0.06)
	move.tween_interval(1.0)
	move.tween_property(puff, "volume_db", -50.0, 0.18)
	move.tween_callback(puff.queue_free)
	Captions.say(self, CathedralPipesTone.SAYS[CathedralPipesTone.character(float(one[0]), int(one[1]), float(one[2]))], 3.5)
