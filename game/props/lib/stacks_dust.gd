class_name LibStacksDust
extends Prop
## A table nobody has wiped since 1911. A finger writes in its dust, and what is
## written stays. A sleeve clears it, and by another day it has settled again.

const SIZE := Vector2(1.16, 0.58)
const DOTS := Vector2i(464, 232)
const TOP := 0.803
const FULL := 235

var _dust := PackedByteArray()
var _image: Image
var _texture: ImageTexture
var _station: PropStation
var _down := false
var _last := Vector2.INF
var _rub: AudioStreamPlayer3D
var _changed := false
var _touched := false


func _ready() -> void:
	remember()
	_settle()
	_image = Image.create_from_data(DOTS.x, DOTS.y, false, Image.FORMAT_R8, _dust)
	_texture = ImageTexture.create_from_image(_image)
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/lib/stacks_dust.gdshader") as Shader
	look.set_shader_parameter(&"dust", _texture)
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	sheet.material = look
	part(sheet, Vector3(0, TOP, 0)).name = "Dust"
	_station = station("Write in the dust", "[Mouse]  Write      [R]  Wipe it with a sleeve      [Esc]  Step back", Vector3(1.2, 0.08, 0.6), Vector3(0, 0.8, 0), Vector3(0, 1.62, 0.34), Vector3(0, TOP, 0.02))
	_station.wants_mouse = true
	_station.pressed.connect(_on_input)
	_station.began.connect(func() -> void:
		if _rub == null:
			_rub = loop("loop_lib_stacks_finger", Vector3(0, TOP, 0), -60.0)
		_rub.play()
		set_process(true))
	_station.finished.connect(func() -> void:
		_down = false
		_rub.stop()
		set_process(false))
	set_process(false)


func _settle() -> void:
	_dust.resize(DOTS.x * DOTS.y)
	_dust.fill(FULL)


func capture() -> Variant:
	return {"day": Time.get_date_string_from_system(), "dust": Marshalls.raw_to_base64(_dust.compress(FileAccess.COMPRESSION_ZSTD)) if _touched else ""}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	var packed := String(saved.get("dust", ""))
	if packed.is_empty():
		return
	var found := Marshalls.base64_to_raw(packed).decompress(DOTS.x * DOTS.y, FileAccess.COMPRESSION_ZSTD)
	if found.size() != DOTS.x * DOTS.y:
		return
	_dust = found
	_touched = true
	if String(saved.get("day", "")) != Time.get_date_string_from_system(): # A little more comes down each day.
		for i: int in _dust.size():
			_dust[i] = mini(_dust[i] + 90, FULL)
	_show()


## How much of the table has been written on, from 0 to 1.
func written() -> float:
	var clear := 0
	for dot: int in _dust:
		if dot < 120:
			clear += 1
	return float(clear) / _dust.size()


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_down = event.is_pressed()
		_last = Vector2.INF
		if _down:
			_touch((event as InputEventMouseButton).position)
	elif event is InputEventMouseMotion and _down:
		_touch((event as InputEventMouseMotion).position)
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_R:
		wipe()


func wipe() -> void:
	for y: int in DOTS.y: # In broad strokes, not very clean ones.
		for x: int in DOTS.x:
			_dust[y * DOTS.x + x] = mini(_dust[y * DOTS.x + x], 14 + int(12.0 * (1.0 + sin(y * 0.21 + sin(x * 0.013) * 2.0))))
	_touched = true
	sound("moby_library_dust", Vector3(0, TOP, 0), -8.0)
	_show()


func _touch(mouse: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(mouse))
	var way := (global_basis.inverse() * camera.project_ray_normal(mouse)).normalized()
	if way.y > -0.01:
		return
	var hit := from + way * ((TOP - from.y) / way.y)
	write_to((Vector2(hit.x, hit.z) / SIZE + Vector2.ONE * 0.5) * Vector2(DOTS))


## Draws a finger's width from the last point to this one, in dots.
func write_to(to: Vector2) -> void:
	var start := to if _last == Vector2.INF else _last
	_last = to
	var steps := maxi(ceili(start.distance_to(to) / 1.5), 1)
	for i: int in steps + 1:
		var at := start.lerp(to, float(i) / steps)
		for y: int in range(maxi(int(at.y) - 6, 0), mini(int(at.y) + 7, DOTS.y)):
			for x: int in range(maxi(int(at.x) - 6, 0), mini(int(at.x) + 7, DOTS.x)):
				var off := Vector2(x, y).distance_to(at)
				var dot := y * DOTS.x + x
				if off < 3.6:
					_dust[dot] = mini(_dust[dot], int(remap(off, 2.4, 3.6, 0, 70)) if off > 2.4 else 0)
				elif off < 5.2 and _dust[dot] > 150: # It banks up beside the finger.
					_dust[dot] = 255
	_touched = true
	_changed = true


func _process(delta: float) -> void:
	var loud := -14.0 if _changed else -60.0
	_rub.volume_db = move_toward(_rub.volume_db, loud, delta * 260.0)
	if _changed:
		_changed = false
		_show()


func _show() -> void:
	_image.set_data(DOTS.x, DOTS.y, false, Image.FORMAT_R8, _dust)
	_texture.update(_image)
