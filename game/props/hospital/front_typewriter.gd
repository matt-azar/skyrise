class_name HospitalFrontTypewriter
extends Prop
## The machine that writes discharge letters by itself, from a punched tape, out of
## what is really on the visitor's chart. The carbon copy stays in its tray.

signal typed

const PACE := 46.0 ## Letters in a second.
const HURRY := 5.0
const REST := "Nothing to discharge you from yet. One test will do, and they are all through those doors."
const PLATEN := Vector3(0, 0.2, -0.07)
const LEAN := -0.2
const PER_LINE := 46.0

var is_typing := false

var _station: PropStation
var _carriage: Node3D
var _paper: MeshInstance3D
var _page: DocumentPage
var _drawing: SubViewport
var _material: StandardMaterial3D
var _keys: Array[Node3D] = []
var _bar: Node3D
var _reels: Array[Node3D] = []
var _letter: Dictionary = {}
var _tall := 0.33
var _labels: Array[Label] = []
var _lengths := PackedInt32Array()
var _total := 0
var _at := 0.0
var _tick := 0.0
var _redraw := 0.0
var _done := 0
var _copy: HospitalFrontSheet
var _finished := false


func _ready() -> void:
	_carriage = pivot(PLATEN)
	var made := BowlingAssembly.new()
	made.cylinder(0.022, 0.38, Vector3.ZERO, HospitalFront.BLACK, Vector3(0, 0, 90))
	made.cylinder(0.024, 0.02, Vector3(-0.2, 0, 0), HospitalFront.STEEL, Vector3(0, 0, 90))
	made.cylinder(0.024, 0.02, Vector3(0.2, 0, 0), HospitalFront.STEEL, Vector3(0, 0, 90))
	made.rounded(Vector3(0.36, 0.02, 0.03), 0.006, Vector3(0, -0.02, -0.03), HospitalFront.STEEL)
	made.tube([Vector3(-0.2, 0, 0), Vector3(-0.23, 0.01, 0.02), Vector3(-0.25, 0.035, 0.05)], 0.005, HospitalFront.STEEL)
	HospitalFront.still(_carriage, made)
	for group: int in 6:
		_keys.append(pivot(Vector3.ZERO))
		made = BowlingAssembly.new()
		for key: int in 44:
			if (key * 7 + key / 11) % 6 != group:
				continue
			var row := key / 11
			made.cylinder(0.0145, 0.007, Vector3(-0.19 + (key % 11) * 0.036 + row * 0.006, 0.094 + (3 - row) * 0.011, 0.068 + row * 0.037), "#ece9de r0.35", Vector3(8, 0, 0), 14)
		HospitalFront.still(_keys[group], made)
	made = BowlingAssembly.new()
	made.rounded(Vector3(0.2, 0.012, 0.022), 0.005, Vector3(0, 0.082, 0.205), "#ece9de r0.35")
	made.text("Autograph", 0.03, Vector3(0, 0.143, 0.0545), HospitalFront.ENAMEL, "script")
	made.text("DISCHARGE", 0.02, Vector3(0.325, 0.095, 0.0815), HospitalFront.ENAMEL, "sign")
	for i: int in 9:
		made.tube([Vector3((i - 4) * 0.012, 0.125, 0.045), Vector3((i - 4) * 0.004, 0.16, -0.03)], 0.0012, HospitalFront.STEEL, 5)
	HospitalFront.still(self, made)
	_bar = pivot(Vector3(0, 0.13, 0.04))
	box(Vector3(0.004, 0.075, 0.003), Vector3(0, 0.037, 0), HospitalFront.STEEL, _bar)
	_bar.rotation.x = 0.9
	for side: float in [-1.0, 1.0]: # The punched tape
		var reel := pivot(Vector3(0.325 + side * 0.0, 0.23 if side < 0.0 else 0.17, -0.1 if side < 0.0 else 0.0))
		made = BowlingAssembly.new()
		made.cylinder(0.04 if side < 0.0 else 0.03, 0.028, Vector3.ZERO, "#d9c891 r0.9", Vector3(90, 0, 0), 24)
		for i: int in 3:
			made.box(Vector3(0.006, 0.05, 0.03), Vector3.ZERO, HospitalFront.STEEL, Vector3(0, 0, i * 60.0))
		HospitalFront.still(reel, made)
		_reels.append(reel)
	_station = station("Ask to be discharged", "[Space]  Hurry it along      [Esc]  Step back", Vector3(0.52, 0.26, 0.36), Vector3(0, 0.15, 0.03), Vector3(0.02, 0.53, 0.5), Vector3(0.02, 0.3, -0.08))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital == null:
			return
		hospital.restored.connect(_show_copy)
		if hospital.is_restored:
			_show_copy())


func _begin() -> void:
	if is_typing:
		return
	var hospital := Hospital.of(self)
	if hospital == null or hospital.tests_done() == 0:
		sound("hotel_locked", Vector3(0, 0.15, 0), -14.0, 1.6)
		Captions.say(self, REST)
		return
	start()


func start() -> void:
	var kept := HospitalFront.memory(self)
	var turn := int(kept.get("front_discharges", 0))
	_letter = HospitalFront.letter_doc(self, turn)
	_done = Hospital.of(self).tests_done()
	_finished = false
	_load_paper()
	is_typing = true
	_at = 0.0
	sound("hotel_relay", Vector3(0.3, 0.15, 0), -10.0)
	set_process(true)


## The whole letter at once, for a picture of the station.
func show_letter() -> void:
	if not is_typing:
		if Hospital.of(self).tests_done() == 0:
			Hospital.of(self).record("eyes", "20/20, and one letter nobody else can see")
		start()
	_at = _total * 0.8
	_show_typed()
	set_process(false)


func _end() -> void:
	Captions.hush(self)
	if is_typing: # It finishes by itself, quickly.
		_at = _total
		_show_typed()
		_finish()
	if _finished and is_inside_tree():
		_finished = false
		_clear_paper()
		var player := HospitalFront.player_of(self)
		if player != null:
			var letter := HospitalFront.paper("hospital_front_letter", _letter)
			if Hands.of(player).item != null and Hands.of(player).item.id == HospitalFrontChart.NAME:
				Hands.of(player).discard() # The chart stays at the desk.
			Hands.of(player).take(letter)


func _load_paper() -> void:
	_clear_paper()
	_tall = OfficePaper.size_of(_letter).y
	_paper = MeshInstance3D.new()
	_paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_paper.mesh = QuadMesh.new()
	_paper.rotation.x = LEAN
	_carriage.add_child(_paper)
	_drawing = SubViewport.new()
	_drawing.size = DocumentPage.pixels(_letter)
	_drawing.disable_3d = true
	_page = DocumentPage.new(_letter, 0)
	_drawing.add_child(_page)
	_paper.add_child(_drawing)
	_material = StandardMaterial3D.new()
	_material.roughness = 0.7
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.albedo_texture = _drawing.get_texture()
	_material.emission_enabled = true
	_material.emission_energy_multiplier = 0.14
	_material.emission_texture = _drawing.get_texture()
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	(_paper.mesh as QuadMesh).material = _material
	_labels.clear()
	_lengths.clear()
	_total = 0
	for child: Node in _page.column.get_children():
		if child is Label:
			_labels.append(child as Label)
			_lengths.append(maxi((child as Label).text.length(), 1))
			_total += _lengths[-1]
	_show_typed()


func _clear_paper() -> void:
	if is_instance_valid(_paper):
		_paper.queue_free()
	_paper = null
	_page = null


func _process(delta: float) -> void:
	if not is_typing or _paper == null:
		set_process(false)
		return
	var quick := HURRY if _station.is_held() else 1.0
	var before := _at
	_at = minf(_at + PACE * quick * delta, _total)
	_tick -= delta
	if _tick <= 0.0:
		_tick = randf_range(0.055, 0.095)
		_strike()
	if floori(before / PER_LINE) != floori(_at / PER_LINE):
		sound("greenhouse_type_return", PLATEN, -15.0, 1.25)
	for reel: Node3D in _reels:
		reel.rotation.z -= delta * 3.0 * quick
	_carriage.position.x = lerpf(_carriage.position.x, 0.045 - 0.09 * fmod(_at, PER_LINE) / PER_LINE, 1.0 - exp(-14.0 * delta))
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = 0.05
		_show_typed()
	if _at >= _total:
		_show_typed()
		_finish()


func _strike() -> void:
	sound("freight_type", Vector3(0, 0.15, 0.05), -13.0, randf_range(0.94, 1.08))
	var key := _keys.pick_random() as Node3D
	key.position.y = -0.006
	_bar.rotation.x = -0.55
	var back := create_tween().set_parallel()
	back.tween_property(key, "position:y", 0.0, 0.06)
	back.tween_property(_bar, "rotation:x", 0.9, 0.05)


## Shows the letters typed so far, and feeds the paper up out of the roller to them.
func _show_typed() -> void:
	if _page == null:
		return
	var left := _at
	var bottom := 120.0
	for i: int in _labels.size():
		var label := _labels[i]
		var share := clampf(left / _lengths[i], 0.0, 1.0)
		label.visible_characters = roundi(share * _lengths[i])
		left -= _lengths[i]
		if share > 0.0:
			var rows := maxi(label.get_line_count(), 1)
			bottom = maxf(bottom, _page.column.position.y + label.position.y + label.size.y * ceilf(share * rows) / rows)
	var shown := clampf((bottom + 26.0) / _drawing.size.y, 0.06, 1.0)
	if _at >= _total:
		shown = 1.0
	var mesh := _paper.mesh as QuadMesh
	mesh.size = Vector2(OfficePaper.size_of(_letter).x, _tall * shown)
	_material.uv1_scale.y = shown
	_paper.position = Vector3(0, 0.012, -0.024) + Basis(Vector3.RIGHT, LEAN) * Vector3(0, _tall * shown / 2.0, 0)
	_drawing.render_target_update_mode = SubViewport.UPDATE_ONCE


func _finish() -> void:
	is_typing = false
	_finished = true
	set_process(false)
	sound("desk_bell", PLATEN, -18.0, 1.5)
	sound("page", PLATEN, -8.0)
	var kept := HospitalFront.memory(self)
	kept["front_discharges"] = int(kept.get("front_discharges", 0)) + 1
	kept["front_letter"] = _letter
	kept["front_admitted"] = false
	kept["front_discharged"] = true
	_show_copy()
	_station.say_hint("[Esc]  Take your letter")
	fact("hospital_discharged")
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.tell(&"discharged", {"tests": _done})
	typed.emit()


## The carbon copy, in the tray beside the machine.
func _show_copy() -> void:
	var letter: Dictionary = HospitalFront.memory(self).get("front_letter", {})
	if letter.is_empty():
		return
	var carbon := letter.duplicate(true)
	carbon["paper"] = "dfe2ea"
	carbon["ink"] = "2c3f7c"
	carbon["name"] = "carbon copy"
	if _copy == null:
		_copy = HospitalFrontSheet.new()
		_copy.name = "Copy"
		_copy.written = carbon
		_copy.position = Vector3(-0.4, 0.008, 0.03)
		_copy.rotation.y = 0.08
		add_child(_copy)
	else:
		_copy.rewrite(carbon)
