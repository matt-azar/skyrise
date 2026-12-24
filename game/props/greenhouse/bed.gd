class_name GreenhouseBed
extends Prop
## A bench or rack of places to grow things. It passes the time to its plots.

const LOOK := 0.25 # Seconds between updates of what the prompts say.
const NEAR := 4.5

var plots: Array[GreenhousePlot] = []

var _garden: Garden
var _beats := 0


## The kind of light the plants get here.
func light() -> String:
	return "white"


## True if there is a heap of soil within arm's reach.
func has_heap() -> bool:
	return false


func add_plot(at: Vector3, earth: Mesh, reach: Vector3) -> GreenhousePlot:
	var plot := GreenhousePlot.new(self, earth, plots.size(), reach)
	plot.position = at
	add_child(plot)
	plots.append(plot)
	return plot


## Call at the end of `_ready`, once every plot is there.
func begin() -> void:
	remember()
	_garden = Garden.of(self)
	for plot: GreenhousePlot in plots:
		plot.begin(_garden.clock())
		plot.refresh(null)
	var timer := Timer.new()
	timer.wait_time = LOOK
	timer.autostart = true
	timer.timeout.connect(_beat)
	add_child(timer)


## Lets time pass for every plot, even those being looked at.
func catch_up() -> void:
	for plot: GreenhousePlot in plots:
		plot.catch_up(_garden.clock())


func capture() -> Variant:
	return plots.map(func(plot: GreenhousePlot) -> Dictionary: return plot.capture())


func restore(state: Variant) -> void:
	if not state is Array:
		return
	for i: int in mini((state as Array).size(), plots.size()):
		plots[i].restore(state[i])
		plots[i].refresh(null)
	catch_up()


func _beat() -> void:
	_beats += 1
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.global_position
	if _beats % 8 == 0:
		for plot: GreenhousePlot in plots:
			var way := plot.global_position + Vector3.UP * 0.1 - from
			if way.length() < 8.0 and way.normalized().dot(-camera.global_basis.z) > 0.72:
				continue # Watched pots.
			plot.catch_up(_garden.clock())
			plot.turn_to(from)
	if from.distance_to(global_position + Vector3.UP) < NEAR:
		var held := Hands.carried(self)
		for plot: GreenhousePlot in plots:
			plot.refresh(held)
