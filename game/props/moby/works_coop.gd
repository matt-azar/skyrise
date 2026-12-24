class_name MobyWorksCoop
extends Prop
## The hen-coop. Three hens, a tin of corn, and sometimes an egg.

const HENS: Array[Vector3] = [Vector3(-0.33, 0.1, 0.0), Vector3(0.06, 0.1, -0.05), Vector3(0.38, 0.1, 0.03)]
const COLORS: Array[String] = ["#6d4326 r0.9", "#38302a r0.9", "#8a6238 r0.9"]
const NEST := Vector3(0.42, 0.115, 0.13)

var eggs := 0
var fed := 0

var _hens: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _egg: Node3D
var _egg_handle: Interactable
var _corn: MultiMeshInstance3D
var _feeding := 0.0
var _clock := 0.0
var _mutter := 4.0


func _ready() -> void:
	remember()
	for i: int in 3:
		var hen := pivot(HENS[i])
		hen.rotation.y = [0.5, -0.35, -0.9][i]
		_hens.append(hen)
		var body := MobyWorksMold.new()
		var paint := COLORS[i]
		body.ball(Vector3(0.15, 0.16, 0.23), Vector3(0, 0.12, -0.01), paint, Vector3(-14, 0, 0), 14)
		body.ball(Vector3(0.1, 0.15, 0.1), Vector3(0, 0.17, 0.07), paint, Vector3(24, 0, 0), 12)
		for side: float in [-1.0, 1.0]:
			body.ball(Vector3(0.03, 0.1, 0.17), Vector3(0.068 * side, 0.125, -0.025), paint, Vector3(-18, 0, 6 * side), 10)
			body.rod(0.005, 0.06, Vector3(0.03 * side, 0.025, 0.01), "#a0803a r0.7", Vector3.ZERO, 5)
			body.box(Vector3(0.03, 0.005, 0.045), Vector3(0.03 * side, 0.003, 0.022), "#a0803a r0.7")
		for k: int in 5:
			body.box(Vector3(0.008, 0.1, 0.045), Vector3((k - 2) * 0.012, 0.2, -0.12), paint, Vector3(-38, (k - 2) * 12.0, (k - 2) * -6.0))
		part(body.mesh(), Vector3.ZERO, hen)
		var head := pivot(Vector3(0, 0.22, 0.09), hen)
		_heads.append(head)
		var face := MobyWorksMold.new()
		face.ball(Vector3(0.055, 0.06, 0.062), Vector3(0, 0.03, 0.005), paint, Vector3.ZERO, 10)
		face.lathe([Vector2(0, 0.034), Vector2(0.011, 0), Vector2(0, 0)], Vector3(0, 0.026, 0.03), "#b08a3c r0.6", Vector3(100, 0, 0), 6)
		for k: int in 4:
			face.ball(Vector3(0.008, 0.022, 0.018), Vector3(0, 0.063 - absf(k - 1.2) * 0.004, 0.022 - k * 0.013), "#8c2a22 r0.6", Vector3.ZERO, 6)
		face.ball(Vector3(0.012, 0.024, 0.012), Vector3(0, 0.0, 0.03), "#8c2a22 r0.6", Vector3.ZERO, 6)
		for side: float in [-1.0, 1.0]:
			face.ball(Vector3.ONE * 0.009, Vector3(0.025 * side, 0.036, 0.014), "#0d0b08 r0.15", Vector3.ZERO, 6)
		part(face.mesh(), Vector3.ZERO, head)
	_egg = pivot(NEST)
	part(Shapes.sphere(Vector3(0.042, 0.042, 0.056), Blocks.material("#b98a62 r0.6"), 12), Vector3(0, 0.02, 0), _egg)
	_egg_handle = handle("Take the egg", Vector3(0.12, 0.12, 0.2), NEST + Vector3(0, 0.04, 0.12), _on_egg)
	_corn = MultiMeshInstance3D.new()
	_corn.multimesh = MultiMesh.new()
	_corn.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_corn.multimesh.mesh = Shapes.sphere(Vector3.ONE * 0.011, Blocks.material("#b98f35 r0.7"), 5)
	_corn.multimesh.instance_count = 40
	for i: int in 40:
		_corn.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf_range(-0.45, 0.45), 0.105, randf_range(0.05, 0.19))))
	_corn.visibility_range_end = 8.0
	add_child(_corn)
	_corn.hide()
	handle("Give the hens some corn", Vector3(0.9, 0.42, 0.2), Vector3(-0.08, 0.32, 0.22), func(_player: Player) -> void: feed())
	_show()


func feed() -> void:
	_feeding = 9.0
	fed += 1
	sound("moby_works_spit", Vector3(0, 0.15, 0.1), -8.0)
	sound("moby_works_hen_0", HENS[1], -2.0)
	_corn.show()
	_corn.multimesh.visible_instance_count = 40
	if fed == 1:
		Captions.say(self, "They were to be eaten off the Cape Verdes. They seem to have settled in.")
	if eggs == 0:
		_lay()


## An egg turns up a while later, once nobody is looking.
func _lay() -> void:
	await get_tree().create_timer(45.0, false).timeout
	while is_inside_tree():
		var ship := Pequod.of(self)
		if ship == null or not ship.is_watched(_egg.global_position):
			break
		await get_tree().create_timer(3.0, false).timeout
	if is_inside_tree() and eggs == 0:
		eggs = 1
		_show()


func _on_egg(player: Player) -> void:
	eggs = 0
	var egg := Held.new(&"egg", "Egg", Vector3(0.045, 0.045, 0.06))
	var look := MeshInstance3D.new()
	look.mesh = Shapes.sphere(Vector3(0.042, 0.042, 0.056), Blocks.material("#b98a62 r0.6"), 12)
	look.position.y = 0.022
	egg.add_child(look)
	egg.mass = 0.06
	Hands.of(player).take(egg)
	sound("moby_works_hen_1", HENS[2])
	_show()


func _show() -> void:
	_egg.visible = eggs > 0
	_egg_handle.enabled = eggs > 0


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_squared_to(global_position) > 50.0:
		return
	_clock += delta
	_mutter -= delta
	if _mutter < 0.0:
		_mutter = randf_range(7.0, 18.0)
		sound("moby_works_hen_%d" % (randi() % 2), HENS[randi() % 3] + Vector3.UP * 0.2, -10.0, randf_range(0.92, 1.1))
	if _feeding > 0.0:
		_feeding -= delta
		_corn.multimesh.visible_instance_count = ceili(maxf(0.0, _feeding / 9.0) * 40.0)
		if _feeding <= 0.0:
			_corn.hide()
	for i: int in 3:
		var beat := _clock * (1.0 + i * 0.13) + i * 2.1
		if _feeding > 0.0:
			_heads[i].rotation.x = 1.5 * maxf(0.0, sin(beat * 5.0))
			_heads[i].position = Vector3(0, 0.22 - 0.13 * maxf(0.0, sin(beat * 5.0)), 0.09 + 0.05 * maxf(0.0, sin(beat * 5.0)))
			_heads[i].rotation.y = 0.0
		else: # Heads go by jerks.
			_heads[i].position = Vector3(0, 0.22, 0.09)
			_heads[i].rotation.x = 0.0
			_heads[i].rotation.y = lerp_angle(_heads[i].rotation.y, 0.7 * sin(floorf(beat * 0.8) * 2.7), 1.0 - exp(-22.0 * delta))


func capture() -> Dictionary:
	return {"eggs": eggs, "fed": fed}


func restore(state: Dictionary) -> void:
	eggs = int(state.get("eggs", eggs))
	fed = int(state.get("fed", fed))
	_show()
