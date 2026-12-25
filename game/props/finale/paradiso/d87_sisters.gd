extends Prop
## The veiled women in the wall of the gallery. One of them brightens when somebody stands before
## her, and goes back into the shell when they come too near.

const NACRE := preload("res://game/props/finale/paradiso/d87_nacre.gdshader")
const ALMOND := preload("res://game/props/finale/paradiso/d87_mandorla.gdshader")
const FIGURES: Array[Array] = [ # Which, and how many degrees from south toward east.
	["d87_sister", -38.0], ["d87_sister_b", 43.0], ["d87_sister_c", 71.0], ["d87_sister_b", 99.0], ["d87_sister_c", 127.0], ["d87_sister_b", -64.0], ["d87_sister_c", -118.0], ["d87_sister_b", -143.0]]
const CLEAR := 4.2 ## From here on she brightens, and nearer than the second she goes.
const TOO_NEAR := 1.7

var bright := 0.0
var sunk := 0.0

var _her: MeshInstance3D
var _home := Vector3.ZERO
var _out := Vector3.ZERO
var _paint: ShaderMaterial
var _almond: ShaderMaterial


func _ready() -> void:
	for i: int in FIGURES.size():
		var paint := ShaderMaterial.new()
		paint.shader = NACRE
		var angle := deg_to_rad(FIGURES[i][1])
		var node := FinaleFigures.one(FIGURES[i][0], paint)
		var out := Vector3(-sin(angle), 0, -cos(angle))
		# The shell leans, so her head may be nearer to it than her feet.
		var wall := D87Scene.shell(angle, 26.0)
		var high := D87Scene.shell(angle, 27.6)
		if (high - wall).dot(out) > 0.0:
			wall = high
		node.position = Vector3(wall.x, 26.02, wall.z) + out * 0.38
		node.rotation.y = atan2(out.x, out.z)
		node.scale = Vector3.ONE * 1.12
		var foot := D87Scene.shell(angle, 26.0)
		var top := D87Scene.shell(angle, 29.3)
		var up := (top - foot).normalized()
		var side := up.cross(out).normalized()
		var plate := QuadMesh.new()
		plate.size = Vector2(2.0, 3.4)
		var behind := part(plate, (foot + top) / 2.0 + out * 0.26)
		behind.basis = Basis(side, up, side.cross(up))
		var almond := ShaderMaterial.new()
		almond.shader = ALMOND
		behind.material_override = almond
		add_child(node)
		if i == 0:
			_her = node
			_home = node.position
			_out = out
			_paint = paint
			_almond = almond


func before_her() -> Vector3:
	return _home + _out * 3.0


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var far := to_local(player.global_position).distance_to(_home)
	if far > 14.0 and bright == 0.0 and sunk == 0.0:
		return
	bright = move_toward(bright, 1.0 if far < CLEAR and far > TOO_NEAR else 0.0, delta * 0.7)
	sunk = move_toward(sunk, 1.0 if far < TOO_NEAR else 0.0, delta * (0.55 if far < TOO_NEAR else 0.3))
	_paint.set_shader_parameter(&"bright", smoothstep(0.0, 1.0, bright) * 0.5)
	_paint.set_shader_parameter(&"sunk", sunk)
	_almond.set_shader_parameter(&"bright", maxf(smoothstep(0.0, 1.0, bright), sunk))
	_her.position = _home - _out * smoothstep(0.0, 1.0, sunk) * 1.0 + Vector3.DOWN * sunk * 0.25
	_her.visible = sunk < 0.98
