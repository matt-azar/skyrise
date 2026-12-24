class_name MoonSuitsDust
extends MoonSuitsProp
## Brushes over a grate. Whoever comes in from outside is dusty, leaves footprints,
## and can brush it off. The dust falls slowly and in straight lines.

const PRINTS := 40
const GRAINS := 70
const FALL := 1.6 # Seconds the dust takes to come down.

## 1 is straight off the hill.
var dust := 0.0
## How often anybody has brushed, for the tray.
var brushed := 0
## Whoever scrapes their boots on the porch brings half as much in.
var scraped := false

var _needle: Node3D
var _brush: Node3D
var _was_out := false
var _prints: MultiMeshInstance3D
var _count := 0
var _left := false
var _grains: MultiMeshInstance3D
var _starts: Array[Vector3] = []
var _speeds: Array[Vector3] = []
var _fall := -1.0
var _player: Player


func _ready() -> void:
	_needle = needle(Vector3(0.46, 1.0, 0.074), 0.085, "DUST")
	tape("KNOCK THREE TIMES", 0.02, Vector3(0.0, 1.045, 0.02))
	_brush = pivot(Vector3(-0.36, 0.80, 0.045))
	rounded(Vector3(0.026, 0.28, 0.018), 0.008, Vector3(0, 0.10, 0), "#b08a5c r0.6", _brush)
	rounded(Vector3(0.055, 0.15, 0.02), 0.008, Vector3(0, -0.02, 0), "#b08a5c r0.6", _brush)
	box(Vector3(0.047, 0.14, 0.035), Vector3(0, -0.02, 0.027), "#cfc7b0 r1", _brush)
	handle("Brush off the dust", Vector3(0.75, 0.42, 0.16), Vector3(-0.12, 0.86, 0.06), func(player: Player) -> void: _use(player))
	_prints = _many(PRINTS, Vector3(0.11, 0.004, 0.27), "#8d8a84 r1 a0.42")
	_grains = _many(GRAINS, Vector3(0.007, 0.007, 0.007), "#a5a29b r1")
	remember()
	_show()
	set_process(false)
	FloorManager.when_complete(_listen)


func _many(count: int, size: Vector3, material: String) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.box_mesh(size, material)
	many.instance_count = count
	many.visible_instance_count = 0
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 4, 20))
	add_child(shown)
	return shown


func _listen() -> void:
	var base := MoonBase.of(self) if is_inside_tree() else null
	if base == null:
		return
	_player = base.player()
	base.suited_changed.connect(_on_suited)
	if _player != null:
		_player.stepped.connect(_on_step)


func _on_suited(on: bool) -> void:
	if on:
		_was_out = false
	elif _was_out:
		dust = 0.5 if scraped else 1.0
		scraped = false
		_show()


func _on_step(_speed: float) -> void:
	var base := MoonBase.of(self)
	if base == null:
		return
	var place := base.player_place()
	if place == "outside":
		_was_out = true
		return
	if dust <= 0.05 or place.is_empty():
		return
	_left = not _left
	var way := Basis(Vector3.UP, _player.yaw)
	var at := _player.global_position + way * Vector3(-0.09 if _left else 0.09, 0, 0)
	at.y = base.middle.y + 0.004 + 0.0002 * (_count % 7)
	_prints.multimesh.set_instance_transform(_count % PRINTS, _prints.global_transform.affine_inverse() * Transform3D(way * Basis.from_scale(Vector3.ONE * (0.75 + 0.25 * dust)), at))
	_count += 1
	_prints.multimesh.visible_instance_count = mini(_count, PRINTS)
	dust = maxf(dust - 0.006, 0.0) # It wears off along the way.
	_show()


func _use(player: Player) -> void:
	if _fall >= 0.0 and _fall < 0.5:
		return
	sound("moon_suits_brush", Vector3(0, 0.9, 0.2), -8.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	for i: int in 3:
		tween.tween_property(_brush, "rotation:z", 0.5, 0.13)
		tween.tween_property(_brush, "rotation:z", -0.3, 0.13)
	tween.tween_property(_brush, "rotation:z", 0.0, 0.15)
	if dust <= 0.05:
		Captions.say(self, "Clean already. The brush disagrees.")
		_shed(player, 8)
		return
	_shed(player, GRAINS)
	dust = maxf(dust - 0.34, 0.0)
	if dust <= 0.05:
		dust = 0.0
		brushed += 1
		_count = 0
		_prints.multimesh.visible_instance_count = 0
		Captions.say(self, "Clean. It smells of spent matches.")
		MoonBase.enter(self, "suits_brushed")
	_show()


## Dust comes off all round the player's knees.
func _shed(player: Player, count: int) -> void:
	var foot := to_local(player.global_position)
	_starts.clear()
	_speeds.clear()
	for i: int in count:
		var angle := randf() * TAU
		_starts.append(foot + Vector3(sin(angle) * 0.24, randf_range(0.3, 1.25), cos(angle) * 0.24))
		_speeds.append(Vector3(sin(angle) * randf_range(0.02, 0.3), randf_range(0.0, 0.35), cos(angle) * randf_range(0.02, 0.3)))
	_fall = 0.0
	_grains.multimesh.visible_instance_count = count
	set_process(true)


func _process(delta: float) -> void:
	_fall += delta
	for i: int in _starts.size():
		var at := _starts[i] + _speeds[i] * _fall + Vector3.DOWN * 0.5 * MoonBase.GRAVITY * _fall * _fall
		at.y = maxf(at.y, 0.03)
		_grains.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	if _fall > FALL + 0.9:
		_fall = -1.0
		_grains.multimesh.visible_instance_count = 0
		set_process(false)


func _show() -> void:
	point(_needle, dust * 0.95)


func capture() -> Dictionary:
	return {"dust": dust, "brushed": brushed}


func restore(state: Dictionary) -> void:
	dust = clampf(float(state.get("dust", 0.0)), 0.0, 1.0)
	brushed = int(state.get("brushed", 0))
	_show()
