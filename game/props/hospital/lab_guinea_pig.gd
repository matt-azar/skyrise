extends Prop
## Dr. Pym, who is a guinea pig, and retired. He looks round when somebody comes,
## likes having his head scratched, and knows the sound of the icebox. His hutch
## is in the prop's data.

const HOME := Vector3(0.12, 0.665, 0.02)
const PATIENCE := 7.0

var petted := 0
var leaves := 0

var _pig: Node3D
var _head: Node3D
var _leaf: MeshInstance3D
var _ears: Array[Node3D] = []
var _handle: Interactable
var _clock := 0.0
var _way := 0.3
var _goal := 0.3
var _at := HOME
var _to := HOME
var _eating := 0.0
var _happy := 0.0
var _calling := 0.0
var _next := 3.0
var _purr: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	add_to_group(&"hospital_lab_pets")
	_make_pig()
	_handle = handle("Scratch Dr. Pym behind the ears", Vector3(0.78, 0.26, 0.44), Vector3(0, 0.78, 0.0), _touch)
	_purr = loop("loop_hospital_lab_pig", HOME, -12.0, 4.0)
	Hospital.listen_to(_handle, "loop_hospital_lab_pig", "A small, fast, contented heart.")
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-0.4, 0.6, -0.25), Vector3(0.8, 0.4, 0.5))
	add_child(seen)
	seen.screen_entered.connect(func() -> void: set_process(true))
	seen.screen_exited.connect(func() -> void: set_process(false))
	set_process(false)


func capture() -> Dictionary:
	return {"petted": petted, "leaves": leaves}


func restore(state: Dictionary) -> void:
	petted = int(state.get("petted", 0))
	leaves = int(state.get("leaves", 0))


## The icebox opened, and he has views.
func hear_the_icebox() -> void:
	await get_tree().create_timer(0.5, false).timeout
	_calling = 2.4
	_to = Vector3(-0.1, HOME.y, 0.1)
	for i: int in 3:
		sound("hospital_lab_wheek", _pig.position, -6.0, randf_range(0.94, 1.08))
		await get_tree().create_timer(0.55, false).timeout


func _touch(player: Player) -> void:
	if Hands.has(self, "hospital_lab_lettuce"):
		Hands.of(player).discard()
		leaves += 1
		_eating = 6.0
		_leaf.show()
		_leaf.scale = Vector3.ONE
		sound("hospital_lab_wheek", _pig.position, -10.0, 1.15)
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.remark("Gave Dr. Pym a leaf. He is satisfied with your work.")
		return
	petted += 1
	_happy = 4.0
	_purr.play()
	if petted % 4 == 1:
		Captions.say(self, "He purrs like a very small outboard motor.", 3.5)


func _process(delta: float) -> void:
	_clock += delta
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var away := to_local(player.global_position) if player != null else Vector3(0, 0, 3)
	var near := Vector2(away.x, away.z).length() < 2.6
	_handle.prompt = "Give Dr. Pym the lettuce" if Hands.has(self, "hospital_lab_lettuce") else "Scratch Dr. Pym behind the ears"
	_next -= delta
	if _next <= 0.0 and _eating <= 0.0:
		_next = randf_range(2.5, PATIENCE)
		if near:
			_to = Vector3(clampf(away.x, -0.14, 0.2), HOME.y, 0.08)
		else:
			_to = Vector3(randf_range(-0.12, 0.22), HOME.y, randf_range(-0.08, 0.1))
			_goal = randf_range(-2.2, 2.2)
	if near or _calling > 0.0:
		_goal = atan2(away.x - _at.x, away.z - _at.z)
	var trot := _at.distance_to(_to)
	if trot > 0.008 and _eating <= 0.0:
		_goal = atan2(_to.x - _at.x, _to.z - _at.z) if not near or trot > 0.06 else _goal
		_at = _at.move_toward(_to, delta * 0.09)
	_way = lerp_angle(_way, _goal, 1.0 - exp(-4.0 * delta))
	var hop := 0.0
	if _happy > 0.0:
		_happy -= delta
		if _happy <= 0.0:
			_purr.stop()
	if _eating > 0.0:
		_eating -= delta
		var left := maxf(_eating / 6.0, 0.02)
		_leaf.scale = Vector3(left, 1, 0.4 + 0.6 * left)
		if int(_eating * 1.6) != int((_eating + delta) * 1.6):
			sound("hospital_lab_munch", _pig.position, -12.0, randf_range(0.9, 1.15))
		if _eating <= 0.0:
			_leaf.hide()
			_calling = 1.2 # He jumps for joy, as they do.
			_goal += 1.0
	if _calling > 0.0:
		_calling -= delta
		hop = absf(sin(_calling * 9.0)) * 0.022
	var step := absf(sin(_clock * 16.0)) * 0.004 if trot > 0.008 and _eating <= 0.0 else 0.0
	_pig.position = _at + Vector3(0, hop + step, 0)
	_pig.rotation.y = _way
	_pig.scale = Vector3(1.0, 1.0 + 0.012 * sin(_clock * 5.0) + (0.03 * sin(_clock * 40.0) * 0.3 if _happy > 0.0 else 0.0), 1.0)
	var chew := sin(_clock * 24.0) * (0.05 if _eating > 0.0 else 0.012)
	_head.rotation.x = chew - 0.12 * clampf(_calling, 0.0, 1.0) + 0.1 * sin(_clock * 0.7)
	for side: int in 2:
		_ears[side].rotation.x = 0.25 * maxf(sin(_clock * 0.9 + side * 2.0) - 0.8, 0.0) * 5.0 * sin(_clock * 21.0) * 0.3


func _make_pig() -> void:
	const CREAM := "#efe2c8 r0.95"
	const RUSSET := "#a8582a r0.95"
	const DARK := "#241a16 r0.9"
	const PINK := "#e0a898 r0.7"
	_pig = pivot(HOME)
	part(HospitalLab.joined([
		[Shapes.sphere(Vector3(0.105, 0.092, 0.1), Blocks.material(CREAM), 20), Vector3(0, 0.046, 0.028)],
		[Shapes.sphere(Vector3(0.118, 0.1, 0.12), Blocks.material(RUSSET), 20), Vector3(0, 0.05, -0.035)],
		[Shapes.sphere(Vector3(0.09, 0.07, 0.06), Blocks.material(DARK), 16), Vector3(0.018, 0.064, -0.072)],
		[Shapes.sphere(Vector3(0.022, 0.012, 0.03), Blocks.material(PINK), 10), Vector3(-0.032, 0.005, 0.062)],
		[Shapes.sphere(Vector3(0.022, 0.012, 0.03), Blocks.material(PINK), 10), Vector3(0.032, 0.005, 0.062)],
		[Shapes.sphere(Vector3(0.024, 0.012, 0.036), Blocks.material(PINK), 10), Vector3(-0.044, 0.005, -0.05)],
		[Shapes.sphere(Vector3(0.024, 0.012, 0.036), Blocks.material(PINK), 10), Vector3(0.044, 0.005, -0.05)],
	]), Vector3.ZERO, _pig)
	_head = pivot(Vector3(0, 0.056, 0.066), _pig)
	part(HospitalLab.joined([
		[Shapes.sphere(Vector3(0.078, 0.072, 0.088), Blocks.material(RUSSET), 20), Vector3(0, 0.004, 0.018)],
		[Shapes.sphere(Vector3(0.036, 0.07, 0.08), Blocks.material(CREAM), 16), Vector3(0, 0.006, 0.026)],
		[Shapes.sphere(Vector3(0.052, 0.044, 0.044), Blocks.material(CREAM), 16), Vector3(0, -0.008, 0.046)],
		[Shapes.sphere(Vector3(0.015, 0.01, 0.008), Blocks.material(PINK), 10), Vector3(0, 0.0, 0.068)],
		[Shapes.sphere(Vector3(0.013, 0.014, 0.013), Blocks.material("#0c0808 r0.05"), 12), Vector3(-0.033, 0.013, 0.036)],
		[Shapes.sphere(Vector3(0.013, 0.014, 0.013), Blocks.material("#0c0808 r0.05"), 12), Vector3(0.033, 0.013, 0.036)],
		[Shapes.sphere(Vector3(0.0032, 0.0032, 0.0032), Blocks.material("#ffffff r0.1 g0.8"), 6), Vector3(-0.0375, 0.0165, 0.0405)],
		[Shapes.sphere(Vector3(0.0032, 0.0032, 0.0032), Blocks.material("#ffffff r0.1 g0.8"), 6), Vector3(0.0375, 0.0165, 0.0405)],
		# A tuft that will not lie down
		[Shapes.sphere(Vector3(0.012, 0.03, 0.012), Blocks.material(CREAM), 8), HospitalLab.turned(Vector3(0.002, 0.046, 0.01), Vector3(24, 0, 10))],
		[Shapes.sphere(Vector3(0.011, 0.026, 0.011), Blocks.material(CREAM), 8), HospitalLab.turned(Vector3(-0.006, 0.043, 0.008), Vector3(10, 0, 30))],
	]), Vector3.ZERO, _head)
	for side: float in [-1.0, 1.0]:
		var ear := pivot(Vector3(side * 0.036, 0.026, 0.0), _head)
		ear.rotation.z = -side * 0.9
		part(HospitalLab.joined([
			[Shapes.sphere(Vector3(0.028, 0.026, 0.007), Blocks.material(DARK if side > 0.0 else RUSSET), 12), Vector3(0, 0.008, 0)],
			[Shapes.sphere(Vector3(0.02, 0.018, 0.004), Blocks.material(PINK), 10), Vector3(0, 0.007, 0.0028)],
		]), Vector3.ZERO, ear)
		_ears.append(ear)
	_leaf = part(HospitalLab.joined([[Shapes.sphere(Vector3(0.07, 0.006, 0.09), Blocks.material("#8cb850 r0.7"), 12), Vector3(0, 0, 0.03)]]), Vector3(0, -0.022, 0.06), _head)
	_leaf.hide()
