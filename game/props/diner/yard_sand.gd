class_name DinerYardSand
extends Prop
## The sandbox: a pail that makes towers, a shovel that finds something, and a rake
## that puts it all back.

const PLACES: Array[Vector2] = [Vector2(-0.12, -0.2), Vector2(0.14, -0.28), Vector2(0.02, 0.02), Vector2(0.3, 0.0), Vector2(-0.3, 0.06)]
const TOP := 0.17

var towers := 0
var dug := 0

var _towers: Array[MeshInstance3D] = []
var _ball: Interactable
var _pail: Node3D
var _hole: MeshInstance3D


func _ready() -> void:
	remember()
	const SAND := "#bda57c r1"
	for place: Vector2 in PLACES:
		var made := BowlingAssembly.new()
		made.lathe([Vector2(0.1, 0), Vector2(0.076, 0.13), Vector2(0.074, 0.14), Vector2(0.0, 0.14)], Vector3.ZERO, SAND, Vector3.ZERO, 18)
		for i: int in 6:
			made.rounded(Vector3(0.028, 0.034, 0.028), 0.006, Vector3(sin(TAU * i / 6.0) * 0.06, 0.152, cos(TAU * i / 6.0) * 0.06), SAND)
		var tower := part(made.build(), Vector3(place.x, TOP, place.y))
		tower.visible = false
		_towers.append(tower)
	_pail = pivot(Vector3(0.38, TOP, 0.34))
	var pail := BowlingAssembly.new()
	pail.lathe([Vector2(0.07, 0), Vector2(0.09, 0.15), Vector2(0.094, 0.152), Vector2(0.088, 0.154), Vector2(0.07, 0.012), Vector2(0, 0.01)], Vector3.ZERO, DinerYard.CHERRY, Vector3.ZERO, 20)
	pail.lathe([Vector2(0.0775, 0.05), Vector2(0.0845, 0.1)], Vector3.ZERO, DinerYard.BUTTER, Vector3.ZERO, 20)
	pail.tube([Vector3(-0.09, 0.145, 0), Vector3(-0.08, 0.2, 0.04), Vector3(0, 0.24, 0.07), Vector3(0.08, 0.2, 0.04), Vector3(0.09, 0.145, 0)], 0.003, DinerYard.STEEL, 6)
	part(pail.build(), Vector3.ZERO, _pail)
	handle("Build a tower", Vector3(0.24, 0.26, 0.24), Vector3(0, 0.12, 0), func(_by: Player) -> void: build(), _pail).name = "Pail"
	var tools := BowlingAssembly.new()
	tools.tube([Vector3(-0.42, TOP + 0.02, 0.36), Vector3(-0.3, TOP + 0.03, 0.2)], 0.008, "#a9794a r0.7", 8)
	tools.prism(PackedVector2Array([Vector2(-0.035, 0.05), Vector2(0.035, 0.05), Vector2(0.035, -0.02), Vector2(0, -0.055), Vector2(-0.035, -0.02)]), 0.004, Vector3(-0.27, TOP + 0.022, 0.16), DinerYard.TURQUOISE, Vector3(-80, -37, 0))
	part(tools.build(), Vector3.ZERO)
	handle("Dig", Vector3(0.3, 0.14, 0.34), Vector3(-0.34, TOP + 0.06, 0.26), func(_by: Player) -> void: dig()).name = "Shovel"
	_hole = part(Shapes.lathe(PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.09, 0.025), Vector2(0.06, 0.012), Vector2(0.0, 0.004)]), Blocks.material("#a08a64 r1")), Vector3(-0.36, TOP, -0.3))
	_hole.visible = false
	# Whatever this is, it was buried before today.
	_ball = handle("Look at the little ball", Vector3(0.2, 0.18, 0.2), Vector3(-0.36, TOP + 0.05, -0.3), func(_by: Player) -> void:
		Captions.say(self, "A silver ball with four long whiskers. The tag says: R. Tarrant, age 7. My idea."))
	var toy := BowlingAssembly.new()
	toy.ball(Vector3.ONE * 0.085, Vector3.ZERO, "#cfd3d6 r0.2 m0.9")
	toy.lathe([Vector2(0.0435, -0.003), Vector2(0.0445, 0), Vector2(0.0435, 0.003)], Vector3.ZERO, DinerYard.STEEL, Vector3(0, 0, 20), 18)
	for i: int in 4:
		var way := Vector3(sin(TAU * i / 4.0 + 0.5) * 0.45, 0.25, cos(TAU * i / 4.0 + 0.5) * 0.45).normalized()
		toy.tube([way * 0.04, way * 0.17], 0.0022, DinerYard.STEEL, 5)
	part(toy.build(), Vector3.ZERO, _ball)
	handle("Rake it smooth", Vector3(1.4, 0.16, 0.12), Vector3(0, 0.12, 0.72), func(_by: Player) -> void: smooth()).name = "Rake"
	_show()
	Blocks.light_from_probes(self)


func build() -> void:
	if towers >= PLACES.size():
		Captions.say(self, "That's a whole launching ground. Rake it smooth to start over.")
		return
	sound("diner_yard_sand", _pail.position, -10.0)
	var place := Vector3(PLACES[towers].x, TOP, PLACES[towers].y)
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(_pail, ^"position", place + Vector3(0, 0.34, 0), 0.3)
	tip.parallel().tween_property(_pail, ^"rotation:z", PI, 0.3)
	tip.tween_property(_pail, ^"position", place + Vector3(0, 0.155, 0), 0.15)
	tip.tween_callback(_show)
	tip.tween_property(_pail, ^"position", place + Vector3(0, 0.36, 0), 0.25)
	tip.tween_property(_pail, ^"position", Vector3(0.38, TOP, 0.34), 0.35)
	tip.parallel().tween_property(_pail, ^"rotation:z", 0.0, 0.35)
	towers += 1


func dig() -> void:
	sound("diner_yard_sand", Vector3(-0.36, TOP, -0.3), -8.0, 0.8)
	dug = mini(dug + 1, 3)
	if dug == 2:
		Captions.say(self, "Something hard.")
	_show()


func smooth() -> void:
	sound("diner_yard_sand", Vector3.ZERO, -8.0, 0.6)
	towers = 0
	dug = 0
	_show()


func _show() -> void:
	for i: int in _towers.size():
		_towers[i].visible = i < towers
	_hole.visible = dug > 0
	_hole.scale = Vector3.ONE * (0.6 + 0.2 * dug)
	_ball.visible = dug >= 3
	DinerYard.allow(_ball, dug >= 3)


func capture() -> Variant:
	return [towers, dug]


func restore(state: Variant) -> void:
	towers = clampi(int(state[0]), 0, PLACES.size())
	dug = int(state[1])
	_show()
