extends Prop
## The Bone Room's microscope and its five slides. What is in the middle of the
## view and in focus gets its name. The last slide has no label.

const PLANKTON := preload("res://game/props/aquarium/keepers_plankton.gdshader")
const BACKDROP := preload("res://game/props/aquarium/keepers_slide.gdshader")
const LENS := preload("res://game/props/aquarium/keepers_lens.gdshader")
const TOP := 0.825
const STAGE := Vector3(0, 0.9795, 0.02)
const TRAY := Vector3(0.36, 0.84, 0.1)
const DOTS := 900
const REACH := 2.3 # How far a slide goes from its middle, in half views.

## The city on the last slide, as keepers_slide.gdshader draws it.
const GRID_TURN := 0.506
const AVENUES := 0.4
const STREETS := 0.1

enum Kind { BOAT, ROUND, CHAIN, COPEPOD, HORNED, STAR, ZOOX, SPECK, CILIATE, CAR, LARVA, THREAD }

const NAMES: Dictionary[Kind, String] = {
	Kind.BOAT: "Pennate diatom", Kind.ROUND: "Centric diatom", Kind.CHAIN: "Chain diatom", Kind.COPEPOD: "Copepod",
	Kind.HORNED: "Dinoflagellate", Kind.STAR: "Radiolarian", Kind.ZOOX: "Zooxanthella", Kind.CILIATE: "Ciliate",
	Kind.LARVA: "Coral larva", Kind.THREAD: "Not in the book", Kind.CAR: "It stops when you look",
}
## Title, water color, seen by light from the side, and how many of what.
const SLIDES: Array[Dictionary] = [
	{"title": "Harbor", "color": "#d9d6ae", "dark": false, "label": "#5c8a6a", "life": {Kind.BOAT: 11, Kind.ROUND: 6, Kind.CHAIN: 5, Kind.COPEPOD: 3, Kind.HORNED: 4, Kind.SPECK: 12}},
	{"title": "Reef", "color": "#bfe0dc", "dark": false, "label": "#2f9aa8", "life": {Kind.ZOOX: 22, Kind.STAR: 5, Kind.LARVA: 3, Kind.ROUND: 4, Kind.COPEPOD: 2, Kind.SPECK: 6}},
	{"title": "Tap water, level 30", "color": "#dfe6ea", "dark": false, "label": "#b9c4c9", "life": {Kind.SPECK: 5, Kind.CILIATE: 1}},
	{"title": "The Well", "color": "#020608", "dark": true, "label": "#12222a", "life": {Kind.HORNED: 13, Kind.STAR: 4, Kind.SPECK: 9, Kind.THREAD: 1}},
	{"title": "", "color": "#000000", "dark": true, "label": "#ece6d4", "life": {Kind.CAR: 1}},
]
const SIZES: Dictionary[Kind, float] = {
	Kind.BOAT: 0.24, Kind.ROUND: 0.19, Kind.CHAIN: 0.34, Kind.COPEPOD: 0.42, Kind.HORNED: 0.24, Kind.STAR: 0.3,
	Kind.ZOOX: 0.075, Kind.SPECK: 0.035, Kind.CILIATE: 0.3, Kind.CAR: 0.035, Kind.LARVA: 0.36, Kind.THREAD: 0.8,
}


class Life extends RefCounted:
	var kind: Kind
	var at := Vector2.ZERO
	var way := 0.0
	var size := 0.2
	var depth := 0.0
	var phase := 0.0
	var pace := 0.0
	var wait := 0.0
	var flash := 0.0
	## Where the car is on the street grid, and where it is going.
	var road := Vector2.ZERO
	var heading := Vector2.ZERO


var slide := 0
var seen: Dictionary = {}

var _station: PropStation
var _glasses: Array[Node3D] = []
var _layer: CanvasLayer
var _view: SubViewport
var _field: Field
var _backdrop: ShaderMaterial
var _lens: ShaderMaterial
var _picture: TextureRect
var _name_label: Label
var _slide_label: Label
var _life: Array[Life] = []
var _at := Vector2.ZERO
var _goal := Vector2.ZERO
var _focus := 0.8
var _focus_goal := 0.8
var _held := 0.0
var _open := 0.0


func _ready() -> void:
	remember()
	for i: int in SLIDES.size():
		var glass := pivot(Vector3.ZERO)
		part(KeepersKit.join([
			[Blocks.box_mesh(Vector3(0.026, 0.0014, 0.076), "#cfe4e6 r0.05"), Vector3.ZERO],
			[Blocks.box_mesh(Vector3(0.025, 0.0018, 0.022), String(SLIDES[i].label) + " r0.7"), Vector3(0, 0, 0.026)],
		]), Vector3.ZERO, glass)
		_glasses.append(glass)
	_lay_out()
	var list := Document.new()
	list.name = "List"
	list.text = "aquarium_keepers/slides"
	list.position = Vector3(-0.22, TOP + 0.006, 0.17)
	list.rotation.y = 0.22
	add_child(list)
	_station = station("Look into the microscope", "Mouse  Move the slide      Wheel or [W] [S]  Focus      [A] [D]  Change slides", Vector3(0.26, 0.45, 0.32), Vector3(0, 1.05, 0.02), Vector3(0, 1.3, 0.035), Vector3(0, 0.9, 0.02))
	_station.name = "Eyepiece"
	_station.began.connect(_look_in)
	_station.finished.connect(_look_away)
	_station.pressed.connect(_on_input)
	var jar := handle("Look at the shell", Vector3(0.18, 0.24, 0.18), Vector3(-0.44, 0.96, -0.12), func(_player: Player) -> void:
		sound("ice_drop", Vector3(-0.44, 0.96, -0.12), -22.0, 0.8)
		Captions.say(self, "Hold it to your ear and you hear the floor below."))
	jar.name = "Shell"


## The slide in use lies on the stage and the others in the tray.
func _lay_out() -> void:
	for i: int in _glasses.size():
		_glasses[i].transform = Transform3D(Basis(Vector3.UP, PI / 2.0), STAGE) if i == slide \
				else Transform3D(Basis(Vector3.UP, 0.03 * sin(i * 4.0)), TRAY + Vector3((i - 2) * 0.052, 0, 0))


# --- At the eyepiece ---

func _look_in() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0 # Under the captions and hints.
	add_child(_layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(black)
	_view = SubViewport.new()
	_view.size = Vector2i(DOTS, DOTS)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_layer.add_child(_view)
	var behind := ColorRect.new()
	behind.size = Vector2(DOTS, DOTS)
	_backdrop = ShaderMaterial.new()
	_backdrop.shader = BACKDROP
	behind.material = _backdrop
	_view.add_child(behind)
	_field = Field.new()
	_field.scope = self
	_field.material = ShaderMaterial.new()
	(_field.material as ShaderMaterial).shader = PLANKTON
	_view.add_child(_field)
	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens = ShaderMaterial.new()
	_lens.shader = LENS
	_picture.material = _lens
	_layer.add_child(_picture)
	_name_label = _caption(Vector2(0.72, 0.44), 30, Color("efe6cc"))
	_slide_label = _caption(Vector2(0.035, 0.08), 26, Color("a9b8ae"))
	_open = 0.0
	_layer.visible = false
	put_in(slide)


func _look_away() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
		_field = null


func _caption(at: Vector2, points: int, color: Color) -> Label:
	var label := Label.new()
	label.anchor_left = at.x
	label.anchor_top = at.y
	Lettering.apply(label, "serif", points, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 6)
	_layer.add_child(label)
	return label


## Changes the slide and shakes it into place, out of focus.
func put_in(which: int) -> void:
	slide = posmod(which, SLIDES.size())
	_lay_out()
	var facts := SLIDES[slide]
	var dice := RandomNumberGenerator.new()
	dice.seed = slide * 77 + 5
	_life.clear()
	for kind: Kind in facts.life:
		for i: int in int(facts.life[kind]):
			var one := Life.new()
			one.kind = kind
			one.at = Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * REACH
			one.way = dice.randf() * TAU
			one.size = SIZES[kind] * dice.randf_range(0.8, 1.2)
			one.depth = dice.randf_range(-0.55, 0.55)
			one.phase = dice.randf()
			one.pace = dice.randf_range(0.6, 1.4)
			one.wait = dice.randf() * 3.0
			if kind == Kind.CAR: # On the third avenue, near the middle.
				one.road = Vector2(AVENUES, STREETS * 2)
				one.at = one.road.rotated(-GRID_TURN)
				one.depth = 0.0
				one.wait = 0.0
			elif kind in [Kind.CILIATE, Kind.THREAD]:
				one.at = Vector2(1.1, -0.5)
			_life.append(one)
	_at = Vector2.ZERO
	_goal = Vector2.ZERO
	_focus = 0.95
	_focus_goal = 0.7
	_held = 0.0
	if _layer != null:
		_backdrop.set_shader_parameter(&"slide", slide)
		_backdrop.set_shader_parameter(&"color", Color(String(facts.color)))
		(_field.material as ShaderMaterial).set_shader_parameter(&"dark", 1.0 if facts.dark else 0.0)
		_slide_label.text = "%d   %s" % [slide + 1, facts.title if not String(facts.title).is_empty() else "(no label)"]
	sound("click", STAGE, -14.0, 1.6)
	fact("aquarium_slide_%d" % (slide + 1))


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# The picture is upside down in a microscope, so the slide seems to go with the hand.
		_goal = (_goal + (event as InputEventMouseMotion).screen_relative * 0.0022).limit_length(REACH)
	elif event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			_focus_goal = clampf(_focus_goal + (0.08 if button == MOUSE_BUTTON_WHEEL_UP else -0.08), -1.0, 1.0)
	elif event.is_action_pressed(&"right"):
		put_in(slide + 1)
	elif event.is_action_pressed(&"left"):
		put_in(slide - 1)
	elif Captions.picked(event) in range(SLIDES.size()):
		put_in(Captions.picked(event))


func _process(delta: float) -> void:
	if _layer == null:
		return
	_open = move_toward(_open, 1.0, delta * 1.7)
	_layer.visible = _open > 0.55 # Once the eye is at the glass.
	var wide := smoothstep(0.55, 1.0, _open)
	_lens.set_shader_parameter(&"open", wide)
	_lens.set_shader_parameter(&"slip", Vector2(0.25, 0.4))
	_focus_goal = clampf(_focus_goal - _station.stick().y * delta * 0.8, -1.0, 1.0)
	var ease_in := 1.0 - exp(-9.0 * delta)
	_focus = lerpf(_focus, _focus_goal, ease_in)
	_at = _at.lerp(_goal, ease_in)
	_backdrop.set_shader_parameter(&"at", _at)
	_backdrop.set_shader_parameter(&"focus", clampf(absf(_focus), 0.0, 1.0))
	var best: Life = null
	for one: Life in _life:
		_live(one, delta)
		if NAMES.has(one.kind) and one.at.distance_to(_at) < maxf(0.17, one.size * 0.6) and blur_of(one) < 0.2 \
				and (best == null or one.at.distance_to(_at) < best.at.distance_to(_at)):
			best = one
	_held = _held + delta if best != null else 0.0
	_name_label.text = _name_of(best) if _held > 0.35 else ""
	_field.queue_redraw()


## 0 is sharp and 1 is a smudge.
func blur_of(one: Life) -> float:
	return clampf(absf(one.depth - _focus) * 1.3 - 0.06, 0.0, 1.0)


func _name_of(one: Life) -> String:
	var id := str(int(one.kind))
	if not seen.has(id):
		seen[id] = true
		sound("right" if seen.size() == NAMES.size() else "page", STAGE, -18.0, 1.2)
		if seen.size() == NAMES.size():
			Captions.say(self, "That is everything in the book, and two that aren't.")
			fact("aquarium_slides_done")
	return "%s\n%d of %d" % [NAMES[one.kind], seen.size(), NAMES.size()]


func _live(one: Life, delta: float) -> void:
	var ahead := Vector2.from_angle(one.way)
	match one.kind:
		Kind.COPEPOD: # Hangs, then jumps.
			one.wait -= delta
			if one.wait < 0.0:
				one.wait = randf_range(1.2, 4.0)
				one.flash = 1.0
				one.way += randf_range(-0.9, 0.9)
			one.flash = move_toward(one.flash, 0.0, delta * 2.6)
			one.at += ahead * delta * (0.02 + 1.6 * one.flash * one.flash)
		Kind.HORNED:
			one.way += delta * 0.25 * one.pace * (1.0 if one.phase > 0.5 else -1.0)
			one.at += ahead * delta * 0.03
			one.wait -= delta
			if one.wait < 0.0:
				one.wait = randf_range(1.5, 7.0) if SLIDES[slide].dark else randf_range(8.0, 20.0)
				one.flash = 1.0
			one.flash = move_toward(one.flash, 0.0, delta * 1.5)
		Kind.CILIATE, Kind.THREAD:
			one.way += sin(Time.get_ticks_msec() / 1000.0 * 0.4 + one.phase * 6.0) * delta * 0.5
			one.at += ahead * delta * (0.16 if one.kind == Kind.CILIATE else 0.06)
		Kind.LARVA:
			one.way += delta * 0.3
			one.at += ahead * delta * 0.07
		Kind.CAR:
			_drive(one, delta)
			return
		_:
			one.way += delta * 0.02 * one.pace * (1.0 if one.phase > 0.5 else -1.0)
			one.at += Vector2(0.012, 0.006) * delta * one.pace
	if one.at.length() > REACH + 0.4: # Turns back at the edge of the drop.
		one.at = one.at.limit_length(REACH + 0.4)
		one.way = (-one.at).angle() + randf_range(-0.6, 0.6)


## The car keeps to the grid and stands still while it is looked at.
func _drive(one: Life, delta: float) -> void:
	if one.at.distance_to(_at) < 0.2 and blur_of(one) < 0.3:
		return
	if one.wait <= 0.0: # At a corner: up an avenue, then along a street.
		var along_street := one.heading.x == 0.0
		var back := one.road.x if along_street else one.road.y
		var side := (-1.0 if back > 0.0 else 1.0) if absf(back) > 1.0 else (1.0 if randf() > 0.5 else -1.0)
		one.heading = Vector2(side, 0) if along_street else Vector2(0, side)
		one.wait = AVENUES if along_street else STREETS * randi_range(2, 5)
	var step := minf(delta * 0.1, one.wait)
	one.wait -= step
	one.road += one.heading * step
	one.at = one.road.rotated(-GRID_TURN)
	one.way = one.heading.angle() - GRID_TURN


func capture() -> Variant:
	return {"slide": slide, "seen": seen}


func restore(state: Variant) -> void:
	slide = clampi(int((state as Dictionary).get("slide", 0)), 0, SLIDES.size() - 1)
	seen = ((state as Dictionary).get("seen", {}) as Dictionary).duplicate()
	_lay_out()


## Draws every creature as one square; the shader does the rest.
class Field extends Node2D:
	var scope: Node
	var _white: Texture2D

	func _init() -> void:
		var dot := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		dot.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(dot)

	func _draw() -> void:
		var half := DOTS / 2.0
		var middle: Vector2 = scope.get(&"_at")
		for one: Life in scope.get(&"_life"):
			var place := (one.at - middle) * half + Vector2.ONE * half
			var blur: float = scope.call(&"blur_of", one)
			var wide := one.size * half * (1.0 + blur * 0.5)
			if place.x < -wide or place.y < -wide or place.x > DOTS + wide or place.y > DOTS + wide:
				continue
			draw_set_transform(place, one.way)
			draw_texture_rect(_white, Rect2(-wide, -wide, wide * 2.0, wide * 2.0), false, Color(int(one.kind) / 16.0, blur, one.phase, one.flash if one.kind in [Kind.HORNED, Kind.COPEPOD] else one.phase))
