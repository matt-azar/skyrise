class_name MeetingProjector
extends Prop
## A projector on the meeting table, with a clicker beside it. The slides are in
## data/office_machines.json. While it is off it makes no picture at all.

const LENS := Vector3(0.07, 0.062, 0.122)

## The screen's id on the same floor, as a node name.
@export var screen := "MeetingScreen"

var on := false
var slide := 0

var _power: Interactable
var _next: Interactable
var _lens: MeshInstance3D
var _lamp: MeshInstance3D
var _beam: MeshInstance3D
var _fan: AudioStreamPlayer3D
var _sheet: SubViewport
var _clicker: Node3D


func _ready() -> void:
	remember()
	_lens = part(Shapes.sphere(Vector3(0.05, 0.05, 0.012), Blocks.material("#20262e r0.05")), LENS)
	_lamp = ball(0.004, Vector3(-0.1, 0.1, 0.06), "#5a3a18 r0.4")
	_power = handle("", Vector3(0.14, 0.1, 0.24), Vector3(-0.09, 0.07, 0), func(_player: Player) -> void: switch(not on))
	_next = handle("Next slide", Vector3(0.14, 0.1, 0.24), Vector3(0.09, 0.07, 0), func(_player: Player) -> void: turn(1))
	_clicker = pivot(Vector3(0.34, 0, 0.02))
	_clicker.rotation.y = 0.4
	_lay_clicker()
	switch(false, true)


func capture() -> Variant:
	return [on, slide]


func restore(state: Variant) -> void:
	slide = int(state[1])
	switch(bool(state[0]), true)


func slides() -> Array:
	return OfficeItems.data().slides


func switch(now: bool, instant := false) -> void:
	on = now
	_power.prompt = "Switch off the projector" if on else "Switch on the projector"
	_next.enabled = on
	_lens.material_override = Blocks.material("#e8f0ff g5") if on else null
	_lamp.material_override = Blocks.material("#40ff70 g2") if on else null
	if not instant:
		sound("click", LENS, -8.0)
	if on:
		_fan = loop("loop_slide_projector", LENS, -14.0, 9.0) if _fan == null else _fan
		_fan.play()
		_draw()
		if not instant and _wall() != null and not _wall().is_down:
			Captions.say(self, "The screen is still rolled up.", 3.0)
	else:
		if _fan != null:
			_fan.queue_free()
			_fan = null
		if _wall() != null:
			_wall().show_picture(null)
		if _sheet != null:
			_sheet.queue_free()
			_sheet = null


func turn(step: int) -> void:
	if not on:
		return
	slide = posmod(slide + step, slides().size())
	sound("slide_click", LENS, -6.0, randf_range(0.97, 1.03))
	_draw()
	if slide == slides().size() - 1:
		fact("office.presentation")


func _wall() -> MeetingScreen:
	return get_parent().get_node_or_null(screen) as MeetingScreen if get_parent() != null else null


## Draws one slide once.
func _draw() -> void:
	if _sheet == null:
		_sheet = SubViewport.new()
		_sheet.size = MeetingSlide.SIZE
		_sheet.disable_3d = true
		add_child(_sheet)
	for old: Node in _sheet.get_children():
		old.queue_free()
	_sheet.add_child(MeetingSlide.new(slides()[slide], slide + 1, slides().size()))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _wall() != null:
		_wall().show_picture(_sheet.get_texture())


func _lay_clicker() -> void:
	if Hands.has(self, "clicker"):
		return
	var held := OfficeItems.make("clicker")
	held.on_use = _click.bind(held)
	_clicker.add_child(held)
	Blocks.light_from_probes(_clicker)
	var take := handle("Take the clicker", Vector3(0.07, 0.05, 0.14), Vector3(0, 0.015, 0), func(_player: Player) -> void: pass, _clicker)
	take.used.connect(func(player: Player) -> void:
		take.queue_free()
		Hands.of(player).take(held))


func _click(player: Player, held: Held) -> void:
	Sounds.play(held, "click", Vector3.ZERO, -12.0, 1.4)
	if not is_inside_tree() or player.global_position.distance_to(global_position) > 12.0:
		Captions.say(player, "Nothing in range.", 2.0)
	elif not on:
		Captions.say(player, "The projector is off.", 2.0)
	else:
		turn(1)
