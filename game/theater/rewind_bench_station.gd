class_name RewindBenchStation
extends ActivityStation
## A hand on the crank of the rewind bench.

var bench: RewindBench
var crank := MutoscopeCrank.new()

var _clicked := 0.0


func _init() -> void:
	super()
	prompt = "Wind the film"
	hint = "[W] [S] or circle the mouse to wind"
	field_of_view = 62.0


func _ready() -> void:
	Blocks.add_shape(self, "Shape", Vector3(1.2, 0.5, 0.1), Vector3.ZERO)
	view = Marker3D.new()
	add_child(view)
	view.position = Vector3(0.06, 0.34, 0.86)
	view.rotation.x = deg_to_rad(-22)


func _finish() -> void:
	crank.let_go()


func _station_input(event: InputEvent) -> void:
	crank.feel(event)


func _process(delta: float) -> void:
	if player == null:
		return
	var before := crank.angle
	crank.turn(delta)
	bench.wind(crank.angle - before)
	_clicked += absf(crank.angle - before)
	if _clicked > 0.7:
		_clicked = 0.0
		Sounds.play(self, "foley_ratchet", Vector3(0.4, 0, 0), -30.0, 1.5)
