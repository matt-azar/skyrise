extends Prop
## The bench around the flatbed editor, with a place for the finished print.

var bench: CuttingBench

var _can: Interactable


func _ready() -> void:
	bench = CuttingBench.new()
	bench.name = "Bench"
	bench.position = Vector3(0, 0.93, 0.02)
	bench.rotation.x = deg_to_rad(-58)
	add_child(bench)
	bench.printed.connect(func() -> void: _can.show(); _can.enabled = true)
	_can = handle("Take your film", Vector3(0.4, 0.12, 0.4), Vector3(0.95, 0.8, 0.12), _take)
	var can := Reels.can(Theater.HOUSE_CUT)
	can.position.y = -0.05
	_can.add_child(can)
	_can.hide()
	_can.enabled = false
	lamp(Vector3(0, 1.4, 0.35), Color(1.0, 0.94, 0.8), 0.45, 2.2)
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	Hands.of(player).take(Reels.held(Theater.HOUSE_CUT))
	sound("film_can", _can.position, -10.0)
	_can.hide()
	_can.enabled = false
