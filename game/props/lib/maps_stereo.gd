class_name LibMapsStereo
extends Prop
## A table stereoscope with a box of 14 real stereographs of New York. In the
## round, the picture is drawn from between its two halves and sways, which gives
## one eye what the glass gave two. The two halves can also be put side by side for
## those who can cross their eyes. The stand is in tools/floors/lib_maps.py.

enum { ROUND, PAIR, CROSSED }

const EYES := Vector3(0, 1.2, 0.2)
const HOLDER := Vector3(0, 1.16, -0.31)
const ENOUGH := 5 ## Cards seen in the round before the ticket is stamped.
const HINT := "[A] [D]  Another card      [Mouse]  Lean      [Space]  %s      [Esc]  Look up"
const NEXT: Array[String] = ["Both pictures", "Swap them, to cross your eyes", "In the round"]

var card := 0
var way := ROUND
var seen: Array[String] = []

var _cards: Array = []
var _station: PropStation
var _layer: CanvasLayer
var _glass: ColorRect
var _look: ShaderMaterial
var _words: LibMapsCard
var _held: MeshInstance3D
var _time := 0.0
var _lean := 0.0
var _looked := 0.0


func _ready() -> void:
	remember()
	_cards = LibMaps.data().stereo
	_held = MeshInstance3D.new()
	_held.position = HOLDER
	_held.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_held)
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.visible = false
	add_child(_layer)
	var dark := ColorRect.new()
	dark.color = Color("0b0a09")
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(dark)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/maps_stereo.gdshader")
	_glass = ColorRect.new()
	_glass.material = _look
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.set_anchors_preset(Control.PRESET_CENTER)
	_layer.add_child(_glass)
	_words = LibMapsCard.new(400.0)
	add_child(_words)
	_station = station("Look into the stereoscope", HINT % NEXT[ROUND], Vector3(0.3, 0.3, 0.34), Vector3(0, 1.17, 0.02), EYES, HOLDER)
	_station.field_of_view = 46.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_press)
	handle("Take the next card", Vector3(0.26, 0.18, 0.2), Vector3(0.4, 0.86, 0.02), func(_player: Player) -> void: turn_card(1))
	set_process(false)
	_show_card()


func capture() -> Variant:
	return {"card": card, "way": way, "seen": seen.duplicate()}


func restore(state: Variant) -> void:
	card = posmod(int(state.card), _cards.size())
	way = clampi(int(state.way), ROUND, CROSSED)
	seen.assign(state.seen)
	_show_card()


func turn_card(by: int) -> void:
	card = posmod(card + by, _cards.size())
	sound("lib_maps_card", HOLDER, -10.0, randf_range(0.94, 1.06))
	_time = 0.0
	_looked = 0.0
	_show_card()


func _show_card() -> void:
	var about: Dictionary = _cards[card]
	var front: Texture2D = load(LibMaps.FOLDER + "stereo/%s_card.webp" % about.id)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.178, 0.089)
	quad.material = LibMaps.paint(front)
	_held.mesh = quad
	if not _layer.visible:
		return
	var pair: Texture2D = load(LibMaps.FOLDER + "stereo/%s.webp" % about.id)
	_look.set_shader_parameter(&"pair", pair)
	_look.set_shader_parameter(&"near", load(LibMaps.FOLDER + "stereo/%s_near.webp" % about.id))
	_look.set_shader_parameter(&"way", way)
	var size := Vector2(pair.get_width() / 2.0, pair.get_height())
	size *= 900.0 / size.y if way == ROUND else 1500.0 / (size.x * 2.0)
	if way != ROUND:
		size.x *= 2.0
	_glass.size = size
	_glass.position = -size / 2.0 + get_viewport().get_visible_rect().size / 2.0 + Vector2(0 if way != ROUND else 160, -20)
	_words.write(about.title, "New York, %d" % int(about.year), about.note, "Card %d of %d" % [card + 1, _cards.size()])


func _begin() -> void:
	_layer.visible = true
	_words.visible = true
	_time = 0.0
	_looked = 0.0
	_show_card()
	set_process(true)


func _finish() -> void:
	_layer.visible = false
	_words.visible = false
	for name: StringName in [&"pair", &"near"]:
		_look.set_shader_parameter(name, null)
	set_process(false)


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_lean = clampf(_lean + (event as InputEventMouseMotion).screen_relative.x * 0.003, -1.0, 1.0)
	elif event.is_action_pressed(&"left"):
		turn_card(-1)
	elif event.is_action_pressed(&"right"):
		turn_card(1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		way = (way + 1) % 3
		sound("lib_maps_tool", EYES, -14.0)
		_station.say_hint(HINT % NEXT[way])
		_show_card()


func _process(delta: float) -> void:
	_time += delta
	_lean = move_toward(_lean, 0.0, delta * 0.35)
	_look.set_shader_parameter(&"eye", 0.5 + sin(_time * 2.1) * 0.75 * (1.0 - absf(_lean)) + _lean * 1.1)
	_look.set_shader_parameter(&"fade", clampf(_time * 3.0, 0.0, 1.0))
	if way == ROUND:
		_looked += delta
		var id: String = _cards[card].id
		if _looked > 1.2 and id not in seen:
			seen.append(id)
			if seen.size() >= ENOUGH:
				Lanthorn.stamp(self, "stereo")
