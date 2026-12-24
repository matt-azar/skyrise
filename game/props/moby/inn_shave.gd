class_name MobyInnShave
extends Prop
## A scrap of looking glass, a cake of soap, and the head of a harpoon to shave with.
## The blade follows [A] and [D], and takes off the lather while [Space] is held.

const AT := Vector3(0, 1.50, 0.02)
const BLOBS := 9

var is_lathered := false

var _station: PropStation
var _blade: Node3D
var _lather: Array[MeshInstance3D] = []
var _x := -0.11
var _scrape := 0.0
var _was := 0.0


func _ready() -> void:
	# A bit broken off a bigger glass, held by three nails.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("7d8886")
	glass.metallic = 0.25
	glass.roughness = 0.12
	var scrap := Shapes.prism(PackedVector2Array([Vector2(-0.15, -0.13), Vector2(0.10, -0.17), Vector2(0.17, -0.02), Vector2(0.12, 0.17), Vector2(-0.05, 0.20), Vector2(-0.17, 0.08)]), 0.006, glass)
	part(scrap, AT)
	# Whoever looks in it, against the light from the window.
	for shade: Array in [[Vector3(0, 0.022, 0.0042), Vector3(0.17, 0.23, 1)], [Vector3(0, -0.115, 0.0038), Vector3(0.085, 0.08, 1)]]:
		var head := part(HotelParts.shared("moby_inn_shade", func() -> Array: return [HotelParts.turned(HotelParts.cylinder(1.0, 0.001, 0, -0.0005, 0, "#4b423b r0.6"), Vector3(90, 0, 0))]), AT + (shade[0] as Vector3))
		head.scale = shade[1]
	for nail: Vector2 in [Vector2(-0.16, 0.0), Vector2(0.14, -0.10), Vector2(0.03, 0.19)]:
		ball(0.007, AT + Vector3(nail.x, nail.y, 0.004), MobyInnParts.IRON)
	box(Vector3(0.46, 0.022, 0.13), Vector3(0, 1.21, 0.065), "moby_board_loose")
	for side: float in [-0.17, 0.17]:
		box(Vector3(0.022, 0.09, 0.10), Vector3(side, 1.155, 0.05), "moby_beam_loose")
	rounded(Vector3(0.085, 0.032, 0.055), 0.012, Vector3(-0.15, 1.238, 0.075), "#b7ae8a r0.4") # Soap
	var sheath := MobyInnParts.add(self, "sheath", Vector3(0.18, 1.232, 0.08))
	sheath.rotation = Vector3(0, 0, PI / 2.0)
	for i: int in BLOBS:
		var a := PI + PI * (i + 0.5) / BLOBS
		var blob := part(HotelParts.shared("moby_inn_lather", func() -> Array: return [HotelParts.turned(HotelParts.lathe([Vector2(0.5, 0), Vector2(0.46, 0.2), Vector2(0.35, 0.36), Vector2(0.19, 0.46), Vector2(0, 0.5)] as Array[Vector2], 0, 0, 0, "#ece9df r1"), Vector3(90, 0, 0))]), AT + Vector3(cos(a) * 0.105, 0.012 + sin(a) * 0.100, 0.006 + 0.002 * (i % 2)))
		blob.scale = Vector3(0.052 + 0.010 * (i % 3), 0.044 + 0.012 * (i % 2), 0.018)
		blob.rotation.z = a
		_lather.append(blob)
	_blade = pivot(Vector3(0.0, 1.228, 0.09))
	var iron := MobyInnParts.add(self, "harpoon_iron", Vector3.ZERO, _blade)
	iron.scale = Vector3.ONE * 0.9
	_rest()
	_station = station("Shave", "Hold [Space]  Shave      [A] [D]  Along the jaw", Vector3(0.5, 0.56, 0.16), Vector3(0, 1.42, 0.08), AT + Vector3(0, -0.01, 0.62), AT + Vector3(0, -0.05, 0))
	_station.field_of_view = 44.0
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void:
		_rest()
		_wipe_off()
		set_process(false))
	set_process(false)
	_wipe_off()


func left() -> int:
	return _lather.reduce(func(sum: int, blob: MeshInstance3D) -> int: return sum + int(blob.visible), 0)


func _on_began() -> void:
	is_lathered = true
	_x = -0.13
	for blob: MeshInstance3D in _lather:
		blob.show()
	_blade.rotation = Vector3(0, 0, -0.9)
	sound("moby_inn_wipe", AT, -10.0, 1.3)
	Captions.say(self, "There is no razor. There is the head of a harpoon, and he has stropped it on his boot.")
	set_process(true)


func _wipe_off() -> void:
	is_lathered = false
	for blob: MeshInstance3D in _lather:
		blob.hide()


func _rest() -> void:
	_blade.position = Vector3(0.02, 1.234, 0.105)
	_blade.rotation = Vector3(PI / 2.0, 0, PI / 2.0)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_x = clampf(_x + stick.x * delta * 0.11, -0.14, 0.14)
	var inside := clampf(_x / 0.115, -1.0, 1.0)
	var y := 0.02 - sqrt(1.0 - inside * inside) * 0.105
	var pressing := _station.is_held()
	_blade.position = AT + Vector3(_x, y - 0.13, 0.020 if pressing else 0.05)
	_blade.rotation.z = -inside * 0.5
	if not pressing or not is_lathered:
		return
	for blob: MeshInstance3D in _lather:
		if blob.visible and Vector2(blob.position.x - AT.x, blob.position.y - AT.y).distance_to(Vector2(_x, y)) < 0.026:
			blob.hide()
			sound("moby_inn_scrape", AT, -12.0, randf_range(1.5, 1.8))
			if left() == 0:
				is_lathered = false
				fact("moby_inn_shave")
				Captions.say(self, "“This is using Rogers’s best cutlery with a vengeance.” Smooth as a bone.")
