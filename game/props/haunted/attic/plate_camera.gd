class_name HauntedPlateCamera
extends HauntedAtticProp
## Mr. Finch's big camera. Whoever is under the cloth sees the room upside down
## in the ground glass. An empty chair and green light bring Mr. Finch himself.
##
## The one behind the camera stands at +Z. The lens looks along -Z.

const PLATE := &"finch_plate"
const EXPOSED := &"finch_exposed"
const LENS := Vector3(0, 1.36, -0.42)
const GLASS := Vector3(0, 1.38, 0.235)
const SECONDS := 4.0

@export var chair: Array = [0.0, -2.9] ## Where the sitter's chair is, from here.

var is_loaded := false
var spirit: HauntedGhost
var is_exposing := false

var _station: PropStation
var _load: Interactable
var _view: SubViewport
var _lens: Camera3D
var _glass: ShaderMaterial
var _holder: Node3D
var _cap: Node3D
var _turn := 0.0
var _coming := false
var _patience := 0.0
var _voice: Voice


func _ready() -> void:
	remember()
	_view = SubViewport.new()
	_view.size = HauntedFilm.SHOT
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_lens = Camera3D.new()
	_lens.fov = 40.0
	_lens.cull_mask = 0xFFFFF & ~HauntedFilm.BEHIND_LENS
	_view.add_child(_lens)
	_lens.make_current()
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/haunted/attic/glass.gdshader") as Shader
	_glass.set_shader_parameter(&"view", _view.get_texture())
	sheet(Vector2(0.3, 0.225), _glass, GLASS)
	_holder = pivot(Vector3(0.1, 1.38, 0.2))
	box(Vector3(0.36, 0.27, 0.016), Vector3.ZERO, "haunted_wood", _holder)
	box(Vector3(0.02, 0.1, 0.02), Vector3(0.19, 0, 0), "haunted_brass", _holder)
	_cap = pivot(LENS)
	var lid := cylinder(0.062, 0.03, Vector3(0, 0, -0.012), "#17120f r0.6", _cap)
	lid.rotation.x = PI / 2.0
	_station = station("Look through the camera", "", Vector3(0.5, 0.5, 0.3), Vector3(0, 1.4, 0.24), GLASS + Vector3(0, 0.01, 0.3), GLASS)
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held():
			expose())
	_load = handle("Load a glass plate", Vector3(0.16, 0.4, 0.42), Vector3(0.24, 1.38, 0.02), _on_load)
	_voice = Voice.add_to(self, Vector3(chair[0], 1.2, chair[1]))
	_show()
	set_process(false)


func _on_load(by: Player) -> void:
	if is_loaded:
		Captions.say(self, "There is a plate in it already.")
	elif Hands.has(self, PLATE):
		Hands.of(by).discard()
		is_loaded = true
		sound("haunted_attic_plate", LENS, -8.0)
		_show()
	else:
		Captions.say(self, "It wants a glass plate. They are in the box on the shelf.")


func _show() -> void:
	_holder.visible = is_loaded
	_load.prompt = "Look at the plate holder" if is_loaded else "Load a glass plate"


func _hint() -> void:
	_station.say_hint(("[Space]  Expose the plate      " if is_loaded else "No plate      ") + "[A] [D]  Turn      [Esc]  Step back")


func _begin() -> void:
	if not is_loaded and Hands.has(self, PLATE):
		_on_load(_station.player)
	_hint()
	_coming = false
	_patience = 0.0
	_cap.hide()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	create_tween().tween_method(func(value: float) -> void: _glass.set_shader_parameter(&"awake", value), 0.0, 1.0, 0.5)
	sound("haunted_attic_cap", LENS, -12.0)
	_aim()
	set_process(true)
	fact("haunted_attic_camera")


func _finish() -> void:
	set_process(false)
	_cap.show()
	_glass.set_shader_parameter(&"awake", 0.0)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if spirit != null:
		spirit.fade(0.6)


func _aim() -> void:
	_lens.global_transform = global_transform * Transform3D(Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, -0.1), LENS + Vector3(0, 0, -0.06))


func chair_point() -> Vector3:
	return to_global(Vector3(chair[0], 0.0, chair[1]))


## Green light on the chair, and nobody at rest yet.
func is_inviting() -> bool:
	var at_home := house()
	return at_home != null and not at_home.is_rested("finch") and HauntedLantern.shining_on(self, chair_point() + Vector3.UP * 0.8) > 0.12


func _process(delta: float) -> void:
	if not is_exposing:
		_turn = clampf(_turn - _station.stick().x * delta * 0.25, -0.2, 0.2)
	_aim()
	_patience += delta
	var inviting := is_inviting()
	if inviting and not _coming and _patience > 2.0:
		_coming = true
		if spirit == null:
			spirit = HauntedGhost.add_to(self, "finch")
		HauntedFilm.only_on_film(spirit)
		spirit.position = Vector3(chair[0] - 0.05, -0.4, float(chair[1]) + 0.12) # Seated, as nearly as he can manage.
		spirit.appear(3.5, 0.85)
		house().gutter(chair_point() + Vector3.UP, 5.0)
		Captions.say(self, "Somebody slips into the glass, upside down, and sits.")
	elif not inviting and _coming and not is_exposing:
		_coming = false
		spirit.fade(1.0)
	elif not inviting and not _coming and _patience > 6.0 and _patience - delta <= 6.0:
		Captions.say(self, "An empty chair, upside down. It looks like somebody waiting for better light."
				if house() != null and not house().is_rested("finch") else "An empty chair. He has what he wanted.")


func expose() -> void:
	if is_exposing:
		return
	if not is_loaded:
		Captions.say(self, "There is no plate in it.")
		return
	is_exposing = true
	var real := _coming and spirit != null
	sound("haunted_attic_cap", LENS, -8.0)
	if real:
		_voice.speak("haunted_attic/finch_still")
	else:
		Captions.say(self, "Hold still.")
	var clock := create_tween()
	clock.tween_interval(SECONDS)
	await clock.finished
	real = real and spirit != null and spirit.presence > 0.3
	var shot: Image = await HauntedFilm.take(self, _lens.global_transform, _lens.fov)
	sound("haunted_attic_cap", LENS, -8.0, 0.9)
	is_exposing = false
	is_loaded = false
	_show()
	var by := _station.player
	_station.leave()
	if by == null:
		by = get_tree().get_first_node_in_group(&"player") as Player
	Hands.of(by).take(exposed_plate(HauntedFilm.pack(shot), real))
	Captions.say(self, "Now the darkroom, before it changes its mind." if real else "One exposed plate. The darkroom is behind the partition.")


static func plate(id: StringName, title: String) -> Held:
	var held := Held.new(id, title, Vector3(0.2, 0.03, 0.26))
	Blocks.add_mesh(held, "Holder", Blocks.box_mesh(Vector3(0.2, 0.018, 0.26), "haunted_wood"), Vector3(0, 0.01, 0))
	Blocks.add_mesh(held, "Slide", Blocks.box_mesh(Vector3(0.17, 0.004, 0.23), "#16120f r0.35"), Vector3(0, 0.02, 0))
	Blocks.add_mesh(held, "Tab", Blocks.box_mesh(Vector3(0.05, 0.012, 0.02), "haunted_brass"), Vector3(0, 0.012, -0.14))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.25, 0)), Vector3(0.24, -0.26, -0.5))
	return held


static func exposed_plate(picture: String, real: bool) -> Held:
	var held := plate(EXPOSED, "Exposed plate")
	held.data = {"picture": picture, "finch": real, "caption": "Mr. Finch, by himself" if real else "A chair, waiting"}
	return held


func capture() -> Variant:
	return is_loaded


func restore(state: Variant) -> void:
	is_loaded = bool(state)
	_show()
