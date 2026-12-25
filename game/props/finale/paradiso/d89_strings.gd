class_name D89Strings
extends FinaleAct
## The instrument of Venus. Whatever is played on it is right. Every note is a color, which runs
## up its string to the turning souls. The first twelve notes each call a ring of them into one
## great rose, in the order in which they were played. Then the rose sings them back, and opens.
##
## "Pluck" plays one string. Holding the key and looking along the strings plays them all.

const STRINGS := 13
const NOTES := D89Dance.PETALS
const HUES: Array[Color] = [Color("#ff3d6e"), Color("#ff5a5c"), Color("#ff7547"), Color("#ff9238"), Color("#ffb02e"), Color("#ffd04a"), Color("#ffe79a"), Color("#ffb3c8"), Color("#f07ae0"), Color("#b86bff"), Color("#7d6bff"), Color("#5c9cff"), Color("#9fe0ff")]
const GATE := 25.8 ## Meters from the middle to each gate.
const TOP := 0.32 ## The height of the dais.
const RADIUS := 1.95
const FOUND := "d89:notes" ## What was played, kept for good.
const TUNE: Array[int] = [2, 4, 5, 7, 9, 7, 5, 10, 12, 9, 7, 5] ## For somebody who comes when it is done and never played.
const RUN := 0.11 ## Seconds between two strings when the hand runs along them.
const RISES := 0.55 ## Seconds until a note reaches the souls.

var played: Array[int] = []

var _dance: D89Dance
var _hall: D89Hall
var _paint: ShaderMaterial
var _ages: Array[float] = []
var _handles: Array[Interactable] = []
var _held := -1
var _since := 0.0 # Seconds since a string was touched.
var _spheres: Array[Node3D] = []
var _quick := 0.0 # How fast the armillary rings turn beyond their own pace.
var _singing := false


## The height of the floor, by the distance from the middle. Also in tools/finale/land/d89.py.
static func bowl(far: float) -> float:
	return 0.0045 * pow(maxf(far - 3.0, 0.0), 2.0)


static func angle_of(string: int) -> float:
	return deg_to_rad(-105.0 + 17.5 * string)


static func foot_of(string: int) -> Vector3:
	var a := angle_of(string)
	return Vector3(sin(a) * RADIUS, TOP + 0.88, -cos(a) * RADIUS)


static func head_of(string: int) -> Vector3:
	var a := angle_of(string)
	return Vector3(sin(a) * 2.9, TOP + 5.6 + 0.9 * cos(a) - 0.09, -cos(a) * 2.9)


func focus() -> Vector3:
	if is_done():
		return to_global(Vector3(0, bowl(GATE) + 1.5, -GATE))
	return to_global(Vector3(0, 2.2, 0))


func _build() -> void:
	_hall = D89Hall.of(self)
	for i: int in STRINGS:
		_ages.append(-1.0)
	var metal := _hall.metal()
	var frame := part(D89Hall.mesh("d89_lyre", "lyre"), Vector3(0, TOP, 0))
	frame.material_override = metal
	for i: int in 3:
		var ring := part(D89Hall.mesh("d89_lyre", ["ring_a", "ring_b", "ring_c"][i]), Vector3(0, TOP + 8.1, 0))
		ring.material_override = metal
		ring.rotation = Vector3(0.4 + i * 0.7, i * 1.1, 0.3)
		_spheres.append(ring)
	add_child(FinaleSouls.one(Vector3(0, TOP + 8.1, 0), Color("#ffd9a0"), 1.1))
	_add_strings()
	for i: int in 11: # The sounding ring, and its two pillars.
		var a := deg_to_rad(-114.0 + 22.8 * i)
		_solid(Vector3(0.86, 0.9, 0.56), Vector3(sin(a) * RADIUS, TOP + 0.45, -cos(a) * RADIUS), -a)
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(0.6, 2.4, 0.6), Vector3(side * 1.68, TOP + 1.2, 1.14), 0.0)
	_dance = D89Dance.new()
	add_child(_dance)
	_dance.hear(FinaleGround.of(self).material_of("d89_floor"))
	add_child(FinaleMotes.new())
	loop("loop_finale_paradiso", Vector3(0, 6, 0), -16.0, 90.0).play()
	loop("loop_d89_wheels", Vector3(0, 12, 0), -15.0, 70.0).play()
	if not is_done():
		var before: Array = Facts.value(FOUND, [])
		for note: int in before:
			_put(note)
		_hall.open(0.0)
		if played.size() == NOTES: # Whoever left while the rose sang hears it now.
			_complete()


func _show_done() -> void:
	var notes: Array = Facts.value(FOUND, [])
	for i: int in range(played.size(), NOTES):
		_put(notes[i] if i < notes.size() else TUNE[i])
	Facts.put(FOUND, played.duplicate(), ["finale"])
	_dance.gather(NOTES, 0.0, 0, true)
	_dance.gather(NOTES + 1, 0.0, 0, true)
	_dance.make_whole(true)
	_hall.open(1.0)
	_paint.set_shader_parameter(&"call_", 0.0)


## Plays one string.
func pluck(string: int) -> void:
	_held = string
	_since = 0.0
	_ages[string] = 0.0
	_quick = minf(_quick + 0.9, 3.0)
	sound("d89_note_%02d" % string, foot_of(string) + Vector3.UP, 0.0)
	_hall.sing(HUES[string])
	_dance.draw_circles()
	_paint.set_shader_parameter(&"call_", 0.0)
	get_tree().call_group(&"d89_listeners", &"heard", string)
	if played.size() >= NOTES or is_done():
		_answer(string)
		return
	var ring := played.size()
	played.append(string)
	Facts.put(FOUND, played.duplicate(), ["finale"])
	var tween := create_tween()
	tween.tween_interval(RISES)
	tween.tween_callback(func() -> void:
		_dance.stir(ring, HUES[string], ring % 4)
		_dance.stir(NOTES + 2 + ring % 4, HUES[string], (ring + 1) % 4, 0.6)
		_dance.calm(NOTES + 2 + ring % 4, 1.6))
	tween.tween_interval(0.75)
	tween.tween_callback(_dance.gather.bind(ring, pitch_of(string), 1 + string % 4))
	tween.tween_interval(D89Dance.COMING * 0.8)
	tween.tween_callback(_hall.dye.bind(ring, HUES[string]))
	if played.size() == NOTES:
		_complete()


static func pitch_of(string: int) -> float:
	return string / float(STRINGS - 1)


## Puts a note into the rose without playing it.
func _put(string: int) -> void:
	var ring := played.size()
	played.append(string)
	_dance.color[ring] = D89Dance.linear(HUES[string], 1.0)
	_dance.gather(ring, pitch_of(string), 1 + string % 4, true)
	_dance.draw_circles(true)
	_hall.dye(ring, HUES[string], true)


## When the rose is whole, a note stirs every petal of its color, and the rings that still turn.
func _answer(string: int) -> void:
	var tween := create_tween()
	tween.tween_interval(RISES)
	tween.tween_callback(func() -> void:
		var wheel := NOTES + 2 + string % 4
		_dance.stir(wheel, HUES[string], string % 4)
		_dance.calm(wheel, 1.6)
		var any := false
		for i: int in played.size():
			if played[i] == string and _dance.is_in_place(i):
				_dance.stir(i, HUES[string], 0)
				any = true
		if not any:
			_dance.beat())


## The last ring comes in, the frame closes, the rose sings, and the petals open.
func _complete() -> void:
	_singing = true
	var tween := create_tween()
	tween.tween_interval(RISES + 0.75 + D89Dance.COMING - 0.6)
	tween.tween_callback(func() -> void:
		_dance.gather(NOTES, 0.0, 0)
		_dance.gather(NOTES + 1, 0.0, 0))
	tween.tween_interval(1.5)
	tween.tween_callback(_dance.make_whole)
	tween.tween_interval(1.7)
	for i: int in NOTES:
		tween.tween_callback(_sing_back.bind(i))
		tween.tween_interval(0.34 if i % 4 != 3 else 0.5)
	tween.tween_interval(0.5)
	tween.tween_callback(func() -> void:
		_dance.beat()
		_hall.sing(Color("#ffd9a0"), 1.6)
		sound("d89_bloom", Vector3(0, 6, -14), 2.0)
		for i: int in NOTES:
			_dance.stir(i, HUES[played[i]], 0))
	tween.tween_interval(0.5)
	tween.tween_method(_hall.open, 0.0, 1.0, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_callback(finish).set_delay(2.0)
	tween.tween_callback(func() -> void: _singing = false)


func _sing_back(i: int) -> void:
	_dance.stir(i, HUES[played[i]], 0)
	_hall.sing(HUES[played[i]], 0.6)
	_ages[played[i]] = 0.0
	sound("d89_note_%02d" % played[i], D89Dance.ROSE_AT, 5.0)


func _add_strings() -> void:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var uvs := PackedVector2Array()
	var which := PackedVector2Array()
	var order := PackedInt32Array()
	for i: int in STRINGS:
		var foot := foot_of(i)
		var head := head_of(i)
		var a := angle_of(i)
		var above := D89Dance.HEART + Vector3(sin(a) * 4.5, -1.0 + 1.2 * cos(a), -cos(a) * 4.5)
		for k: int in 41:
			var t := k / 20.0
			var at := foot.lerp(head, t) if t <= 1.0 else head.lerp(above, t - 1.0)
			for side: int in 2:
				points.append(at)
				ways.append((head - foot if t <= 1.0 else above - head).normalized())
				uvs.append(Vector2(side, t))
				which.append(Vector2(i, 0))
			if k < 40:
				var n := points.size() - 2
				order.append_array(PackedInt32Array([n, n + 1, n + 3, n, n + 3, n + 2]))
		var touch := handle("Pluck", Vector3(0.6, 3.0, 0.7), (foot + head) / 2.0 * Vector3(0.86, 0, 0.86) + Vector3.UP * (TOP + 1.55), func(_player: Player) -> void: pluck(i))
		touch.rotation.y = -a
		_handles.append(touch)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = which
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/finale/paradiso/d89_string.gdshader")
	_paint.set_shader_parameter(&"hues", _hues())
	var node := part(made, Vector3.ZERO)
	node.material_override = _paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0


func _hues() -> Array[Vector4]:
	var made: Array[Vector4] = []
	for i: int in STRINGS:
		made.append(D89Dance.linear(HUES[i], _ages[i]))
	return made


func _process(delta: float) -> void:
	_quick = move_toward(_quick, 0.0, delta * 0.5)
	for i: int in _spheres.size():
		_spheres[i].rotate_object_local(Vector3(1, 0, 0) if i % 2 == 0 else Vector3(0, 1, 0), delta * (0.22 + _quick * 0.5) * (1.0 - i * 0.18))
		_spheres[i].rotate_y(delta * 0.1 * (1.0 if i % 2 == 0 else -1.0))
	var rung := false
	for i: int in STRINGS:
		if _ages[i] >= 0.0:
			_ages[i] = _ages[i] + delta if _ages[i] < 8.0 else -1.0
			rung = true
	if rung:
		_paint.set_shader_parameter(&"hues", _hues())
	_since += delta
	var aimed := _handles.find(player().target)
	_paint.set_shader_parameter(&"aimed", float(aimed))
	if not Input.is_action_pressed(&"interact"):
		_held = -1
	elif aimed >= 0 and _held >= 0 and aimed != _held and _since > RUN:
		pluck(_held + signi(aimed - _held)) # The hand misses none that the eye passed too quickly.


func _physics_process(_delta: float) -> void:
	if player_at().y < -6.0:
		player().place(to_global(Vector3(0, bowl(20.0) + 0.3, 20.0)))


func _solid(size: Vector3, at: Vector3, turn: float) -> void:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	solid.rotation.y = turn
	add_child(solid)
