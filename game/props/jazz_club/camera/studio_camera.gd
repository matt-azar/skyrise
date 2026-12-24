class_name LullCameraStudio
extends Prop
## The big studio camera on its tripod. Under the cloth the backdrop hangs upside down on
## the glass. A squeeze of the bulb takes it. There is a second bulb on a long hose by the
## seats, for people who are alone.
##
## The lens looks along -Z, and whoever works it stands at +Z.

const FIELD := 40.0
const GLASS := 0.86
const LENS := Vector3(0, 1.28, -0.42)
const AIM_DOWN := 0.085
const SHARP := 0.62 ## Where the focus is right.

@export var bulb_at := Vector3(0, 1.0, -3.0) ## The far bulb, from the prop's origin.

var focus := 0.25
var portraits := 0

var _station: PropStation
var _head: Node3D
var _over: CanvasLayer
var _glass: ShaderMaterial
var _exposure: LullCameraExposure
var _busy := false


func _ready() -> void:
	remember()
	_tripod()
	_head = pivot(Vector3(0, 1.28, 0))
	_camera(_head)
	var hose := pivot(Vector3.ZERO)
	_bulb(hose, Vector3(0.25, 1.02, 0.12), [Vector3(0.05, 1.2, -0.3), Vector3(0.2, 1.05, -0.2), Vector3(0.25, 0.9, 0.0), Vector3(0.25, 1.0, 0.12)])
	LullCameraKit.merge(hose)
	var far := pivot(bulb_at)
	cylinder(0.11, 0.025, Vector3(0, 0.0125 - bulb_at.y, 0), "#1b1a1d r0.45", far)
	cylinder(0.009, bulb_at.y - 0.05, Vector3(0, -bulb_at.y / 2.0, 0), LullCameraKit.STEEL, far)
	_bulb(far, Vector3(0, 0, 0), [Vector3(0, -0.02, 0), Vector3(0.03, -0.3, 0.02), Vector3(0.05, 0.02 - bulb_at.y, 0.1)])
	LullCameraKit.merge(far)
	handle("Squeeze the bulb", Vector3(0.18, 0.26, 0.18), bulb_at, func(by: Player) -> void: shoot(by))
	_station = station("Look under the cloth", "[A] [D]  Scene      [W] [S]  Focus      [Space]  Squeeze the bulb", Vector3(0.44, 0.5, 0.42), Vector3(0, 1.32, 0.22), LENS, LENS + Vector3(0, -AIM_DOWN, -1))
	_station.field_of_view = FIELD
	_station.pressed.connect(_on_key)
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_exposure = LullCameraExposure.new()
	add_child(_exposure)


func _tripod() -> void:
	var legs := pivot(Vector3.ZERO)
	LullCameraKit.add(legs, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.1, 0.012), Vector2(0.1, 0.03), Vector2(0.05, 0.05), Vector2(0.045, 0.1), Vector2(0.12, 0.115), Vector2(0.12, 0.13), Vector2(0, 0.13)]), Blocks.material(LullCameraKit.CHERRY)), Vector3(0, 0.96, 0))
	for i: int in 3:
		var a := TAU * i / 3.0
		var way := Vector3(sin(a), 0, cos(a))
		var across := way.cross(Vector3.UP) * 0.022
		for side: float in [-1.0, 1.0]:
			LullCameraKit.rod(legs, [way * 0.07 + across * side + Vector3.UP * 0.98, way * 0.27 + across * side + Vector3.UP * 0.42], 0.0105, LullCameraKit.OAK, 6)
		LullCameraKit.rod(legs, [way * 0.2 + Vector3.UP * 0.6, way * 0.4 + Vector3.UP * 0.05], 0.013, LullCameraKit.OAK, 6)
		for y: float in [0.58, 0.44]:
			LullCameraKit.block(legs, Vector3(0.062, 0.022, 0.034), way * lerpf(0.4, 0.07, (y - 0.05) / 0.93) + Vector3.UP * y, "#b8924e r0.32 m0.9", 0.004).rotation.y = a
		LullCameraKit.rod(legs, [way * 0.24 + Vector3.UP * 0.5, Vector3.UP * 0.4], 0.004, "#b8924e r0.32 m0.9")
		LullCameraKit.add(legs, Blocks.cylinder_mesh(Vector3(0.05, 0.018, 0.05), "#1b1a1d r0.6"), way * 0.4 + Vector3.UP * 0.027, Vector3(0, a, PI / 2.0))
	LullCameraKit.merge(legs)
	Blocks.add_shape(self, "Tripod", Vector3(0.44, 1.5, 0.44), Vector3(0, 0.75, 0))


func _camera(home: Node3D) -> void:
	const RAIL := "#b8924e r0.32 m0.9"
	LullCameraKit.block(home, Vector3(0.24, 0.03, 0.66), Vector3(0, -0.175, -0.08), LullCameraKit.CHERRY, 0.006)
	for x: float in [-1.0, 1.0]:
		LullCameraKit.block(home, Vector3(0.012, 0.01, 0.62), Vector3(x * 0.09, -0.155, -0.08), RAIL, 0.002)
		LullCameraKit.rod(home, [Vector3(x * 0.19, -0.16, 0.12), Vector3(x * 0.19, 0.12, 0.12)], 0.006, RAIL)
		LullCameraKit.rod(home, [Vector3(x * 0.15, -0.16, -0.36), Vector3(x * 0.15, 0.1, -0.36)], 0.006, RAIL)
		LullCameraKit.add(home, Blocks.cylinder_mesh(Vector3(0.04, 0.016, 0.04), RAIL), Vector3(x * 0.135, -0.17, 0.1), Vector3(0, 0, PI / 2.0))
	for frame: Array in [[0.36, 0.34, 0.035, 0.13], [0.27, 0.27, 0.026, -0.36]]: # Back and front standards.
		var w: float = frame[0]
		var h: float = frame[1]
		for s: float in [-1.0, 1.0]:
			LullCameraKit.block(home, Vector3(w, 0.03, frame[2]), Vector3(0, s * (h - 0.03) / 2.0, frame[3]), LullCameraKit.CHERRY, 0.004)
			LullCameraKit.block(home, Vector3(0.03, h, frame[2]), Vector3(s * (w - 0.03) / 2.0, 0, frame[3]), LullCameraKit.CHERRY, 0.004)
	LullCameraKit.bellows(home, 0.11, -0.35, Vector2(0.31, 0.29), Vector2(0.21, 0.21), 0.0, 14, "#3a1a16 r0.7")
	LullCameraKit.block(home, Vector3(0.22, 0.22, 0.012), Vector3(0, 0, -0.375), LullCameraKit.OAK, 0.003)
	LullCameraKit.turned(home, [Vector2(0, 0), Vector2(0.062, 0), Vector2(0.062, 0.01), Vector2(0.05, 0.014), Vector2(0.05, 0.07), Vector2(0.056, 0.074), Vector2(0.056, 0.092), Vector2(0.05, 0.094), Vector2(0.04, 0.078)], Vector3(0, 0, -0.38), RAIL, 28)
	LullCameraKit.turned(home, [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.025, 0.007), Vector2(0, 0.01)], Vector3(0, 0, -0.455), "#1c2540 r0.04 m0.7", 24)
	LullCameraKit.block(home, Vector3(0.3, 0.28, 0.006), Vector3(0, 0, 0.142), "#8f9a96 r0.35", 0.001)
	# The cloth, thrown back over the top.
	const CLOTH := "#141318 r0.95"
	var fold := PackedVector2Array([Vector2(-0.24, 0.185), Vector2(0.05, 0.205), Vector2(0.17, 0.198), Vector2(0.225, 0.15), Vector2(0.25, 0.04), Vector2(0.285, -0.24), Vector2(0.27, -0.24), Vector2(0.236, 0.04), Vector2(0.212, 0.14), Vector2(0.165, 0.186), Vector2(0.05, 0.192), Vector2(-0.24, 0.172)])
	LullCameraKit.add(home, Shapes.prism(fold, 0.42, Blocks.material(CLOTH)), Vector3.ZERO, Vector3(0, -PI / 2.0, 0))
	# It hangs down the sides in folds of different lengths.
	for x: float in [-1.0, 1.0]:
		for i: int in 9:
			var z := -0.2 + i * 0.054
			var long := 0.24 + 0.1 * sin(i * 1.3 + x) + i * 0.018
			LullCameraKit.rod(home, [Vector3(x * 0.196, 0.178, z), Vector3(x * 0.216, 0.12, z), Vector3(x * (0.222 + 0.008 * sin(i * 2.1)), 0.18 - long, z + 0.012 * sin(i * 1.9))], 0.03, CLOTH, 8)
	for i: int in 7: # And down the back.
		LullCameraKit.rod(home, [Vector3((i - 3) * 0.062, 0.12, 0.218), Vector3((i - 3) * 0.064, 0.0, 0.246), Vector3((i - 3) * 0.068, -0.2 - 0.05 * sin(i * 1.7), 0.268)], 0.031, CLOTH, 8)
	LullCameraKit.words(home, "No. 8 Portrait", 0.016, Vector3(0, -0.12, -0.3745), Color("#e6c98a"), "script", Vector3(0, PI, 0))
	LullCameraKit.merge(home)


func _bulb(home: Node3D, at: Vector3, path: Array[Vector3]) -> void:
	LullCameraKit.rod(home, path, 0.005, "#5a2018 r0.7", 6)
	LullCameraKit.add(home, Shapes.sphere(Vector3(0.056, 0.082, 0.056), Blocks.material("#8a2a20 r0.55"), 18), at)


func capture() -> Variant:
	return {"focus": focus, "portraits": portraits}


func restore(state: Variant) -> void:
	focus = float((state as Dictionary).get("focus", focus))
	portraits = int((state as Dictionary).get("portraits", 0))


func blur() -> float:
	return clampf((absf(focus - SHARP) - 0.03) * 2.6, 0.0, 1.0)


func _begin() -> void:
	_head.hide()
	_over = CanvasLayer.new()
	_over.layer = 0
	var pane := ColorRect.new()
	pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/jazz_club/camera/ground_glass.gdshader")
	_glass.set_shader_parameter(&"tall", GLASS)
	_glass.set_shader_parameter(&"blur", blur())
	_glass.set_shader_parameter(&"open", 0.0)
	pane.material = _glass
	_over.add_child(pane)
	add_child(_over)
	sound("tv_attic_curtain", _head.position, -12.0, 1.3)
	create_tween().tween_method(func(t: float) -> void: _glass.set_shader_parameter(&"open", t), 0.0, 1.0, 0.8)


func _finish() -> void:
	_head.show()
	if _over != null:
		_over.queue_free()
		_over = null


func _on_key(event: InputEvent) -> void:
	var drop := LullCameraBackdrop.of(self)
	if event.is_action_pressed(&"right") and drop != null:
		drop.next()
	elif event.is_action_pressed(&"left") and drop != null:
		drop.next(-1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		shoot(_station.player)


func _process(delta: float) -> void:
	if not _station.in_use() or _glass == null:
		return
	var turn := _station.stick().y
	if turn != 0.0:
		focus = clampf(focus - turn * delta * 0.35, 0.0, 1.0)
		_glass.set_shader_parameter(&"blur", blur())


## Takes the picture, from under the cloth or from the seats.
func shoot(by: Player) -> void:
	var album := LullCameraAlbum.of(self)
	if _busy or album == null:
		return
	if album.left_in_bag() <= 0:
		sound("click", LENS, -10.0)
		Captions.say(self, "No plates left. The tank is in the darkroom.")
		return
	_busy = true
	var remote := not _station.in_use()
	sound("jazz_camera_bulb", bulb_at if remote else LENS, -6.0)
	if remote: # A moment to hold still.
		sound("jazz_camera_wheels", LENS, -8.0)
		await get_tree().create_timer(1.6, false).timeout
	if not is_inside_tree() or not is_instance_valid(by):
		_busy = false
		return
	var eye := global_transform * Transform3D(Basis.looking_at(Vector3(0, -AIM_DOWN, -1)), LENS + Vector3(0, 0, -0.1))
	var field := rad_to_deg(2.0 * atan(tan(deg_to_rad(FIELD / 2.0)) * GLASS))
	var people := sitters(by)
	portraits += 1
	sound("jazz_camera_pop", LENS, -4.0)
	var hands := Hands.of(by)
	hands.hide()
	_head.hide()
	var picture := await _exposure.take(eye, field, people, 0.4)
	_busy = false
	if not is_inside_tree() or not is_instance_valid(by):
		return
	hands.show()
	if not _station.in_use():
		_head.show()
	var soft := blur()
	if soft > 0.05: # Out of focus on the glass is out of focus on the plate.
		var small := Vector2i(Vector2(LullCameraAlbum.SIZE) / (1.0 + soft * 14.0))
		picture.resize(small.x, small.y, Image.INTERPOLATE_BILINEAR)
		picture.resize(LullCameraAlbum.SIZE.x, LullCameraAlbum.SIZE.y, Image.INTERPOLATE_CUBIC)
	album.add_plate(picture, "Portrait")
	Lull.mark(self, "picture")
	fact("jazz_camera_portrait")
	Captions.say(self, "Out of focus, but it is yours." if soft > 0.3 else "Got it." if remote or album.left_in_bag() > 0 else "That was the last plate.")


## Who is in front of the camera. Whoever sat down by themselves may not have been alone.
func sitters(by: Player) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var moon := _seat("CameraMoon")
	var stool := _seat("CameraStool")
	var mine := by.seat if by != null and by.seat != null and by.seat in [moon, stool] else null
	if mine != null:
		found.append(_somebody(mine.global_transform, "sit_back" if mine == stool else "sit_lean", 0.31, 0.4))
	if portraits == 0:
		return found
	var free := moon if mine != moon else stool
	if mine == null:
		var on_moon := portraits % 3 != 2
		var chosen := moon if on_moon else stool
		if chosen != null:
			found.append(_somebody(chosen.global_transform, "sit_turned" if on_moon else "sit_lean", 0.11 + 0.13 * (portraits % 4), 0.9))
	if (portraits >= 3 or mine != null) and free != null: # And somebody behind them.
		var behind := free.global_transform
		var drop := LullCameraBackdrop.of(self)
		if drop != null:
			behind = drop.global_transform * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.62, 0, 0.42))
		found.append(_somebody(behind, "stand_light" if portraits % 2 == 0 else "stand_man", 0.72, -0.9))
	return found


func _somebody(at: Transform3D, who: String, number: float, turned: float) -> Dictionary:
	return {"at": at.orthonormalized(), "who": who, "seed": number, "turned": turned}


func _seat(id: String) -> Seat:
	var prop := get_parent().get_node_or_null(id)
	return prop.get_node_or_null(^"Seat1") as Seat if prop != null else null
