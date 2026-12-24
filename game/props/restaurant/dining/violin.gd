extends Prop
## The violinist's stand and an open case. The strings can be plucked. Whatever is
## played is played back, once nobody looks.

const AT := Vector3(0.72, 0.588, 0.07)
const PITCHES: Array[float] = [0.6674, 1.0, 1.4983, 2.2449] # G, D, A and E, from D.
const MOST := 6

var played: Array[int] = []

var _strings: Array[MeshInstance3D] = []
var _page: Document
var _turn := 0
var _answering := false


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
	part(Shapes.prism(PackedVector2Array(outline), 0.036, Blocks.material("#8a3f1a r0.22")), Vector3(0, 0, 0.012), body)
	box(Vector3(0.022, 0.26, 0.012), Vector3(0, 0.17, 0.036), "#1a1614 r0.3", body)
	tube([Vector3(0, 0.29, 0.03), Vector3(0, 0.32, 0.024), Vector3(0, 0.335, 0.008), Vector3(0, 0.322, -0.002)], 0.009, "#6d3216 r0.3", body)
	box(Vector3(0.042, 0.004, 0.024), Vector3(0, -0.03, 0.042), "#d9b27a r0.6", body)
	box(Vector3(0.034, 0.075, 0.008), Vector3(0, -0.12, 0.036), "#1a1614 r0.3", body)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.03, 0.005, 0.0305), Vector3(side * 0.034, -0.015, 0.0305), Vector3(side * 0.04, -0.045, 0.0305), Vector3(side * 0.046, -0.06, 0.0305)], 0.002, "#120c0a r0.8", body)
	for i: int in 4:
		_strings.append(box(Vector3(0.0009, 0.39, 0.0009), Vector3((i - 1.5) * 0.0065, 0.085, 0.052), "#e2ddd0 r0.3 m0.7", body))
	handle("Pluck a string", Vector3(0.52, 0.1, 0.22), AT + Vector3(-0.04, 0.05, 0), func(_player: Player) -> void: pluck())
	Blocks.light_from_probes(self)


## Each goes to the next string.
func pluck() -> void:
	var i := _turn % 4
	_turn += 1
	_sound_string(i, -4.0)
	played.append(i)
	if played.size() > MOST:
		played.pop_front()
	if not _answering:
		_answer()


func _sound_string(i: int, loud: float) -> void:
	sound("restaurant_dining_pluck", AT, loud, PITCHES[i])
	var home := (i - 1.5) * 0.0065
	var shiver := create_tween()
	for k: int in 6:
		shiver.tween_property(_strings[i], "position:x", home + (0.0016 if k % 2 == 0 else -0.0016) * (6 - k) / 6.0, 0.03)
	shiver.tween_property(_strings[i], "position:x", home, 0.03)


func _answer() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	_answering = true
	await get_tree().create_timer(6.0, false).timeout
	restaurant.when_unseen(self, AT, _play_back)


func _play_back() -> void:
	var tune := played.duplicate()
	played.clear()
	_turn = 0
	if _page.page == 0:
		_page.turn(1)
	else:
		_page.turn(-1)
	for i: int in tune:
		_sound_string(i, -10.0)
		await get_tree().create_timer(0.42, false).timeout
	_answering = false
