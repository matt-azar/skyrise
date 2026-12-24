class_name DinerHopSkates
extends Prop
## A bench with the carhops' roller skates behind it. June's are the first pair.

const PAIRS := 6
const SHELF := Vector3(0, 0.535, -0.19)
const STEP := 0.34
const MINE := 1 # The pair the player gets.

var roll: DinerHopRoll

var _boots: MultiMesh
var _rack: Interactable

static var _boot: Mesh


func _ready() -> void:
	_boots = MultiMesh.new()
	_boots.transform_format = MultiMesh.TRANSFORM_3D
	_boots.mesh = boot()
	_boots.instance_count = PAIRS * 2
	var node := MultiMeshInstance3D.new()
	node.multimesh = _boots
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 16.0
	add_child(node)
	for i: int in PAIRS:
		var tag := words(["JUNE", "7", "6½", "8", "5", "9"][i], 0.032, SHELF + Vector3((i - 2.5) * STEP, -0.043, 0.163), Color("f1e7d0"), "sign")
		tag.shaded = true
		tag.visibility_range_end = 6.0
	_rack = handle("Put on roller skates", Vector3(2.1, 0.42, 0.3), SHELF + Vector3(0, 0.2, 0.02), _use)
	_show()


## A white boot on four red wheels. It points at -Z and stands on y = 0.
static func boot() -> Mesh:
	if _boot != null:
		return _boot
	const LEATHER := "#efece2 r0.42"
	const SOLE := "#3a2418 r0.5"
	const METAL := "#c3c8cb r0.28 m0.9"
	const WHEEL := "#c4202b r0.35"
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.036, 0), Vector2(0.041, 0.03), Vector2(0.04, 0.075), Vector2(0.046, 0.125), Vector2(0.05, 0.15), Vector2(0.047, 0.153), Vector2(0.042, 0.13), Vector2(0.0, 0.12)], Vector3(0, 0.115, 0.055), LEATHER, Vector3.ZERO, 12)
	made.ball(Vector3(0.088, 0.085, 0.13), Vector3(0, 0.118, 0.055), LEATHER, Vector3.ZERO, 12) # Heel
	made.ball(Vector3(0.082, 0.098, 0.2), Vector3(0, 0.112, -0.015), LEATHER, Vector3.ZERO, 12) # Instep
	made.ball(Vector3(0.094, 0.07, 0.13), Vector3(0, 0.107, -0.085), LEATHER, Vector3.ZERO, 12) # Toe
	made.rounded(Vector3(0.088, 0.014, 0.265), 0.006, Vector3(0, 0.081, -0.015), SOLE)
	made.box(Vector3(0.066, 0.016, 0.05), Vector3(0, 0.09, 0.085), SOLE)
	made.box(Vector3(0.05, 0.006, 0.24), Vector3(0, 0.071, -0.015), METAL)
	for z: float in [-0.085, 0.07]:
		made.cylinder(0.006, 0.105, Vector3(0, 0.029, z), METAL, Vector3(0, 0, 90), 8)
		made.box(Vector3(0.022, 0.036, 0.03), Vector3(0, 0.05, z), METAL)
		for x: float in [-0.045, 0.045]:
			made.cylinder(0.029, 0.03, Vector3(x, 0.029, z), WHEEL, Vector3(0, 0, 90), 12)
			made.cylinder(0.011, 0.033, Vector3(x, 0.029, z), METAL, Vector3(0, 0, 90), 6)
	made.ball(Vector3(0.036, 0.036, 0.036), Vector3(0, 0.046, -0.145), WHEEL, Vector3.ZERO, 8) # Toe stop
	for i: int in 6: # Laces, from the toe up the shaft
		var at := Vector3(0, 0.158, -0.052).lerp(Vector3(0, 0.25, 0.012), i / 5.0)
		if i > 2:
			at.z -= 0.003
		made.tube([at + Vector3(-0.018, -0.005, 0.004), at + Vector3(0, 0.002, -0.001), at + Vector3(0.018, -0.005, 0.004)], 0.0026, "#c4202b r0.7", 3)
	for side: float in [-1.0, 1.0]: # The bow
		made.tube([Vector3(0, 0.262, 0.008), Vector3(side * 0.02, 0.274, -0.004), Vector3(side * 0.032, 0.262, -0.006), Vector3(side * 0.016, 0.255, 0.002)], 0.0026, "#c4202b r0.7", 3)
	_boot = made.build()
	return _boot


func _use(player: Player) -> void:
	if is_instance_valid(roll):
		roll.end()
		return
	if player.seat != null:
		player.stand()
	var feet := Node3D.new()
	for i: int in 2:
		var one := part(boot(), Vector3.ZERO, feet)
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roll = DinerHopRoll.begin("skates", player, self, feet)
	roll.ended.connect(_ended)
	sound("diner_hop_laces", SHELF, -8.0)
	fact("diner_skates")
	_tell(true)
	_show()


func _ended() -> void:
	roll = null
	sound("diner_hop_laces", SHELF, -12.0, 0.9)
	_tell(false)
	_show()


func _tell(on: bool) -> void:
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"skates", {"on": on})


func _show() -> void:
	var worn := is_instance_valid(roll)
	_rack.prompt = "Hang up the skates" if worn else "Put on roller skates"
	for i: int in PAIRS * 2:
		var pair := i / 2
		var side := (i % 2 - 0.5) * 2.0
		var at := SHELF + Vector3((pair - 2.5) * STEP + side * 0.062, 0, 0.0)
		var turn := Basis(Vector3.UP, PI + side * 0.05 + sin(pair * 2.7) * 0.05)
		_boots.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * (0.0001 if worn and pair == MINE else 1.0)), at))


func _exit_tree() -> void:
	if is_instance_valid(roll):
		roll.ended.disconnect(_ended)
		roll.end()
