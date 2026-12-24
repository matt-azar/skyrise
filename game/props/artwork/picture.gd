class_name FramedPicture
extends Prop
## A framed picture on a wall, facing +Z with the middle of the picture at the
## origin. One mesh and one material, whatever its frame, mat, label and light.

const LABEL_GAP := 0.055
const HANG_SECONDS := 0.5

## An id in works.json, or any file in art/artwork with a title of its own.
@export var picture := ""
## A key of ArtMesh.FRAMES.
@export var frame := "black"
## Of the picture itself, in meters. 0 is the size of the real thing.
@export var width := 0.0
## Paper around the picture.
@export var mat := 0.0
## These replace what works.json says.
@export var title := ""
@export var artist := ""
@export var year := ""
## A small brass plate under the frame.
@export var label := true
## A brass lamp over the frame, with a switch.
@export var lamp_over := false
@export var lit := true
## Degrees it hangs out of true, until somebody straightens it.
@export var crooked := 0.0
## It is crooked again on every visit.
@export var restless := false
## The picture is gone. Its hook, its label and a clean patch of wall are left.
@export var missing := false
## Said while looking at it.
@export var remark := ""
## The most room there is to step back.
@export var room := 2.6

var size := Vector2.ONE
## The size over the frame.
var outer := Vector2.ONE

var _hung: Node3D
var _mesh: MeshInstance3D
var _station: PropStation
var _straighten: Interactable
var _light: OmniLight3D
var _reading := false
var _tween: Tween


func _ready() -> void:
	var about := ArtMesh.work(picture)
	title = title if not title.is_empty() else String(about.get("title", "Untitled"))
	artist = artist if not artist.is_empty() else String(about.get("artist", ""))
	year = year if not year.is_empty() else String(about.get("year", ""))
	width = width if width > 0.0 else float(about.get("width", 0.6))
	size = Vector2(width, width / float(about.get("shape", 1.4)))
	var opening := size + Vector2.ONE * mat * 2.0
	var thick := clampf(maxf(opening.x, opening.y), 0.75, 1.5)
	var made := ArtMesh.new()
	if missing:
		outer = opening
		made.block(Vector3(0, outer.y * 0.4, 0.006), Vector3(0.012, 0.03, 0.012), ArtMesh.PLATE)
		part(made.finish(ArtMesh.material("pins")), Vector3.ZERO)
		var patch := QuadMesh.new()
		patch.size = outer
		patch.material = Blocks.material("#fff4e2 r0.9 a0.11")
		part(patch, Vector3(0, 0, 0.002))
		_add_label()
		_add_station()
		return
	outer = opening + Vector2.ONE * made.frame(frame, opening, thick) * 2.0
	made.print_at(Vector3(0, 0, 0.01), size)
	if mat > 0.0:
		made.border(size / 2.0, size / 2.0 + Vector2.ONE * 0.003, 0.01, 0.0125, "#fbf8f0 r0.9") # The cut edge of the mat.
		made.border(size / 2.0 + Vector2.ONE * 0.003, opening / 2.0, 0.0125, 0.0125, ArtMesh.MAT)
	if lamp_over:
		_add_lamp_to(made)
	_hung = pivot(Vector3(0, outer.y * 0.42, 0)) # Swings from its hook.
	_mesh = part(made.finish(ArtMesh.material(picture, 0.55 if mat == 0.0 else 0.35)), Vector3(0, -outer.y * 0.42, 0), _hung)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if label:
		_add_label()
	_add_station()
	if lamp_over:
		handle("Switch the picture light", Vector3(0.34, 0.1, 0.2), Vector3(0, outer.y / 2.0 + 0.09, 0.1), func(_player: Player) -> void:
			switch(not lit)
			sound("click", Vector3(0, outer.y / 2.0, 0.1), -12.0))
		switch(lit)
	if crooked != 0.0:
		_straighten = handle("Straighten the picture", Vector3(outer.x, outer.y, 0.12), Vector3(0, 0, 0.06), func(_player: Player) -> void: straighten())
		_hang(crooked)
	if lamp_over or crooked != 0.0:
		remember()


func is_straight() -> bool:
	return is_zero_approx(_hung.rotation.z)


func straighten() -> void:
	_straighten.enabled = false
	_straighten.collision_layer = 0
	_station.enabled = true
	sound("page", Vector3.ZERO, -16.0, 0.6)
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_hung, ^"rotation:z", 0.0, HANG_SECONDS)


func switch(on: bool) -> void:
	lit = on
	if _light == null:
		_light = lamp(Vector3(0, outer.y * 0.32, 0.62), Color("#ffdca6"), 0.55, 1.1 + outer.y, self)
		_light.light_specular = 0.05
	_light.visible = on
	_mesh.set_instance_shader_parameter(&"glow", 0.16 if on else 0.06)


func capture() -> Dictionary:
	return {"lit": lit, "straight": _straighten == null or not _straighten.enabled}


func restore(state: Dictionary) -> void:
	if lamp_over:
		switch(bool(state.get("lit", lit)))
	if crooked == 0.0 or not bool(state.get("straight", false)):
		return
	if restless: # Straightened last time, and leaning the other way now.
		crooked = -crooked
		_hang(crooked)
	else:
		_hang(0.0)


func _hang(degrees: float) -> void:
	if _tween != null:
		_tween.kill()
	_hung.rotation.z = deg_to_rad(degrees)
	var leaning := degrees != 0.0
	_straighten.enabled = leaning
	_straighten.collision_layer = Interactable.LAYER if leaning else 0
	_station.enabled = not leaning


func _label_at() -> Vector3:
	return Vector3(0, -outer.y / 2.0 - LABEL_GAP - 0.022, 0.0)


func _add_label() -> void:
	ArtMesh.label(self, title, artist + (", " + year if not year.is_empty() else ""), _label_at())


func _add_lamp_to(made: ArtMesh) -> void:
	var top := outer.y / 2.0
	var long := clampf(outer.x * 0.45, 0.3, 0.9)
	made.block(Vector3(0, top + 0.02, 0.012), Vector3(0.05, 0.07, 0.024), ArtMesh.PLATE)
	made.block(Vector3(0, top + 0.085, 0.09), Vector3(0.012, 0.012, 0.2), ArtMesh.PLATE, Basis(Vector3.RIGHT, -0.45))
	made.block(Vector3(0, top + 0.115, 0.2), Vector3(long, 0.034, 0.04), ArtMesh.PLATE, Basis(Vector3.RIGHT, 0.5))


## How far back to stand to see all of something, and how wide to look.
func _view_of(tall: float, wide: float, most: float) -> Vector2:
	var needed := maxf(tall, wide / 1.7) * 0.56
	var away := minf(needed / tan(deg_to_rad(25.0)), most)
	return Vector2(away, rad_to_deg(atan(needed / away)) * 2.0)


func _add_station() -> void:
	var front := ArtMesh.depth_of(frame, 1.0) + 0.01
	var far := _view_of(outer.y, outer.x, room)
	var hint := ("[E]  Read the label      " if label else "") + "[Esc]  Step away"
	_station = station("Look at the picture" if not missing else "Look at the empty wall", hint, Vector3(outer.x, outer.y, front), Vector3(0, 0, front / 2.0), Vector3(0, 0, far.x), Vector3.ZERO)
	_station.field_of_view = far.y
	_station.event_name = &"item_read"
	_station.began.connect(func() -> void:
		_reading = false
		if not remark.is_empty():
			Captions.say(self, remark))
	_station.finished.connect(func() -> void: _step_to(0.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if label and event.is_action_pressed(&"interact"):
			read_label(not _reading))


## Leans in to the label, or back out again.
func read_label(close: bool) -> void:
	_reading = close
	_station.say_hint(("[E]  Look at the picture      " if close else "[E]  Read the label      ") + "[Esc]  Step away")
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(_step_to, 0.0 if close else 1.0, 1.0 if close else 0.0, 0.45)


func _step_to(near: float) -> void:
	var far := _view_of(outer.y, outer.x, room)
	var eye := Vector3(0, 0, far.x).lerp(_label_at() + Vector3(0, 0.02, 0.3), near)
	_station.view.position = eye - _station.position
	_station.field_of_view = lerpf(far.y, 40.0, near)
