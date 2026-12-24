class_name LullBackIron
extends LullBackProp
## The ironing board. A band jacket lies on it, creased. Move the iron over a crease, press,
## and it goes. Pressed, it can be taken back to the rail, and there's always another.

const TOP := 0.875
const HALF := Vector2(0.3, 0.13)
const CREASES := 8
const SAID: Array[String] = ["Flat as a held note. It’s on the rail with the others.", "Another one done. Whoever wore this one plays sitting down.", "Pressed. You could cut a cake with that sleeve."]

var creases: Array[float] = []
var pressed_ := 0

var _station: PropStation
var _iron: Node3D
var _jacket: Node3D
var _marks: Array[MeshInstance3D] = []
var _at := Vector2(0.36, 0.0)
var _steam := 0.0
var _down := 0.0
var _changing := false


func _ready() -> void:
	remember()
	_jacket = pivot(Vector3(0, TOP, 0))
	var cloth := BowlingAssembly.new() # Laid flat, collar to the left.
	var navy := "#18203f r0.8"
	cloth.prism(PackedVector2Array([Vector2(-0.3, -0.07), Vector2(-0.26, -0.15), Vector2(0.3, -0.16), Vector2(0.31, 0.0), Vector2(0.3, 0.16), Vector2(-0.26, 0.15), Vector2(-0.3, 0.07)]), 0.012, Vector3(0, 0.006, 0), navy, Vector3(-90, 0, 0))
	for side: float in [-1.0, 1.0]:
		cloth.rounded(Vector3(0.42, 0.014, 0.085), 0.006, Vector3(-0.02, 0.016, side * 0.112), navy, Vector3(0, side * 5, 0))
		cloth.prism(PackedVector2Array([Vector2(-0.31, side * 0.012), Vector2(-0.3, side * 0.07), Vector2(-0.1, side * 0.055), Vector2(0.08, side * 0.004)]), 0.004, Vector3(0, 0.0145, 0), "#d9694f r0.5", Vector3(-90, 0, 0))
	cloth.ball(Vector3(0.016, 0.008, 0.016), Vector3(0.09, 0.015, 0), "#b8924e r0.32 m0.9", Vector3.ZERO, 10)
	put(cloth, _jacket)
	for i: int in CREASES:
		creases.append(1.0)
		var at := _crease(i)
		var mark := pivot(Vector3(at.x, 0.021, at.y), _jacket)
		mark.rotation.y = i * 1.3
		var fold := BowlingAssembly.new() # A ridge and its shadow.
		var way := 0.05 + 0.012 * (i % 3)
		fold.tube([Vector3(-way, -0.002, 0), Vector3(-way * 0.3, 0.004, 0.008), Vector3(way * 0.4, 0.004, -0.005), Vector3(way, -0.002, 0.004)], 0.0042, "#2c3763 r0.8", 5)
		fold.tube([Vector3(-way, -0.002, 0.008), Vector3(way * 0.4, 0.0, 0.004), Vector3(way, -0.002, 0.012)], 0.004, "#0c1126 r0.9", 5)
		_marks.append(put(fold, mark))
	_iron = pivot(Vector3(0.43, TOP, 0))
	var iron := BowlingAssembly.new()
	iron.prism(PackedVector2Array([Vector2(-0.1, -0.05), Vector2(0.03, -0.05), Vector2(0.08, -0.028), Vector2(0.11, 0), Vector2(0.08, 0.028), Vector2(0.03, 0.05), Vector2(-0.1, 0.05)]), 0.03, Vector3(0, 0.017, 0), "#c9c8c4 r0.2 m1", Vector3(-90, 0, 0))
	iron.ball(Vector3(0.18, 0.055, 0.085), Vector3(-0.01, 0.034, 0), "#c9c8c4 r0.2 m1", Vector3.ZERO, 18)
	iron.tube([Vector3(-0.075, 0.05, 0), Vector3(-0.07, 0.1, 0), Vector3(-0.03, 0.115, 0), Vector3(0.04, 0.11, 0), Vector3(0.055, 0.055, 0)], 0.012, "#131114 r0.35", 8)
	put(iron, _iron)
	_station = station("Iron the jacket", "[W] [A] [S] [D]  Move the iron      Hold [Space]  Press      [Esc]  Set it down", Vector3(0.7, 0.16, 0.36), Vector3(-0.04, TOP + 0.04, 0), Vector3(0, 1.55, 0.44), Vector3(0, TOP, -0.03))
	_station.field_of_view = 52.0
	_station.finished.connect(func() -> void:
		set_process(false)
		_rest())
	_station.began.connect(func() -> void:
		_at = Vector2(0.24, 0.1)
		set_process(true))
	set_process(false)
	_show()


func _crease(i: int) -> Vector2:
	return Vector2(-0.23 + 0.155 * (i % 4), (-0.065 if i < 4 else 0.07) + 0.02 * sin(i * 2.2))


func _rest() -> void:
	if is_inside_tree():
		create_tween().tween_property(_iron, "transform", Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.44, TOP + 0.105, 0)), 0.3)


func _process(delta: float) -> void:
	if _changing:
		return
	var stick := _station.stick()
	_at = (_at + stick * delta * 0.34).clamp(-HALF, HALF)
	var held := _station.is_held()
	if held and _down <= 0.0:
		sound("jazz_back_press", _iron.position, -8.0, randf_range(0.92, 1.08))
	_down = move_toward(_down, 1.0 if held else 0.0, delta * 7.0)
	_iron.transform = Transform3D(Basis(Vector3.UP, 0.35 + stick.x * 0.08), Vector3(_at.x, TOP + 0.024 + (1.0 - _down) * 0.05, _at.y))
	if _down < 0.9:
		return
	for i: int in CREASES:
		if creases[i] > 0.0 and _at.distance_to(_crease(i)) < 0.085:
			creases[i] = maxf(creases[i] - delta * 2.0, 0.0)
			if creases[i] == 0.0:
				sound("jazz_back_press", _iron.position, -14.0, 1.25)
	_show()
	if creases.max() <= 0.0:
		_finish()


func _finish() -> void:
	_changing = true
	say(SAID[pressed_ % SAID.size()])
	pressed_ += 1
	await after(1.3)
	_station.leave()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_jacket, "position", Vector3(0, TOP + 0.5, -0.05), 0.5)
	tween.tween_callback(func() -> void:
		sound("mall_w15_hangers", Vector3(0, 1.4, 0), -12.0)
		_jacket.hide())
	await tween.finished
	var home := club()
	var next := func() -> void: # The next one is laid out when nobody is looking.
		creases.fill(1.0)
		_jacket.position = Vector3(0, TOP, 0)
		_jacket.show()
		_show()
		_changing = false
	if home != null:
		await after(2.0)
		home.when_unseen(self, Vector3(0, TOP, 0), next)
	else:
		next.call()


func _show() -> void:
	for i: int in _marks.size():
		_marks[i].visible = creases[i] > 0.02
		_marks[i].scale = Vector3(1, maxf(creases[i], 0.05), 1)


func capture() -> Dictionary:
	return {"creases": creases, "pressed": pressed_}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("creases", [])
	if saved.size() == CREASES and float(saved.max()) > 0.0:
		creases.assign(saved.map(func(one: Variant) -> float: return float(one)))
	pressed_ = int(state.get("pressed", 0))
	_show()
