class_name DinerHopRoller
extends Prop
## The snack bar's hot dogs, turning. One in a roll is as good as Skip's, and goes on a
## tray like his.

const DOGS := 6
const HEAT := Vector3(0, 0.155, 0)
const STEP := 0.048

var left := DOGS

var _dogs: MultiMesh
var _turn := 0.0
var _filling := false


func _ready() -> void:
	remember()
	var dog := BowlingAssembly.new()
	dog.tube([Vector3(-0.075, 0, 0), Vector3(0.075, 0, 0)], 0.0125, "#9c4a2c r0.3", 12)
	for end: float in [-0.075, 0.075]:
		dog.ball(Vector3(0.022, 0.025, 0.025), Vector3(end, 0, 0), "#9c4a2c r0.3", Vector3.ZERO, 10)
	for i: int in 5:
		dog.box(Vector3(0.0035, 0.002, 0.016), Vector3(-0.05 + 0.025 * i, 0.0118, 0), "#4a1d10 r0.4", Vector3(0, 25, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = dog.build()
	node.multimesh.instance_count = DOGS
	node.visibility_range_end = 9.0
	add_child(node)
	_dogs = node.multimesh
	PierFood.steam(self, HEAT, 0.3, 0.4, 0.1)
	handle("Take a hot dog", Vector3(0.46, 0.18, 0.36), HEAT + Vector3(0, 0.07, 0), _take)
	PierFood.only_near(self, 6.0)
	_place()


func _process(delta: float) -> void:
	_turn += delta * 0.8
	_place()


func _place() -> void:
	for i: int in DOGS:
		var size := 1.0 if i < left else 0.0001
		_dogs.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(_turn + i * 1.3, 0, 0)).scaled(Vector3.ONE * size), HEAT + Vector3(0.012 * sin(i * 2.0), 0.0, (i - 2.5) * STEP)))


func _take(player: Player) -> void:
	if left <= 0:
		Captions.say(self, "All gone. More are on the way.", 2.5)
		return
	left -= 1
	_place()
	sound("diner_hop_plate", HEAT, -12.0, 1.2)
	Hands.of(player).take(DinerDish.new({"item": "hot_dog", "quality": 0.8}))
	if left < 3 and not _filling:
		_filling = true
		Diner.when_unseen(self, HEAT, func() -> void:
			_filling = false
			left = DOGS
			_place())


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = int(state)
	if left < 3:
		left = DOGS
	_place()
