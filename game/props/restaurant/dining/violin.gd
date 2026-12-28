extends Prop
## The violinist's stand and an open case. The strings can be plucked.

const AT := Vector3(0.72, 0.588, 0.07)
const PITCHES: Array[float] = [0.6674, 1.0, 1.4983, 2.2449] # G, D, A and E, from D.

var played := 0

var _strings: Array[MeshInstance3D] = []
var _page: Document
var _turn := 0


func _ready() -> void:
	_page = Document.new()
	_page.text = "restaurant_dining/music"
	_page.lying = false
	_page.position = Vector3(0, 1.255, -0.012)
	_page.rotation.x = deg_to_rad(-20.0)
	add_child(_page)
	var body := pivot(AT)
	body.rotation = Vector3(-PI / 2.0, 0, PI / 2.0) # Lying on its back, the neck to the left.
	var outline: Array[Vector2] = []
	for half: float in [1.0, -1.0]:
		var side: Array[Vector2] = [Vector2(0.0, -0.17), Vector2(0.06, -0.165), Vector2(0.096, -0.13), Vector2(0.1, -0.09), Vector2(0.082, -0.05), Vector2(0.06, -0.02), Vector2(0.058, 0.015), Vector2(0.075, 0.045), Vector2(0.08, 0.085), Vector2(0.064, 0.125), Vector2(0.03, 0.143)]
		if half < 0.0:
			side.reverse()
			side.remove_at(side.size() - 1)
		for point: Vector2 in side:
			outline.append(Vector2(point.x * half, point.y))
	part(Shapes.prism(PackedVector2Array(outline), 0.028, Blocks.material("#6d3015 r0.22")), Vector3(0, 0, 0.008), body)
	# The belly arches over its edge in steps of lighter varnish, inside a dark line.
	_plate(outline, 1.0, 0.003, "#2a140a r0.3", 0.0225, body)
	_plate(outline, 0.95, 0.004, "#8a3f1a r0.2", 0.0243, body)
	_plate(outline, 0.78, 0.004, "#99491f r0.2", 0.0268, body)
	# Pegs, two to a side, and the chin rest.
	for i: int in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var y := 0.298 + i * 0.008
		tube([Vector3(0, y, 0.022), Vector3(side * 0.026, y, 0.022)], 0.0028, "#1a1614 r0.3", body)
		ball(0.0065, Vector3(side * 0.029, y, 0.022), "#1a1614 r0.3", body)
	rounded(Vector3(0.05, 0.035, 0.012), 0.0055, Vector3(0.048, -0.14, 0.036), "#1a1614 r0.25", body)
	# The bow lies on the velvet in front of the violin, hair down.
	var x0 := AT.x
	tube([Vector3(x0 - 0.3, 0.586, 0.182), Vector3(x0 - 0.1, 0.595, 0.184), Vector3(x0 + 0.1, 0.595, 0.184), Vector3(x0 + 0.3, 0.59, 0.182)], 0.0035, "#4a1e0c r0.25")
	box(Vector3(0.56, 0.0015, 0.006), Vector3(x0, 0.585, 0.183), "#e8e2d2 r0.6")
	box(Vector3(0.03, 0.014, 0.008), Vector3(x0 - 0.28, 0.591, 0.183), "#14100e r0.3")
	for x: float in [-0.299, 0.299]:
		box(Vector3(0.008, 0.012, 0.008), Vector3(x0 + x, 0.59, 0.182), "#d9d2c0 r0.25")
	box(Vector3(0.022, 0.26, 0.012), Vector3(0, 0.17, 0.038), "#1a1614 r0.3", body)
	tube([Vector3(0, 0.29, 0.03), Vector3(0, 0.32, 0.024), Vector3(0, 0.335, 0.008), Vector3(0, 0.322, -0.002)], 0.009, "#6d3216 r0.3", body)
	box(Vector3(0.042, 0.004, 0.024), Vector3(0, -0.03, 0.042), "#d9b27a r0.6", body)
	box(Vector3(0.034, 0.075, 0.008), Vector3(0, -0.12, 0.036), "#1a1614 r0.3", body)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.03, 0.005, 0.0305), Vector3(side * 0.034, -0.015, 0.0305), Vector3(side * 0.04, -0.045, 0.0305), Vector3(side * 0.046, -0.06, 0.0305)], 0.002, "#120c0a r0.8", body)
	for i: int in 4:
		_strings.append(box(Vector3(0.0009, 0.39, 0.0009), Vector3((i - 1.5) * 0.0065, 0.085, 0.052), "#e2ddd0 r0.3 m0.7", body))
	handle("Pluck a string", Vector3(0.52, 0.1, 0.22), AT + Vector3(-0.04, 0.05, 0), func(_player: Player) -> void: pluck())
	Blocks.light_from_probes(self)


## The body's outline again, a little smaller, laid on top.
func _plate(outline: Array[Vector2], size: float, thick: float, paint: String, height: float, body: Node3D) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in outline:
		points.append(point * Vector2(size, size * 0.5 + 0.5))
	part(Shapes.prism(points, thick, Blocks.material(paint)), Vector3(0, 0, height), body)


## Each goes to the next string.
func pluck() -> void:
	var i := _turn % 4
	_turn += 1
	_sound_string(i, -4.0)
	played += 1


func _sound_string(i: int, loud: float) -> void:
	sound("restaurant_dining_pluck", AT, loud, PITCHES[i])
	var home := (i - 1.5) * 0.0065
	var shiver := create_tween()
	for k: int in 6:
		shiver.tween_property(_strings[i], "position:x", home + (0.0016 if k % 2 == 0 else -0.0016) * (6 - k) / 6.0, 0.03)
	shiver.tween_property(_strings[i], "position:x", home, 0.03)
