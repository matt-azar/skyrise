class_name CathedralNaveVotives
extends Prop
## The candle stand opposite the elevator. Whoever lights a candle leaves it burning, and it still
## burns next time. When every glass is lit, Tolliver sets out fresh ones while nobody is looking.
##
## Its measures match VOTIVE in tools/floors/cathedral_nave.py.

const TIERS := 4
const COLUMNS := 11
const GAP := 0.148
const LOW := 0.80
const RISE := 0.105
const DEEP := 0.12
const BURNING: Array[int] = [1, 4, 5, 9, 12, 15, 16, 19, 23, 26, 28, 29, 32, 35, 37, 38, 42] ## Lit by others.
const BEFORE := 1304 ## What the count says before the player adds to it.
const WICK := 0.058
const FOR: Array[String] = ["Someone here", "Someone away", "The twelfth boat"]
const SAID: Array[String] = ["It leans toward the next one along.", "It burns just as bright from this far off.", "The one nobody ever lights the last lamp for. Thank you."]

var mine: Array[int] = [] ## Glasses the player lit since the stand was last cleared.
var total := 0 ## Candles the player ever lit.

var _flames: CathedralNaveFlames
var _cups: MultiMesh
var _handles: Array[Interactable] = []
var _taper: Node3D
var _taper_flame: CathedralNaveFlames
var _count: Label3D
var _busy := false
var _asking := false
var _light: OmniLight3D


func _ready() -> void:
	remember()
	var wicks := PackedVector3Array()
	for i: int in TIERS * COLUMNS:
		wicks.append(place_of(i) + Vector3(0, WICK, 0))
	_build_cups()
	_flames = CathedralNaveFlames.add_to(self, wicks, 0.050)
	for i: int in wicks.size():
		_handles.append(handle("Light a candle", Vector3(GAP * 0.94, 0.13, 0.11), place_of(i) + Vector3(0, 0.055, 0), light.bind(i)))
	_taper = pivot(Vector3(-0.5, 0.47, 0.02))
	var stick := tube([Vector3(0, 0, 0), Vector3(0.05, -0.04, 0.10), Vector3(0.10, -0.07, 0.24)], 0.0035, "#e8dcbd r0.55", _taper)
	stick.visibility_range_end = 6.0
	_taper_flame = CathedralNaveFlames.add_to(_taper, [Vector3.ZERO], 0.022)
	_taper.hide()
	_count = words("", 0.052, Vector3(0, 1.305, -0.250), Color("2a1f14"), "serif_bold")
	words("LIT SO FAR", 0.024, Vector3(0, 1.361, -0.250), Color("2a1f14"), "serif_bold")
	_light = lamp(Vector3(0, 1.45, 0.25), Color("ffb56b"), 0.9, 4.5)
	_show()


static func place_of(i: int) -> Vector3:
	var tier := i / COLUMNS
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * GAP, LOW + tier * RISE - 0.002, 0.18 - tier * DEEP)


func _build_cups() -> void:
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/props/cathedral/nave_cup.gdshader") as Shader
	var cup := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.031, 0.03), Vector2(0.033, 0.072), Vector2(0.030, 0.072), Vector2(0.028, 0.045), Vector2(0, 0.044)]), glass, 12)
	_cups = MultiMesh.new()
	_cups.transform_format = MultiMesh.TRANSFORM_3D
	_cups.use_colors = true
	_cups.use_custom_data = true
	_cups.mesh = cup
	_cups.instance_count = TIERS * COLUMNS
	for i: int in _cups.instance_count:
		_cups.set_instance_transform(i, Transform3D(Basis.IDENTITY, place_of(i)))
		_cups.set_instance_color(i, (Color("2c56d8") if (i * 7) % 5 == 0 else Color("c8541c") if i % 3 else Color("d9882c")).srgb_to_linear())
	var node := MultiMeshInstance3D.new()
	node.multimesh = _cups
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


func is_lit(i: int) -> bool:
	return i in BURNING or i in mine


## The nearest burning flame lights the taper, and the taper lights the candle.
func light(_player: Player, i: int) -> void:
	if _busy:
		return
	if is_lit(i):
		Captions.say(self, "You lit that one. It is doing well." if i in mine else "Somebody lit that one.", 2.5)
		return
	var from := BURNING[0]
	for other: int in _cups.instance_count:
		if is_lit(other) and place_of(other).distance_to(place_of(i)) < place_of(from).distance_to(place_of(i)):
			from = other
	_busy = true
	_taper.position = Vector3(-0.5, 0.47, 0.02)
	_taper_flame.burn(0.0, 0)
	_taper.show()
	sound("cathedral_nave_taper", _taper.position, -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	var lift := Vector3(0, WICK + 0.03, 0)
	tween.tween_property(_taper, ^"position", place_of(from) + lift, 0.5)
	tween.tween_callback(_taper_flame.light.bind(0, true))
	tween.tween_property(_taper, ^"position", place_of(from) + lift + Vector3(0, 0.05, 0.03), 0.25)
	tween.tween_property(_taper, ^"position", place_of(i) + lift, 0.5)
	tween.tween_callback(_lit.bind(i))
	tween.tween_property(_taper, ^"position", place_of(i) + lift + Vector3(0.05, 0.10, 0.12), 0.35).set_delay(0.25)
	tween.tween_callback(func() -> void:
		_taper.hide()
		_busy = false)


func _lit(i: int) -> void:
	mine.append(i)
	total += 1
	sound("cathedral_nave_wick", place_of(i), -6.0, randf_range(0.94, 1.08))
	_flames.light(i, true)
	_show(false)
	Cathedral.keep(self, "candle")
	_ask()
	if mine.size() + BURNING.size() >= _cups.instance_count:
		var here := Cathedral.of(self)
		if here != null:
			here.when_unseen(self, Vector3(0, 1.0, 0), _clear)


func _ask() -> void:
	Captions.offer(self, FOR)
	_asking = true
	await get_tree().create_timer(7.0, false).timeout
	if _asking:
		_asking = false
		Captions.offer(self, [])


func _unhandled_input(event: InputEvent) -> void:
	if not _asking:
		return
	var pick := Captions.picked(event)
	if pick >= 0 and pick < FOR.size():
		_asking = false
		Captions.offer(self, [])
		Captions.say(self, SAID[pick], 4.0)
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _asking:
		_asking = false
		Captions.offer(self, [])


## Fresh candles in every glass but those that others keep burning.
func _clear() -> void:
	mine.clear()
	_show()


func _show(instant := true) -> void:
	for i: int in _cups.instance_count:
		if instant:
			_flames.light(i, is_lit(i), true)
		_cups.set_instance_custom_data(i, Color(1.0 if is_lit(i) else 0.0, 0, 0))
		_handles[i].prompt = "Look at the candle" if is_lit(i) else "Light a candle"
	_light.light_energy = 0.55 + 0.02 * (BURNING.size() + mine.size())
	var sum := str(BEFORE + total)
	_count.text = sum.left(-3) + "," + sum.right(3)


func capture() -> Variant:
	return {"mine": mine, "total": total}


func restore(state: Variant) -> void:
	mine.clear()
	for i: Variant in (state as Dictionary).get("mine", []):
		if int(i) >= 0 and int(i) < _cups.instance_count and int(i) not in mine:
			mine.append(int(i))
	total = int((state as Dictionary).get("total", mine.size()))
	if mine.size() + BURNING.size() >= _cups.instance_count: # Tolliver has been by since.
		mine.clear()
	_show()
