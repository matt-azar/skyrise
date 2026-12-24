class_name CathedralCryptCandles
extends Prop
## The stand of candles at the stern of the boat. Each use lights one more. When all of them burn,
## somebody clears the stand while nobody looks.

const ROWS := 3
const EACH := 9
const FIRST := 8 # Burning when the player first comes.

var burning := FIRST

var _wax: MultiMesh
var _fire: MultiMesh
var _order: Array[int] = []


func _ready() -> void:
	remember()
	var points: Array[Vector3] = []
	_wax = MultiMesh.new()
	_wax.transform_format = MultiMesh.TRANSFORM_3D
	_wax.mesh = Blocks.cylinder_mesh(Vector3(0.024, 0.1, 0.024), "#e8dcbd r0.55")
	_wax.instance_count = ROWS * EACH
	var dice := RandomNumberGenerator.new()
	dice.seed = 1911
	for i: int in ROWS * EACH:
		_order.append(i)
	for i: int in range(_order.size() - 1, 0, -1): # People don't light them in rows.
		var j := dice.randi_range(0, i)
		var kept := _order[i]
		_order[i] = _order[j]
		_order[j] = kept
	for i: int in _order:
		var tall := dice.randf_range(0.05, 0.13)
		var foot := Vector3(-0.44 + 0.11 * (i % EACH), 0.79 + 0.13 * floorf(float(i) / EACH), 0.15 - 0.15 * floorf(float(i) / EACH))
		_wax.set_instance_transform(points.size(), Transform3D(Basis.IDENTITY.scaled(Vector3(1, tall / 0.1, 1)), foot + Vector3(0, tall / 2.0, 0)))
		points.append(foot + Vector3(0, tall + 0.002, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _wax
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 30.0
	add_child(node)
	_fire = CathedralCryptFlames.add(self, points, 1.5).multimesh
	handle("Light a candle", Vector3(1.0, 0.45, 0.45), Vector3(0, 0.98, 0), func(_player: Player) -> void: light_one())
	_show()


func light_one() -> void:
	if burning >= ROWS * EACH:
		Captions.say(self, "There isn't one left to light.")
		return
	burning += 1
	sound("cathedral_crypt_light", Vector3(0, 0.95, 0), -8.0, randf_range(0.94, 1.08))
	_show()
	var here := Cathedral.of(self)
	if burning == ROWS * EACH and here != null:
		here.when_unseen(self, Vector3(0, 0.95, 0), func() -> void:
			burning = FIRST
			_show())


func _show() -> void:
	_fire.visible_instance_count = burning


func capture() -> Variant:
	return burning


func restore(state: Variant) -> void:
	burning = clampi(int(state), 0, ROWS * EACH)
	_show()
