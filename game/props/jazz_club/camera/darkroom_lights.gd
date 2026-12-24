class_name LullCameraLights
extends Prop
## The darkroom's two switches by the door, its red and white lamps, and the sign outside
## that is lit while it is dark. White light ruins whatever isn't fixed.
## The prop's origin is on the wall at the switches, facing +Z into the room.

signal changed

const GROUP := &"lull_camera_lights"
const REMARKS: Array[String] = ["That was a picture. Now it is a very clean plate.", "White light. The tray has gone black out of spite.", "Birdie painted the switch red for a reason."]

@export var red_at := Vector3(0, 1.0, 2.0)
@export var white_at := Vector3(0, 2.0, 2.0)
@export var sign_at := Vector3(0, 1.0, -0.4)

var red := true
var white := false
var is_blind_up := false

var _red_lamp: OmniLight3D
var _white_lamp: OmniLight3D
var _levers: Array[Node3D] = []
var _red_glass: MeshInstance3D
var _bulb: MeshInstance3D
var _sign: Label3D
var _sign_glow: MeshInstance3D
var _remark := 0


static func of(node: Node) -> LullCameraLights:
	return node.get_tree().get_first_node_in_group(GROUP) as LullCameraLights if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in 2:
		var x := (i - 0.5) * 0.12
		rounded(Vector3(0.09, 0.13, 0.008), 0.003, Vector3(x, 0, 0.004), "#b8924e r0.32 m0.9")
		var lever := pivot(Vector3(x, 0, 0.008))
		tube([Vector3.ZERO, Vector3(0, 0, 0.026)], 0.0045, "#8a2a20 r0.4" if i == 1 else "#0e0d10 r0.2", lever)
		ball(0.0085, Vector3(0, 0, 0.029), "#8a2a20 r0.4" if i == 1 else "#0e0d10 r0.2", lever)
		_levers.append(lever)
		words(["RED", "WHITE"][i], 0.015, Vector3(x, -0.052, 0.0095), Color("#1b1613"), "typed")
		handle(["Red light", "White light"][i], Vector3(0.11, 0.17, 0.06), Vector3(x, 0, 0.03), func(_by: Player) -> void: throw(i))
	words("NOT YET", 0.03, Vector3(0.06, 0.11, 0.004), Color("#a03028"), "hand").rotation.z = 0.06
	# The safelight: a tin lantern on the wall with a ruby glass.
	var lantern := pivot(red_at)
	rounded(Vector3(0.2, 0.26, 0.14), 0.01, Vector3.ZERO, "#1b1a1d r0.45", lantern)
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.03), Vector2(0.06, 0.035), Vector2(0.03, 0.06), Vector2(0, 0.062)], Vector3(0, 0.13, 0), "#1b1a1d r0.45", lantern)
	_red_glass = part(Blocks.box_mesh(Vector3(0.15, 0.19, 0.006), "#ffffff"), Vector3(0, -0.005, 0.071), lantern)
	_red_lamp = lamp(red_at + Vector3(0, 0, 0.25), Color("ff2412"), 1.7, 6.0)
	var hanging := pivot(white_at)
	tube([Vector3(0, 0.55, 0), Vector3(0, 0.07, 0)], 0.004, "#2a2a2e r0.8", hanging)
	lathe([Vector2(0.14, 0), Vector2(0.142, 0.002), Vector2(0.09, 0.05), Vector2(0.03, 0.075), Vector2(0.02, 0.1), Vector2(0, 0.1)], Vector3(0, 0, 0), "#2f4a3e r0.4", hanging)
	_bulb = ball(0.032, Vector3(0, 0.012, 0), "#ffffff", hanging)
	_white_lamp = lamp(white_at + Vector3(0, -0.08, 0), Color("ffe2b4"), 1.9, 6.5)
	# Outside, over the door.
	var board := pivot(sign_at)
	board.rotation.y = PI
	rounded(Vector3(0.52, 0.17, 0.1), 0.008, Vector3(0, 0, 0.05), "#1b1a1d r0.45", board)
	_sign_glow = part(Blocks.box_mesh(Vector3(0.48, 0.13, 0.004), "#ffffff"), Vector3(0, 0, 0.101), board)
	_sign = words("DARK INSIDE", 0.06, Vector3(0, 0, 0.1045), Color.BLACK, "deco", board)
	_show()


## True while paper and plates are safe.
func is_dark() -> bool:
	return not white and not is_blind_up


func throw(i: int) -> void:
	if i == 0:
		red = not red
	else:
		white = not white
	sound("switch", Vector3.ZERO, -8.0, 0.9 if i == 0 else 1.0)
	_show()
	if i == 1 and white:
		let_light_in()


func set_blind(is_up: bool, quietly := false) -> void:
	is_blind_up = is_up
	_show()
	if is_up and not quietly:
		let_light_in()


## Ruins whatever light can ruin, and says so.
func let_light_in() -> void:
	var album := LullCameraAlbum.of(self)
	var ruined := album.spoil() if album != null else 0
	for bench: Node in get_tree().get_nodes_in_group(LullCameraEnlarger.GROUP):
		if (bench as LullCameraEnlarger).spoil():
			ruined += 1
	if ruined > 0:
		Captions.say(self, REMARKS[_remark % REMARKS.size()])
		_remark += 1


func capture() -> Variant:
	return [red, white]


func restore(state: Variant) -> void:
	red = bool(state[0])
	white = bool(state[1])
	_show()


func _show() -> void:
	_levers[0].rotation.x = -0.5 if red else 0.5
	_levers[1].rotation.x = -0.5 if white else 0.5
	_red_lamp.visible = red
	_white_lamp.visible = white
	_red_glass.material_override = Blocks.material("#ff2a14 g1.6" if red else "#5a100a r0.15")
	_bulb.material_override = Blocks.material("#ffe9c4 g3" if white else "#d8d4c8 r0.2")
	var lit := is_dark()
	_sign_glow.material_override = Blocks.material("#ff4a2c g1.1" if lit else "#43181a r0.3")
	_sign.modulate = Color("#1a0604") if lit else Color("#7a4a44")
	changed.emit()
