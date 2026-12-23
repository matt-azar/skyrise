extends Prop
## A steel records cart on casters, with ledgers, folders and a box. Pushing it
## rolls it the way the player looks, until something is in the way.

const OLIVE := "#5f6a58 r0.45"
const STEEL := "#8d8f88 r0.35 m0.8"
const SIZE := Vector3(0.94, 0.98, 0.46)

## The file box on top. Empty for none.
@export var code := ""

var _roll: AudioStreamPlayer3D
var _speed := 0.0
var _way := Vector3.ZERO


func _ready() -> void:
	remember()
	Blocks.add_shape(self, "Shape", Vector3(SIZE.x, 0.9, SIZE.z), Vector3(0, 0.47, 0))
	for y: float in [0.18, 0.62]:
		rounded(Vector3(0.88, 0.022, 0.44), 0.006, Vector3(0, y, 0), OLIVE)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.88, 0.035, 0.006), Vector3(0, y + 0.022, side * 0.219), OLIVE)
	for x: float in [-1.0, 1.0]:
		var bar: Array[Vector3] = [Vector3(x * 0.445, 0.12, -0.2), Vector3(x * 0.445, 0.9, -0.2), Vector3(x * 0.452, 0.945, -0.185),
				Vector3(x * 0.455, 0.955, -0.15), Vector3(x * 0.455, 0.955, 0.15), Vector3(x * 0.452, 0.945, 0.185), Vector3(x * 0.445, 0.9, 0.2), Vector3(x * 0.445, 0.12, 0.2)]
		tube(bar, 0.012, STEEL)
		for z: float in [-1.0, 1.0]:
			var wheel := cylinder(0.05, 0.024, Vector3(x * 0.4, 0.05, z * 0.17), "#23211f r0.7")
			wheel.rotation.z = PI / 2.0
			box(Vector3(0.036, 0.06, 0.03), Vector3(x * 0.4, 0.1, z * 0.17), STEEL)
			cylinder(0.012, 0.05, Vector3(x * 0.4, 0.145, z * 0.17), STEEL)
	Office80Goods.join(self)
	var goods := Office80Goods.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name + code)
	var x := -0.42
	while x < 0.38: # Below, two rows of ledgers back to back.
		var thick := dice.randf_range(0.036, 0.054)
		for back: int in 2:
			var turn := Transform3D(Basis(Vector3.UP, PI * back), Vector3.ZERO)
			goods.ledger(turn * Transform3D(Basis.IDENTITY, Vector3((x + thick / 2.0) * (1 - 2 * back), 0.192, 0.21)), Vector3(thick, dice.randf_range(0.29, 0.35), 0.2), dice.randi() % 16)
		x += thick + 0.002
	for i: int in 3:
		goods.ledger_flat(Transform3D(Basis(Vector3.UP, dice.randf_range(-0.2, 0.2)), Vector3(0.24, 0.632 + i * 0.045, 0.0)), dice.randi() % 12)
	goods.block(Transform3D(Basis(Vector3.UP, 0.06), Vector3(-0.27, 0.632, 0.18)), Vector3(0.29, 0.11, 0.33), Rect2(516, 1540, 504, 200), Office80Goods.CARD, Color("cdb27c"))
	part(goods.commit(), Vector3.ZERO)
	handle("Open a ledger", Vector3(0.32, 0.17, 0.26), Vector3(0.24, 0.71, 0.0), func(player: Player) -> void:
		var held := Office80Sheets.hold(Office80Records.ledger_sheet(name + code))
		Hands.of(player).take(held)
		held.on_use.call(player))
	if not code.is_empty():
		var file := Office80FileBox.new()
		file.code = code
		add_child(file)
		file.collision_layer = 0
		file.position = Vector3(-0.27, 0.745, 0.01)
	handle("Push the cart", SIZE + Vector3(0.06, -0.02, 0.04), Vector3(0, 0.47, 0), push)
	_roll = loop("loop_office80_carriage_roll", Vector3(0, 0.05, 0), -12.0)
	_roll.pitch_scale = 1.6
	set_physics_process(false)


func capture() -> Variant:
	return [position.x, position.z]


func restore(state: Variant) -> void:
	position.x = state[0]
	position.z = state[1]


func push(player: Player) -> void:
	_way = Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	_speed = 1.5
	_roll.play()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_speed -= delta * 1.3
	# Lifted a little, so the floor itself is not in the way.
	var from := global_transform.translated(Vector3.UP * 0.03)
	var hit := test_move(from, _way * (_speed * delta + 0.02))
	if _speed <= 0.0 or hit:
		if hit and _speed > 0.4:
			sound("office80_carriage_stop", Vector3(0, 0.4, 0), -16.0, 1.6)
		_speed = 0.0
		_roll.stop()
		set_physics_process(false)
		return
	global_position += _way * _speed * delta
