class_name CathedralRoofOwl
extends Prop
## A nest box with a flap, high on the wall of the transept's attic, and who lives in it.

var _flap: Node3D
var _head: Node3D
var _owl: Node3D
var _open := false
var _time := 0.0
var _want := 0.0
var _next := 1.5
var _looked := 0


func _ready() -> void:
	_owl = pivot(Vector3(0.02, 0.05, -0.02))
	part(CathedralRoof.mesh("owl"), Vector3.ZERO, _owl)
	_head = pivot(Vector3(0, 0.235, 0.005), _owl)
	part(CathedralRoof.mesh("owl_head"), Vector3.ZERO, _head)
	_flap = pivot(Vector3(0, 0.5, 0.2))
	var door := BowlingAssembly.new()
	door.box(Vector3(0.46, 0.42, 0.018), Vector3(0, -0.22, 0), "#7a5d3c r0.85")
	door.text("PLEASE KNOCK", 0.04, Vector3(0, -0.12, 0.0095), "#231c17 r0.9", "round")
	door.cylinder(0.014, 0.03, Vector3(0, -0.38, 0.02), CathedralRoof.BRASS, Vector3(90, 0, 0), 10)
	part(door.build(), Vector3.ZERO, _flap)
	handle("Knock, and look in", Vector3(0.5, 0.5, 0.12), Vector3(0, 0.28, 0.24), func(_player: Player) -> void: _knock())
	set_process(false)


func _knock() -> void:
	_open = not _open
	if _open:
		sound("cathedral_roof_knock", Vector3(0, 0.3, 0.2), -8.0)
		await get_tree().create_timer(0.45, false).timeout
	create_tween().tween_property(_flap, "rotation:x", -1.9 if _open else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	set_process(_open)
	if _open:
		_want = 0.0
		_next = 1.6
		await get_tree().create_timer(0.6, false).timeout
		sound("cathedral_roof_owl", Vector3(0, 0.3, 0), -8.0)
		_looked += 1
		Captions.say(self, ["The owl looks at you as a librarian would.", "The owl has not moved. You are fairly sure it has not moved.", "The owl shuts one eye."][mini(_looked - 1, 2)], 3.5)


func _process(delta: float) -> void:
	_time += delta
	_next -= delta
	if _next < 0.0:
		_next = randf_range(1.4, 3.5)
		_want = [0.0, 1.1, -1.2, 2.4, -0.5][randi_range(0, 4)]
	_head.rotation.y = lerp_angle(_head.rotation.y, _want, 1.0 - exp(-7.0 * delta))
	_owl.scale = Vector3(1, 1.0 + 0.008 * sin(_time * 2.0), 1.0 + 0.012 * sin(_time * 2.0))
	if not CathedralRoof.near(self, 6.0):
		_knock()
