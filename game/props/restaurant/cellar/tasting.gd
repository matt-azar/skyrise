class_name RestCellarTasting
extends Prop
## Five wines in disguise. The player looks, swirls, smells and tastes, then pins each on a
## map of where it was born. Another five stand here the next time.

const TOP := 0.79
const COUNT := 5
const MAP := Rect2(-0.42, 1.03, 0.84, 0.84) ## On the wall behind, from its lower left corner.
const MAP_Z := -0.335
const AT_NOSE := Vector3(-0.3, 1.27, 0.42)
const HINT := "[A] [D]  Glass      [1] Look   [2] Swirl   [3] Smell   [4] Taste      [W] [S]  Region      [Space] or click  Pin it there      [Esc]  Leave"
const DONE := "[Space]  Taste another five      [Esc]  Leave"

var mix_number := 0
var mix: Array[int] = [] ## Which wines, by their place in the data.
var known: Array[int] = [] ## What has been found out about each: 1 look, 2 swirl, 4 smell, 8 taste.
var placed: Array[int] = [] ## The region each is pinned on, or -1.
var revealed := false
var best := 0
var selected := 0
var region := 0

var _station: PropStation
var _glasses: Array[RestCellarGlass] = []
var _sleeves: Array[Label3D] = []
var _pins: Array[Node3D] = []
var _ring: MeshInstance3D
var _mark: MeshInstance3D
var _stain: MeshInstance3D
var _stain_paint: StandardMaterial3D
var _notes: Label3D
var _scent: Array[Label3D] = []
var _busy := false
var _out := false
var _diploma: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	var sheet := QuadMesh.new()
	sheet.size = MAP.size
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://art/textures/rest_cellar/map.jpg") as Texture2D
	paper.roughness = 0.9
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.12
	sheet.material = paper
	part(sheet, Vector3(MAP.get_center().x, MAP.get_center().y, MAP_Z))
	for i: int in COUNT:
		var x := -0.36 + i * 0.18
		var sleeve := pivot(Vector3(x, TOP, -0.17))
		RestCellarThings.turned(sleeve, [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.045, 0.19), Vector2(0.024, 0.235), Vector2(0.021, 0.262), Vector2(0.026, 0.275), Vector2(0, 0.277)], "#2a2a2e r0.95")
		RestCellarThings.turned(sleeve, [Vector2(0.0225, 0.25), Vector2(0.024, 0.254), Vector2(0.0225, 0.258)], "#1f6468 r0.5")
		_sleeves.append(words(str(i + 1), 0.075, Vector3(0, 0.11, 0.0465), Color("e8d29a"), "deco", sleeve))
		var glass := RestCellarGlass.new("wine")
		glass.position = Vector3(x, TOP, 0.03)
		add_child(glass)
		_glasses.append(glass)
		var pin := pivot(Vector3.ZERO)
		cylinder(0.0015, 0.03, Vector3(0, 0, 0.015), "#c9c8c2 r0.2 m0.9", pin).rotation.x = PI / 2.0
		ball(0.013, Vector3(0, 0, 0.034), "#8e1f3a r0.3", pin)
		var number := words(str(i + 1), 0.026, Vector3(0, 0, 0.0485), Color("fff4d8"), "serif_bold", pin)
		number.render_priority = 2
		_pins.append(pin)
	await FloorManager.breathe(self)
	_ring = RestCellarThings.turned(self, [Vector2(0.036, 0.0), Vector2(0.042, 0.0), Vector2(0.042, 0.003), Vector2(0.036, 0.003)], "#e8b860 r0.3 g0.6")
	_mark = RestCellarThings.turned(self, [Vector2(0.042, 0.0), Vector2(0.048, 0.0), Vector2(0.048, 0.004), Vector2(0.042, 0.004)], "#e8b860 r0.3 g0.8")
	_mark.rotation.x = PI / 2.0
	# Light that has come through the wine, on the white cloth.
	_stain_paint = StandardMaterial3D.new()
	_stain_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stain_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 0.85))
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.98, 0.5)
	_stain_paint.albedo_texture = soft
	var pool := QuadMesh.new()
	pool.size = Vector2(0.17, 0.11)
	pool.material = _stain_paint
	_stain = part(pool, Vector3(AT_NOSE.x, TOP + 0.006, 0.27))
	_stain.rotation.x = -PI / 2.0
	_stain.visible = false
	for i: int in 3:
		var word := words("", 0.045, AT_NOSE + Vector3([-0.03, 0.11, 0.02][i], 0.2 + i * 0.062, -0.02), Color("fbe9bd"), "serif_italic")
		word.outline_size = 14
		word.outline_modulate = Color(0.08, 0.04, 0.03, 0.85)
		word.modulate.a = 0.0
		word.no_depth_test = true
		word.render_priority = 6
		word.outline_render_priority = 5
		_scent.append(word)
	_notes = words("", 0.021, Vector3(0.478, 1.79, MAP_Z + 0.012), Color("2a2018"), "hand")
	_notes.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_notes.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_notes.width = 0.3 / _notes.pixel_size
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.line_spacing = -8.0
	_diploma = pivot(Vector3(-0.64, 1.45, MAP_Z))
	rounded(Vector3(0.3, 0.38, 0.02), 0.006, Vector3.ZERO, "rest_wood_loose", _diploma)
	box(Vector3(0.25, 0.33, 0.004), Vector3(0, 0, 0.0105), "#f0e6cc r0.9", _diploma)
	words("Certificate", 0.042, Vector3(0, 0.1, 0.0135), Color("14565c"), "script", _diploma)
	words("Blind tasting\nFive wines of five\nplaced correctly", 0.021, Vector3(0, 0.005, 0.0135), Color("2a2018"), "serif", _diploma)
	words("L. Faure", 0.034, Vector3(0.03, -0.11, 0.0135), Color("25356b"), "hand", _diploma)
	_station = station("Taste five wines blind", HINT, Vector3(1.4, 0.7, 0.5), Vector3(0, 1.1, 0.1), Vector3(0.0, 1.5, 1.05), Vector3(0.0, 1.24, -0.2))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_press)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	deal()
	_show()


## Five wines from five different places.
func deal() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1900 + mix_number * 77
	var regions := {}
	var wines: Array = RestCellarThings.data().wines
	mix.clear()
	while mix.size() < COUNT:
		var wine := dice.randi_range(0, wines.size() - 1)
		if not regions.has(wines[wine].region):
			regions[wines[wine].region] = true
			mix.append(wine)
	known.assign([0, 0, 0, 0, 0])
	placed.assign([-1, -1, -1, -1, -1])
	revealed = false


func wine(which: int) -> Dictionary:
	return RestCellarThings.data().wines[mix[which]]


## Where a region is on the wall.
func spot(which: int) -> Vector3:
	var at: Array = RestCellarThings.data().regions[which].at
	return Vector3(MAP.position.x + float(at[0]) * MAP.size.x, MAP.end.y - float(at[1]) * MAP.size.y, MAP_Z + 0.004)


func capture() -> Dictionary:
	return {"mix": mix_number, "known": known, "placed": placed, "revealed": revealed, "best": best}


func restore(state: Dictionary) -> void:
	mix_number = int(state.get("mix", 0))
	deal()
	best = int(state.get("best", 0))
	revealed = bool(state.get("revealed", false))
	for i: int in COUNT:
		known[i] = int((state.get("known", known) as Array)[i])
		placed[i] = int((state.get("placed", placed) as Array)[i])
	_show()


# --- Using it


func _begin() -> void:
	_station.say_hint(_done() if revealed else HINT)
	_ring.visible = true
	_mark.visible = not revealed
	_choose(selected, true)


func _end() -> void:
	_put_down()
	_ring.visible = false
	_mark.visible = false
	_busy = false


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var near := _region_at((event as InputEventMouseMotion).position)
		if near >= 0 and near != region and not revealed:
			region = near
			_show()
		return
	var click := event as InputEventMouseButton
	if click != null:
		if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
			return
		if revealed:
			next()
			return
		var glass := _glass_at(click.position)
		var place := _region_at(click.position)
		if glass >= 0:
			if glass == selected:
				look_closer(_next_step())
			else:
				_choose(glass)
		elif place >= 0:
			region = place
			pin()
		return
	if event.is_echo():
		return
	var number := Captions.picked(event)
	if number >= 0 and number < 4:
		look_closer(number)
	elif event.is_action_pressed(&"left"):
		_choose(posmod(selected - 1, COUNT))
	elif event.is_action_pressed(&"right"):
		_choose(posmod(selected + 1, COUNT))
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		region = posmod(region + (1 if event.is_action_pressed(&"back") else -1), _regions().size())
		sound("rome_tiring_tick", spot(region), -20.0)
		_show()
	elif event.is_action_pressed(&"fire"):
		if revealed:
			next()
		else:
			pin()


func _regions() -> Array:
	return RestCellarThings.data().regions


func _region_at(at: Vector2) -> int:
	return _nearest(at, _regions().size(), func(i: int) -> Vector3: return spot(i), 0.055)


func _glass_at(at: Vector2) -> int:
	return _nearest(at, COUNT, func(i: int) -> Vector3: return Vector3(-0.36 + i * 0.18, TOP + 0.1, 0.03), 0.085)


## The thing under the mouse, or -1. `reach` is in meters.
func _nearest(at: Vector2, count: int, place: Callable, reach: float) -> int:
	var camera := get_viewport().get_camera_3d()
	var found := -1
	var least := INF
	for i: int in count:
		var middle: Vector3 = to_global(place.call(i))
		var center := camera.unproject_position(middle)
		var wide := center.distance_to(camera.unproject_position(middle + camera.global_basis.x * reach))
		var off := at.distance_to(center)
		if off < wide and off < least:
			least = off
			found = i
	return found


func _choose(which: int, quietly := false) -> void:
	if _busy:
		return
	_put_down()
	selected = which
	if not quietly:
		sound("hotel_clink", _glasses[which].position, -20.0, 1.0 + which * 0.04)
		if not revealed:
			_station.say_hint(HINT)
	_show()


## The first thing not yet done with this glass.
func _next_step() -> int:
	for i: int in 4:
		if known[selected] & (1 << i) == 0:
			return i
	return 3


func _home(which: int) -> Vector3:
	return Vector3(-0.36 + which * 0.18, TOP, 0.03)


func _put_down() -> void:
	if _tween != null:
		_tween.kill()
	_stain.visible = false
	for word: Label3D in _scent:
		word.modulate.a = 0.0
		word.outline_modulate.a = 0.0
	if _out:
		_out = false
		_glasses[selected].position = _home(selected)
		_glasses[selected].rotation = Vector3.ZERO


## Looks (0), swirls (1), smells (2) or tastes (3).
func look_closer(step: int) -> void:
	if _busy or revealed:
		return
	_put_down()
	_busy = true
	_out = true
	var glass := _glasses[selected]
	var facts := wine(selected)
	_tween = create_tween()
	_tween.tween_property(glass, ^"position", AT_NOSE - Vector3(0, 0.1, 0), 0.35).set_trans(Tween.TRANS_SINE)
	match step:
		0:
			_tween.tween_property(glass, ^"rotation:x", 0.75, 0.3)
			_tween.tween_callback(func() -> void:
				_stain.visible = true
				_stain_paint.albedo_color = Color(facts.color)
				Captions.say(self, String(facts.look) + "."))
			_tween.tween_interval(1.4)
		1:
			_tween.tween_callback(sound.bind("restaurant_cellar_swirl", AT_NOSE, -6.0))
			_tween.tween_method(func(t: float) -> void:
				glass.position = AT_NOSE + Vector3(cos(t) * 0.022, -0.1, sin(t) * 0.022)
				glass.rotation = Vector3(sin(t) * 0.12, 0, -cos(t) * 0.12), 0.0, TAU * 3.0, 1.25)
			_tween.tween_callback(func() -> void: Captions.say(self, "The smell of the wine is stronger now."))
		2:
			_tween.tween_property(glass, ^"rotation:x", 0.35, 0.25)
			_tween.tween_callback(sound.bind("deep_puff", AT_NOSE, -22.0, 1.4))
			var words_: Array = facts.nose
			var awake := known[selected] & 2 != 0
			for i: int in 3:
				var word := _scent[i]
				word.text = words_[i] if i < 2 or awake else "swirl for more"
				_tween.tween_property(word, ^"modulate:a", 1.0, 0.3)
				_tween.parallel().tween_property(word, ^"outline_modulate:a", 0.85, 0.3)
			_tween.tween_interval(1.2)
		3:
			_tween.tween_property(glass, ^"position", AT_NOSE + Vector3(0.12, 0.0, 0.2), 0.3)
			_tween.parallel().tween_property(glass, ^"rotation:x", 0.7, 0.3)
			_tween.tween_callback(func() -> void:
				sound("penthouse_sip", AT_NOSE, -8.0)
				Captions.say(self, facts.taste))
			_tween.tween_interval(0.8)
			_tween.tween_property(glass, ^"rotation:x", 0.0, 0.3)
	_tween.tween_callback(func() -> void:
		_busy = false
		known[selected] |= 1 << step
		_write())


## Pins the glass in hand on the region pointed at.
func pin() -> void:
	if _busy or revealed:
		return
	placed[selected] = region
	sound("rome_tiring_tick", spot(region), -8.0, 0.8)
	Captions.say(self, "Glass %d is pinned on %s." % [selected + 1, _regions()[region].name])
	if not placed.has(-1):
		_reveal()
		return
	_put_down()
	for i: int in COUNT: # On to the next one that has no home.
		if placed[(selected + 1 + i) % COUNT] < 0:
			selected = (selected + 1 + i) % COUNT
			break
	_station.say_hint(HINT)
	_show()


func right() -> int:
	var total := 0
	for i: int in COUNT:
		if placed[i] >= 0 and _regions()[placed[i]].id == wine(i).region:
			total += 1
	return total


func _done() -> String:
	return "%d of %d are right. Best: %d      %s" % [right(), COUNT, best, DONE]


func _reveal() -> void:
	_put_down()
	revealed = true
	var score := right()
	best = maxi(best, score)
	fact("restaurant_blind_tasting")
	sound("curtain", Vector3(0, 1.0, -0.17), -10.0, 1.5)
	_show()
	_station.say_hint(_done())
	RestCellarLucien.say(self, "tasting_five" if score == COUNT else "tasting_none" if score == 0 else "tasting_some")
	if score == COUNT and _station.player != null:
		Hands.of(_station.player).take(_certificate())


## Another five.
func next() -> void:
	mix_number += 1
	deal()
	selected = 0
	sound("hotel_pour", Vector3(0, TOP, 0), -10.0)
	_show()
	_station.say_hint(HINT)


func _certificate() -> Held:
	var held := Held.new(&"tasting_certificate", "Lucien's certificate", Vector3(0.21, 0.01, 0.28))
	var sheet := Node3D.new()
	sheet.rotation.x = -PI / 2.0
	sheet.position.y = 0.004
	held.add_child(sheet)
	var paper := BoxMesh.new()
	paper.size = Vector3(0.21, 0.28, 0.002)
	paper.material = Blocks.material("#f0e6cc r0.9")
	RestCellarThings.meshed(sheet, paper)
	words("Certificate", 0.036, Vector3(0, 0.09, 0.002), Color("14565c"), "script", sheet)
	words("Blind tasting\nFive wines of five\nplaced correctly", 0.018, Vector3(0, 0.01, 0.002), Color("2a2018"), "serif", sheet)
	words("L. Faure", 0.028, Vector3(0.03, -0.09, 0.002), Color("25356b"), "hand", sheet)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.18, -0.2, -0.45))
	held.verb = "Read it"
	held.on_use = func(_by: Player) -> void: Captions.say(held, "The certificate is for placing five wines of five correctly.")
	return held


func _show() -> void:
	var using := _station != null and _station.in_use()
	for i: int in COUNT:
		if not (_out and i == selected):
			_glasses[i].position = _home(i)
		_glasses[i].fill(0.34, Color(wine(i).color))
		_pins[i].visible = placed[i] >= 0
		if placed[i] >= 0: # Side by side when two share a place.
			_pins[i].position = spot(placed[i]) + Vector3((placed.slice(0, i) as Array).count(placed[i]) * 0.028, 0, 0)
		_sleeves[i].text = str(i + 1)
		_sleeves[i].pixel_size = 0.075 / 64.0
		_sleeves[i].modulate = Color("e8d29a")
		if revealed:
			var correct: bool = _regions()[placed[i]].id == wine(i).region if placed[i] >= 0 else false
			_sleeves[i].text = _name_of(wine(i).region)
			_sleeves[i].pixel_size = 0.0185 / 64.0
			_sleeves[i].modulate = Color("9fd6a0") if correct else Color("f0a890")
	_ring.position = Vector3(_home(selected).x, TOP + 0.002, 0.03)
	_ring.visible = using
	_mark.position = spot(region)
	_mark.visible = using and not revealed
	_diploma.visible = best >= COUNT
	_write()


func _name_of(id: String) -> String:
	for entry: Dictionary in _regions():
		if entry.id == id:
			return entry.name
	return id


func _write() -> void:
	var lines := PackedStringArray()
	for i: int in COUNT:
		var facts := wine(i)
		if revealed:
			lines.append("%d. %s" % [i + 1, facts.remark])
			continue
		var found := PackedStringArray()
		if known[i] & 1:
			found.append(String(facts.look).to_lower())
		if known[i] & 4:
			found.append(", ".join((facts.nose as Array).slice(0, 3 if known[i] & 2 else 2)))
		if known[i] & 8:
			found.append(String(facts.taste).to_lower().trim_suffix("."))
		lines.append("%d. %s" % [i + 1, "; ".join(found) if not found.is_empty() else "?"])
	_notes.text = "\n".join(lines)
