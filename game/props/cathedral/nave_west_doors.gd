class_name CathedralNaveWestDoors
extends Prop
## The great west doors. They are kept locked, because they would open in the outer wall of the
## tower. The small door in the right-hand leaf opens on a barred window with the city beyond.
##
## Its measures match west_doors() in tools/floors/cathedral_nave.py.

const WICKET := Rect2(0.28, 0.12, 0.75, 1.76)
const FACE := 0.10
const PANE := Rect2(0.395, 1.10, 0.52, 0.66) ## The window behind the small door.

var is_open := false

var _hinge: Node3D
var _wicket: Interactable
var _look: PropStation
var _note: Document
var _wind: AudioStreamPlayer3D
var _bar: Tween


func _ready() -> void:
	remember()
	handle("Try the great doors", Vector3(2.6, 0.7, 0.25), Vector3(0, 2.25, 0.20), _try)
	handle("Try the great doors", Vector3(1.4, 1.8, 0.20), Vector3(-0.55, 0.98, 0.14), _try)
	_hinge = pivot(Vector3(WICKET.end.x - 0.006, 0, FACE))
	part(_wicket_mesh(), Vector3.ZERO, _hinge)
	_wicket = handle("", Vector3(0.72, 1.7, 0.12), Vector3(-0.36, 1.0, 0.0), func(_player: Player) -> void: swing(not is_open), _hinge)
	_note = Document.new()
	_note.name = "Note"
	_note.text = "cathedral_nave/doors"
	_note.lying = false
	_note.fixed = true
	_note.position = Vector3(0.655, 0.80, 0.030)
	add_child(_note)
	var view := ShaderMaterial.new()
	view.shader = load("res://game/props/cathedral/nave_peep.gdshader") as Shader
	view.set_shader_parameter(&"out_way", -global_basis.z)
	var pane := QuadMesh.new()
	pane.size = PANE.size
	pane.material = view
	var middle := Vector3(PANE.get_center().x, PANE.get_center().y, 0.012)
	part(pane, middle)
	_look = station("Look out of the window", "[Esc]  Step back", Vector3(PANE.size.x, PANE.size.y, 0.06), middle + Vector3(0, 0, 0.02), middle + Vector3(0, 0.03, 0.42), middle)
	_look.field_of_view = 60.0
	_wind = loop("loop_cathedral_nave_wind", middle, -14.0, 6.0)
	_show()


func _wicket_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var wide := WICKET.size.x / 3.0
	var middle := WICKET.position.y + WICKET.size.y / 2.0
	for i: int in 3:
		made.box(Vector3(wide - 0.006, WICKET.size.y - 0.012, 0.055), Vector3(-wide * (i + 0.5), middle, 0), "cathedral_oak_loose")
	for y: float in [0.36, 1.66]:
		made.box(Vector3(0.60, 0.045, 0.010), Vector3(-0.32, y, 0.032), "#25272a r0.55 m0.7")
		for x: float in [-0.10, -0.24, -0.38, -0.52]:
			made.ball(Vector3(0.022, 0.022, 0.014), Vector3(x, y, 0.038), "#25272a r0.55 m0.7", Vector3.ZERO, 6)
	made.lathe([Vector2(0.032, 0), Vector2(0.040, 0.004), Vector2(0.040, 0.010), Vector2(0.032, 0.014), Vector2(0.032, 0)], Vector3(-0.63, 0.96, 0.042), "#25272a r0.55 m0.7", Vector3(90, 0, 0), 14)
	made.box(Vector3(0.05, 0.12, 0.008), Vector3(-0.63, 0.99, 0.031), "#25272a r0.55 m0.7")
	made.box(Vector3(0.70, 0.10, 0.02), Vector3(-0.375, 0.30, -0.036), "#33231a r0.6")
	made.box(Vector3(0.70, 0.10, 0.02), Vector3(-0.375, 1.60, -0.036), "#33231a r0.6")
	return made.build()


func _try(_player: Player) -> void:
	sound("cathedral_nave_bar", Vector3(0, 1.6, 0.1), -2.0, randf_range(0.94, 1.05))
	Captions.say(self, "The great doors are locked. The small door in them opens.", 3.5)


func swing(now: bool) -> void:
	is_open = now
	sound("cathedral_nave_wicket", Vector3(WICKET.end.x, 1.0, 0.1), -4.0, 1.0 if now else 0.92)
	if _bar != null:
		_bar.kill()
	_bar = create_tween()
	_bar.tween_property(_hinge, ^"rotation:y", _angle(), 1.1).set_trans(Tween.TRANS_SINE)
	_name_things()


func _angle() -> float:
	return deg_to_rad(112.0) if is_open else 0.0


func _name_things() -> void:
	_wicket.prompt = "Shut the small door" if is_open else "Open the small door"
	_look.enabled = is_open
	_look.collision_layer = Interactable.LAYER if is_open else 0
	if is_open:
		_wind.play()
	else:
		_wind.stop()
	_note.enabled = is_open
	_note.collision_layer = Interactable.LAYER if is_open else 0
	_note.visible = is_open


func _show() -> void:
	_hinge.rotation.y = _angle()
	_name_things()


func capture() -> Variant:
	return {"open": is_open}


func restore(state: Variant) -> void:
	is_open = bool((state as Dictionary).get("open", false))
	_show()
