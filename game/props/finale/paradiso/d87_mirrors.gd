extends Prop
## The experiment of canto 2: three mirrors, one of them farther off, and a light behind whoever looks.
## The far one shows the light smaller and just as bright. The prop stands at the visitor's place and
## faces +Z, where the mirrors are.

const MIRROR := preload("res://game/props/finale/paradiso/d87_mirror.gdshader")
const LAMP := Vector3(0, 2.12, -1.35)
const EYE := Vector3(0, 1.67, 0)
const STANDS: Array[Vector3] = [Vector3(-0.95, 1.6, 2.2), Vector3(0.95, 1.6, 2.2), Vector3(0, 1.78, 4.0)] ## The shell is 4.6 m away, and the last one needs room to turn.
const ASIDE: Array[float] = [0.0, 38.0, -52.0] ## How far each is turned away at first, in degrees.
const WIDE := 0.36

var turned: Array[bool] = [true, false, false]
var lit := true

var _heads: Array[Node3D] = []
var _glass: Array[ShaderMaterial] = []
var _light: FinaleSouls
var _shine := 1.0
var _switch: Interactable


func _ready() -> void:
	remember()
	var gilt := _gilt()
	for i: int in STANDS.size():
		_stand(Vector3(STANDS[i].x, 0, STANDS[i].z), STANDS[i].y - WIDE - 0.05, gilt)
		var head := pivot(STANDS[i])
		_heads.append(head)
		var frame := TorusMesh.new()
		frame.inner_radius = WIDE - 0.012
		frame.outer_radius = WIDE + 0.045
		frame.rings = 64
		frame.ring_segments = 14
		var hoop := part(frame, Vector3.ZERO, head)
		hoop.rotation.x = PI / 2.0
		hoop.material_override = gilt
		for bead: int in 24:
			var a := TAU * bead / 24.0
			var dot_ := part(_ball(0.014), Vector3(cos(a), sin(a), 0) * (WIDE + 0.055), head)
			dot_.material_override = gilt
		var back := CylinderMesh.new()
		back.top_radius = WIDE
		back.bottom_radius = WIDE * 0.9
		back.height = 0.04
		back.radial_segments = 48
		var plate := part(back, Vector3(0, 0, -0.022), head)
		plate.rotation.x = PI / 2.0
		plate.material_override = gilt
		var face := MeshInstance3D.new()
		face.mesh = _disk(WIDE)
		face.position.z = 0.006
		var glass := ShaderMaterial.new()
		glass.shader = MIRROR
		face.material_override = glass
		head.add_child(face)
		_glass.append(glass)
		handle("Turn the mirror", Vector3(0.95, 1.0, 0.5), STANDS[i], func(_player: Player) -> void: turn(i))
		_aim(i, 1.0 if turned[i] else 0.0)
	_stand(Vector3(LAMP.x, 0, LAMP.z), LAMP.y - 0.16, gilt)
	var bowl := part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.16), Vector2(0.05, -0.15), Vector2(0.12, -0.1), Vector2(0.15, -0.04), Vector2(0.155, -0.035), Vector2(0.145, -0.035), Vector2(0.1, -0.09), Vector2(0.0, -0.12)]), gilt), LAMP)
	bowl.material_override = gilt
	_light = FinaleSouls.one(LAMP, Color("#ffd595"), 0.55)
	_light.value(&"drift", 0.0)
	_light.value(&"shown", 1.0)
	add_child(_light)
	_switch = handle("Put out the lamp", Vector3(0.5, 0.7, 0.5), LAMP + Vector3(0, -0.1, 0), func(_player: Player) -> void: light())
	set_process(false)
	for glass: ShaderMaterial in _glass:
		glass.set_shader_parameter(&"lamp", to_global(LAMP))
	_show_light()


func turn(i: int) -> void:
	turned[i] = not turned[i]
	sound("d87_mirror", STANDS[i], -10.0)
	create_tween().tween_method(func(share: float) -> void: _aim(i, share), 0.0 if turned[i] else 1.0, 1.0 if turned[i] else 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	_look_whether_it_is_done()


func light() -> void:
	lit = not lit
	sound("d87_bead", LAMP, -10.0, 0.75 if lit else 0.5)
	set_process(true)
	_look_whether_it_is_done()


func is_done() -> bool:
	return lit and turned.all(func(one: bool) -> bool: return one)


func capture() -> Dictionary:
	return {"turned": turned, "lit": lit}


func restore(state: Dictionary) -> void:
	lit = state.get("lit", true)
	var were: Array = state.get("turned", turned)
	for i: int in mini(were.size(), turned.size()):
		turned[i] = were[i]
		_aim(i, 1.0 if turned[i] else 0.0)
	_shine = 1.0 if lit else 0.0
	_show_light()


func _process(delta: float) -> void:
	_shine = move_toward(_shine, 1.0 if lit else 0.0, delta * 1.2)
	_show_light()
	if _shine == (1.0 if lit else 0.0):
		set_process(false)


func _show_light() -> void:
	_light.value(&"shown", _shine)
	_switch.prompt = "Put out the lamp" if lit else "Light the lamp"
	for glass: ShaderMaterial in _glass:
		glass.set_shader_parameter(&"lit", _shine)


func _look_whether_it_is_done() -> void:
	if not is_done():
		return
	for i: int in 3:
		get_tree().create_timer(1.5 + i * 0.35).timeout.connect(func() -> void:
			if is_inside_tree():
				sound("d87_bead", STANDS[i], -9.0, [0.5, 0.749, 1.0][i]))


## A mirror shows the lamp to the visitor when it faces halfway between the two.
func _aim(i: int, share: float) -> void:
	var at := STANDS[i]
	var way := ((EYE - at).normalized() + (LAMP - at).normalized()).normalized()
	way = way.rotated(Vector3.UP, deg_to_rad((ASIDE[i] if ASIDE[i] != 0.0 else 40.0) * (1.0 - share)))
	_heads[i].basis = Basis.looking_at(-way, Vector3.UP)


func _stand(at: Vector3, tall: float, gilt: Material) -> void:
	var outline := PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.19, 0.03), Vector2(0.12, 0.06), Vector2(0.05, 0.1), Vector2(0.028, 0.18), Vector2(0.024, tall * 0.45), Vector2(0.05, tall * 0.5),
		Vector2(0.024, tall * 0.55), Vector2(0.018, tall - 0.1), Vector2(0.04, tall - 0.05), Vector2(0.018, tall), Vector2(0.0, tall)])
	var post := part(Shapes.lathe(outline, gilt), at)
	post.material_override = gilt
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.16
	shape.height = tall + 0.5
	solid.shape = shape
	solid.position = at + Vector3.UP * (tall + 0.5) / 2.0
	add_child(solid)


func _ball(r: float) -> Mesh:
	var made := SphereMesh.new()
	made.radius = r
	made.height = r * 2.0
	made.radial_segments = 10
	made.rings = 6
	return made


func _disk(r: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 64:
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * (i + 1) / 64.0), Vector2.from_angle(TAU * i / 64.0)] as Array[Vector2]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(corner * 0.5 + Vector2(0.5, 0.5))
			tool.add_vertex(Vector3(corner.x, corner.y, 0) * r)
	return tool.commit()


func _gilt() -> ShaderMaterial:
	var made := FinaleFigures.stone(Color("#d9902f"), 0.35, 0.6, 0.0)
	made.set_shader_parameter(&"shine", 0.9)
	return made
