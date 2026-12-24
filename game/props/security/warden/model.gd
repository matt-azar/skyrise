extends Prop
## The panopticon in small, under glass. The keys choose a cell and switch its
## light, and a whole tier can be switched in the real yard. The model turns so
## that the chosen cell is always across from the player.

const SCALE_DOWN := 0.036
const GROUND := 0.754
const TALL := 4.0 * SCALE_DOWN
const LIT := Color("ffd890")
const DARK := Color("1c2a27")
const COLD := Color("6fd8c8")
const HINT := "%s     [Arrows] Cell   [Space] Light   [Q] The real tier"

var net: SecurityNet
var lit: Array[bool] = []
## Which of the net's cells is chosen.
var at := 0

var _turning: Node3D
var _lights := MultiMesh.new()
var _station: PropStation
var _pointer: MeshInstance3D
var _angle := 0.0


func _ready() -> void:
	remember()
	net = SecurityNet.of(self)
	for cell: Dictionary in net.cells:
		lit.append(int(cell.count) > 0)
	words("THE YARD, IN SMALL", 0.026, Vector3(0, 0.725, 0.766), Color("1c1408"), "serif_bold")
	_turning = pivot(Vector3(0, GROUND, 0))
	_build()
	var glass := cylinder(0.6, 0.7, Vector3(0, GROUND + 0.35, 0), "#cfe4de r0.04 a0.1")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lathe([Vector2(0.595, 0), Vector2(0.615, 0), Vector2(0.615, 0.02), Vector2(0.595, 0.02)], Vector3(0, GROUND, 0), "hotel_brass")
	_station = station("Look into the model", "", Vector3(1.2, 0.8, 1.2), Vector3(0, GROUND + 0.32, 0), Vector3(0, 1.98, 1.02), Vector3(0, 0.98, -0.05))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_pointer.show()
		set_process(true)
		_choose(at))
	_station.finished.connect(_on_left)
	net.tier_switched.connect(func(_tier: int, _on: bool) -> void: _show())
	set_process(false)
	_choose(0)
	_turning.rotation.y = _angle
	_show()


func _build() -> void:
	var stone := "#cfd6c4 r0.7"
	var green := "#6f9a86 r0.6"
	var iron := "#20302c r0.5"
	lathe([Vector2(0, 0), Vector2(0.535, 0), Vector2(0.535, 0.004), Vector2(0, 0.004)], Vector3.ZERO, stone, _turning)
	for tier: int in range(1, 4):
		var y := tier * TALL
		lathe([Vector2(0.382, -0.008), Vector2(0.53, -0.008), Vector2(0.53, 0), Vector2(0.382, 0)], Vector3(0, y, 0), stone, _turning)
		lathe([Vector2(0.382, 0.034), Vector2(0.386, 0.034), Vector2(0.386, 0.038), Vector2(0.382, 0.038)], Vector3(0, y, 0), iron, _turning)
		box(Vector3(0.07, 0.006, 0.21), Vector3(0, y - 0.003, 0.285), iron, _turning)
	lathe([Vector2(0, 0), Vector2(0.18, 0), Vector2(0.18, TALL * 3), Vector2(0, TALL * 3)], Vector3.ZERO, green, _turning)
	for tier: int in 3:
		lathe([Vector2(0.1815, 0), Vector2(0.1815, 0.05)], Vector3(0, tier * TALL + 0.045, 0), "#ffe2a4 r0.6 g0.7", _turning)
	box(Vector3(0.115, 0.17, 0.105), Vector3(0, TALL * 3 + 0.085, 0), green, _turning)
	box(Vector3(0.045, 0.075, 0.004), Vector3(0, TALL * 3 + 0.04, 0.054), "hotel_brass", _turning)
	var ribs := MultiMesh.new()
	ribs.transform_format = MultiMesh.TRANSFORM_3D
	ribs.mesh = Blocks.box_mesh(Vector3(0.078, TALL - 0.02, 0.005), green)
	ribs.instance_count = 4 * SecurityNet.SIDES
	_lights.transform_format = MultiMesh.TRANSFORM_3D
	_lights.use_colors = true
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.012, 0.05, 0.085)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	bulb.material = glow
	_lights.mesh = bulb
	_lights.instance_count = net.cells.size()
	for i: int in ribs.instance_count:
		var turn := -TAU * (i % SecurityNet.SIDES + 0.5) / SecurityNet.SIDES
		ribs.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn), Vector3(0, i / SecurityNet.SIDES * TALL + TALL / 2.0 - 0.006, 0)) * Transform3D(Basis.IDENTITY, Vector3(0.489, 0, 0)))
	for i: int in net.cells.size():
		_lights.set_instance_transform(i, _place(i))
	for many: MultiMesh in [ribs, _lights]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_turning.add_child(node)
	_pointer = box(Vector3(0.016, 0.006, 0.1), Vector3.ZERO, "#ff7a3a r0.5 g2", _turning)
	_pointer.hide()


func _place(i: int) -> Transform3D:
	var cell := net.cells[i]
	var turn := Basis(Vector3.UP, -TAU * int(cell.side) / SecurityNet.SIDES)
	return Transform3D(turn, turn * Vector3(0.51, 0, 0) + Vector3.UP * (int(cell.tier) * TALL + 0.055))


func _index(tier: int, side: int) -> int:
	for i: int in net.cells.size():
		if int(net.cells[i].tier) == tier and int(net.cells[i].side) == side:
			return i
	return -1


func _choose(i: int) -> void:
	at = i
	var cell := net.cells[i]
	_pointer.transform = _place(i).translated(Vector3.UP * 0.038)
	_angle = TAU * int(cell.side) / SecurityNet.SIDES + PI / 2.0 # Across from the player.
	_station.say_hint(HINT % ("Cell %d   %s" % [int(cell.number), cell.title]))


func _on_pressed(event: InputEvent) -> void:
	var cell := net.cells[at]
	if event.is_action_pressed(&"fire") and _station.is_held():
		switch_light(at)
	elif event.is_action_pressed(&"extra"):
		net.switch_tier(int(cell.tier), not net.tiers_on[int(cell.tier)])
	for key: Array in [[&"left", -1], [&"right", 1]]:
		if event.is_action_pressed(key[0], true):
			var side := posmod(int(cell.side) + int(key[1]), SecurityNet.SIDES)
			if side % 12 == 0: # The passages have no cell.
				side = posmod(side + int(key[1]), SecurityNet.SIDES)
			_choose(_index(int(cell.tier), side))
			sound("click", Vector3(0, 0.8, 0.5), -20.0, 1.4)
	for key: Array in [[&"forward", 1], [&"back", -1]]:
		if event.is_action_pressed(key[0]):
			var tier := int(cell.tier) + int(key[1])
			if tier >= 0 and tier < SecurityNet.TIERS:
				_choose(_index(tier, int(cell.side)))
				sound("click", Vector3(0, 0.8, 0.5), -20.0, 1.2)


func switch_light(i: int) -> void:
	lit[i] = not lit[i]
	sound("security_gate_switch", Vector3(0, 0.9, 0.3), -14.0, 1.6)
	_show()


func _show() -> void:
	for i: int in lit.size():
		var on := net.tiers_on[int(net.cells[i].tier)]
		_lights.set_instance_color(i, (LIT if on else COLD.darkened(0.4)) if lit[i] else DARK)


## With every light out, one comes back once nobody is at the glass.
func _on_left() -> void:
	_pointer.hide()
	if not true in lit:
		await get_tree().create_timer(4.0, false).timeout
		if is_inside_tree() and not _station.in_use() and not true in lit:
			lit[50] = true
			_show()


func _process(delta: float) -> void:
	_turning.rotation.y = lerp_angle(_turning.rotation.y, _angle, 1.0 - exp(-7.0 * delta))
	if not _station.in_use() and absf(angle_difference(_turning.rotation.y, _angle)) < 0.002:
		set_process(false)


func capture() -> Dictionary:
	return {"lit": lit.duplicate(), "at": at}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("lit", [])
	for i: int in mini(was.size(), lit.size()):
		lit[i] = bool(was[i])
	_choose(clampi(int(state.get("at", 0)), 0, lit.size() - 1))
	_turning.rotation.y = _angle
	_show()
