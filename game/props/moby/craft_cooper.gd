class_name MobyCraftCooper
extends Prop
## The cooper's block. Stand the staves in a hoop, draw them in over a fire, and drive the
## hoops down all around. Finished casks go to the wall, where they can be thumped.

enum Step { STAVES, DRAW, HOOPS, HEAD }

const STAVES := 18
const FOOT := 0.12
const TALL := 0.86
const HOOPS: Array[float] = [0.05, 0.22, 0.76, 0.94] ## Where each belongs, from foot to head.
const BLOWS := 4 ## For each hoop.
const ROOM := 5
const TELL: Dictionary[int, String] = {
	Step.STAVES: "Hold [Space]  Stand the staves in the hoop      [Esc]  Step away",
	Step.DRAW: "Hold [Space]  Draw the foot in with the rope      [Esc]  Step away",
	Step.HOOPS: "[Space]  Drive the hoops, all around      [Esc]  Step away",
	Step.HEAD: "[Space]  Knock in the head      [Esc]  Step away",
}

var step := Step.STAVES
var staves := 5
var drawn := 0.0
var blows := 0
var casks := 1

var _station: PropStation
var _cask: Node3D
var _paint: ShaderMaterial
var _top_hoop: MeshInstance3D
var _hoops: Array[MeshInstance3D] = []
var _rope: MeshInstance3D
var _lid: MeshInstance3D
var _fire: Array[ShaderMaterial] = []
var _fire_parts: Array[Node3D] = []
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _row: Array[MeshInstance3D] = []
var _shapes: Array[CollisionShape3D] = []
var _thumps: Array[Interactable] = []
var _hammer: Node3D
var _wait := 0.0
var _creak := 0.0
var _turn := 0.0
var _busy := false


func _ready() -> void:
	remember()
	Blocks.add_shape(self, "RaisedShape", Vector3(0.6, 1.0, 0.6), Vector3(0, 0.5, 0))
	_cask = pivot(Vector3(0, FOOT, 0))
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/moby/craft_staves.gdshader")
	_paint.set_shader_parameter(&"wood", load("res://art/textures/moby_deck/color.jpg"))
	var body := part(_stave_mesh(), Vector3.ZERO, _cask)
	body.material_override = _paint
	_top_hoop = part(_hoop(0.268), Vector3(0, HOOPS[3] * TALL, 0), _cask)
	for i: int in 3:
		var hoop := part(_hoop(_radius(HOOPS[i]) + 0.004), Vector3.ZERO, _cask)
		_hoops.append(hoop)
	_rope = part(Shapes.tube(_coils(), 0.009, Blocks.material(MobyCraft.ROPE), 6), Vector3(0, 0.1, 0), _cask)
	_lid = part(Blocks.cylinder_mesh(Vector3(0.48, 0.02, 0.48), "moby_deck_loose"), Vector3(0, TALL - 0.03, 0), _cask)
	var cresset := BowlingAssembly.new()
	cresset.cylinder(0.1, 0.012, Vector3(0, FOOT + 0.02, 0), MobyCraft.IRON, Vector3.ZERO, 14)
	for i: int in 8:
		cresset.cylinder(0.005, 0.18, Vector3(sin(TAU * i / 8.0) * 0.1, FOOT + 0.1, cos(TAU * i / 8.0) * 0.1), MobyCraft.IRON, Vector3.ZERO, 5)
	_fire_parts.append(part(cresset.build(), Vector3.ZERO))
	_fire = HotelFlames.lay(self, Vector3(0, FOOT + 0.06, 0), Vector2(0.3, 0.5))
	for i: int in 3:
		var sheet := get_node("Flames%d" % i) as Node3D
		sheet.rotation.y = PI / 3.0 * i
		sheet.position.z = 0.0
		_fire_parts.append(sheet)
	_light = lamp(Vector3(0, 1.1, 0), MobyCraft.FIRE_LIGHT, 0.9, 4.0)
	_crackle = loop("loop_moby_craft_fire", Vector3(0, 0.3, 0), -14.0, 9.0)
	_hammer = pivot(Vector3(0.62, 0.02, 0.25))
	var mallet := BowlingAssembly.new()
	mallet.cylinder(0.013, 0.3, Vector3(0, 0.03, 0), MobyCraft.PINE, Vector3(0, 0, 90), 8)
	mallet.box(Vector3(0.05, 0.05, 0.11), Vector3(-0.16, 0.03, 0), MobyCraft.IRON)
	part(mallet.build(), Vector3.ZERO, _hammer)
	var whole := cask_mesh()
	for i: int in ROOM:
		var at := Vector3(-0.98 + 0.68 * i, 0, -1.42) if i < 3 else Vector3(-0.64 + 0.68 * (i - 3), 0.865, -1.42)
		var made := part(whole, at)
		made.rotation.y = i * 1.3
		_row.append(made)
		Blocks.add_shape(self, "Row%d" % i, Vector3(0.56, TALL, 0.56), at + Vector3(0, TALL / 2.0, 0))
		_shapes.append(get_node("Row%d" % i) as CollisionShape3D)
		_thumps.append(handle("Thump the cask", Vector3(0.62, TALL, 0.62), at + Vector3(0, TALL / 2.0, 0), func(_player: Player) -> void:
			sound("moby_craft_thump", at + Vector3(0, 0.5, 0.3), -2.0, [1.0, 1.12, 1.26, 1.5, 1.68][i])))
	_station = station("Raise a cask", "", Vector3(0.75, 0.9, 0.75), Vector3(0, 0.6, 0), Vector3(0, 1.62, 1.35), Vector3(0, 0.55, 0))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void: _station.say_hint(TELL[step]))
	_station.pressed.connect(_on_pressed)
	MobyCraft.only_near(self, 14.0, func(_near: bool) -> void: _show())
	_show()


static func _radius(up: float) -> float:
	return 0.3 * (0.84 + 0.16 * sin(PI * up))


static func _hoop(radius: float) -> Mesh:
	return Shapes.lathe(PackedVector2Array([Vector2(radius - 0.002, 0), Vector2(radius + 0.002, 0), Vector2(radius + 0.002, 0.042), Vector2(radius - 0.002, 0.042)]), Blocks.material(MobyCraft.IRON), 28)


static func _coils() -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 41:
		path.append(Vector3(sin(TAU * i / 20.0), 0.022 * i / 20.0, cos(TAU * i / 20.0)) * Vector3(0.29, 1, 0.29))
	return path


## Strips for the shader to bend. The stave's number and its inner side are in the color.
static func _stave_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for which: int in STAVES:
		for side: int in 2:
			for i: int in 10:
				for corner: Vector2i in ([Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)] if side == 0 else [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]):
					tool.set_color(Color8(which, 255 * side, 0))
					tool.set_uv(Vector2(corner.x - 0.5, (i + corner.y) / 10.0))
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Vector3(0.01 * corner.x, 0.01 * (i + corner.y), 0.01 * side))
	var made := tool.commit()
	made.custom_aabb = AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, TALL, 0.9))
	return made


static func cask_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var outline: Array[Vector2] = [Vector2(0, 0.03), Vector2(0.235, 0.03), Vector2(0.24, 0)]
	for i: int in 9:
		outline.append(Vector2(_radius(i / 8.0), TALL * i / 8.0))
	outline.append_array([Vector2(0.238, TALL), Vector2(0.236, TALL - 0.03), Vector2(0, TALL - 0.03)])
	made.lathe(outline, Vector3.ZERO, "moby_deck_loose", Vector3.ZERO, 22)
	for up: float in HOOPS:
		made.add(_hoop(_radius(up) + 0.004), Vector3(0, up * TALL - 0.02, 0), MobyCraft.IRON)
	made.cylinder(0.02, 0.02, Vector3(0, TALL / 2.0, 0.3), MobyCraft.PINE, Vector3(90, 0, 0), 10)
	return made.build()


func capture() -> Dictionary:
	return {"step": step, "staves": staves, "drawn": drawn, "blows": blows, "casks": casks}


func restore(state: Dictionary) -> void:
	step = clampi(int(state.get("step", 0)), 0, Step.HEAD) as Step
	staves = int(state.get("staves", staves))
	drawn = float(state.get("drawn", 0.0))
	blows = int(state.get("blows", 0))
	casks = clampi(int(state.get("casks", casks)), 0, ROOM)
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	_light.light_energy = 0.85 + 0.12 * sin(_turn * 3.0 + Time.get_ticks_msec() * 0.012)
	if not _station.in_use() or _busy or not _station.is_held():
		return
	if step == Step.STAVES and _wait <= 0.0:
		_wait = 0.3
		staves += 1
		sound("moby_craft_stave", Vector3(0, 0.5, 0), -5.0, randf_range(0.9, 1.12))
		if staves >= STAVES:
			_next("Eighteen staves, leaning on each other. Now the fire and the rope.")
		_show()
	elif step == Step.DRAW:
		drawn = minf(drawn + delta / 4.5, 1.0)
		_creak -= delta
		if _creak <= 0.0:
			_creak = 0.9
			sound("moby_craft_bend", Vector3(0, 0.3, 0), -4.0, 0.85 + 0.25 * drawn)
		if drawn >= 1.0:
			_next("It has gone where it was asked. Now the hoops.")
		_show()


func _next(line: String) -> void:
	step = (step + 1) as Step
	_station.say_hint(TELL[step])
	Captions.say(self, line, 3.5)


func _on_pressed(event: InputEvent) -> void:
	if _busy or not event.is_action_pressed(&"fire"):
		return
	if step == Step.HOOPS:
		_drive()
	elif step == Step.HEAD:
		_finish_cask()


func _drive() -> void:
	blows += 1
	_turn += TAU / 7.0
	create_tween().tween_property(_cask, "rotation:y", _turn, 0.2).set_trans(Tween.TRANS_SINE)
	var which := mini(floori((blows - 1) / float(BLOWS)), 2)
	_hammer.position = Vector3(0.08, FOOT + 0.24 + HOOPS[which] * TALL, 0.36)
	_hammer.rotation = Vector3(0, 0.6, -0.5)
	var tween := create_tween()
	tween.tween_property(_hammer, "rotation:z", 0.35, 0.07)
	tween.tween_callback(func() -> void: sound("moby_craft_rap", _hammer.position, -3.0, 0.9 + 0.06 * (blows % BLOWS) + 0.05 * which))
	tween.tween_interval(0.5)
	tween.tween_callback(func() -> void:
		if not _station.in_use() or step == Step.HEAD:
			_hammer.transform = Transform3D(Basis.IDENTITY, Vector3(0.62, 0.02, 0.25)))
	if blows >= BLOWS * 3:
		_next("Rap, rap, all round. Tight as a drum.")
	_show()


func _finish_cask() -> void:
	_busy = true
	_lid.show()
	_lid.position.y = TALL + 0.25
	var tween := create_tween()
	tween.tween_property(_lid, "position:y", TALL - 0.03, 0.18).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: sound("moby_craft_thump", Vector3(0, 0.9, 0), 0.0, 0.85))
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void: sound("moby_craft_roll", Vector3(0, 0.3, -0.5), -4.0))
	tween.tween_property(_cask, "position", Vector3(0, FOOT, -1.0), 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_busy = false
		if casks < ROOM:
			casks += 1
			Captions.say(self, "One more cask, and nothing in it but air. It is good air.", 3.5)
		else:
			Captions.say(self, "There is no more room at the wall, so it goes down to the hold.", 3.5)
		step = Step.STAVES
		staves = 0
		drawn = 0.0
		blows = 0
		_cask.position = Vector3(0, FOOT, 0)
		if _station.in_use():
			_station.say_hint(TELL[step])
		_show())


func _show() -> void:
	_paint.set_shader_parameter(&"count", float(staves))
	_paint.set_shader_parameter(&"drawn", drawn)
	_top_hoop.position.y = HOOPS[3] * TALL - 0.02
	_rope.visible = step == Step.DRAW
	_rope.scale = Vector3.ONE * lerpf(1.32, 0.98, drawn)
	_rope.scale.y = 1.0
	_lid.visible = _busy
	for i: int in 3:
		var on := step >= Step.HOOPS and blows > i * BLOWS or step == Step.HEAD
		_hoops[i].visible = on
		var tight := clampf((blows - i * BLOWS) / float(BLOWS), 0.0, 1.0)
		_hoops[i].position.y = (HOOPS[i] + 0.12 * (1.0 - tight) * (1.0 if i == 2 else -1.0) * (0.35 if i == 0 else 1.0)) * TALL - 0.02
	var burning := step == Step.DRAW
	for made: Node3D in _fire_parts:
		made.visible = burning
	_light.visible = burning
	if burning and is_processing() and not _crackle.playing:
		_crackle.play()
	elif not burning or not is_processing():
		_crackle.stop()
	for i: int in ROOM:
		_row[i].visible = i < casks
		_shapes[i].set_deferred(&"disabled", i >= casks)
		_thumps[i].enabled = i < casks
		_thumps[i].set_deferred(&"monitorable", i < casks)
