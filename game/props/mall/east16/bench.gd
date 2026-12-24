extends Prop
## A repair bench. Three movements have lost some of their wheels. Fit wheels so
## that the teeth touch all the way from the spring to the escapement, and it
## runs. Mending all three earns the pocket watch.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const Watch := preload("res://game/props/mall/east16/watch.gd")
const TOOTH := 0.0026 # Meters of radius for each tooth.
const PLATE := Vector3(0, 1.28, 0.02)
const HINT := "[A] [D]  Choose a wheel     [W] [S]  Choose a hole     [E]  Fit it, or take it off     [Esc]  Leave"
## Teeth of the whole train, the ways it goes in degrees, and the tray.
const JOBS: Array[Dictionary] = [
	{"train": [24, 20, 12], "ways": [25.0, -30.0], "tray": [16, 20, 24]},
	{"train": [20, 16, 24, 12], "ways": [45.0, -45.0, 40.0], "tray": [12, 16, 20, 24]},
	{"train": [24, 12, 20, 16, 12], "ways": [40.0, -50.0, 40.0, -45.0], "tray": [12, 14, 16, 20, 24]},
]

var job := 0
## Teeth of the wheel in each empty hole of this movement, or 0.
var fitted: Array[int] = []
var watch_taken := false

var _station: PropStation
var _plate: Node3D
var _holes: Array[Vector2] = []
var _wheels: Array[Node3D] = []
var _tray: Array[Node3D] = []
var _chosen := 0
var _hole := 0
var _mark: MeshInstance3D
var _angle := 0.0
var _runs := 0.0
var _hum: AudioStreamPlayer3D
var _reward: Node3D
var _take_watch: Interactable
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	_plate = pivot(PLATE)
	_plate.rotation.x = -0.12
	_hum = loop("loop_mall_movement", PLATE, -8.0, 8.0)
	_station = station("Mend a movement", HINT, Vector3(0.62, 0.55, 0.3), PLATE + Vector3(0, -0.04, 0.06), PLATE + Vector3(0, 0.02, 0.62), PLATE + Vector3(0, -0.045, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show_choice)
	_station.finished.connect(_show_choice)
	for i: int in JOBS.size():
		_lamps.append(cylinder(0.012, 0.01, Vector3(-0.04 + i * 0.04, 1.495, 0.035), "#3a2414 r0.3"))
		_lamps[i].rotation.x = PI / 2
	_reward = pivot(Vector3(0.52, 0.885, 0.1))
	Watch.shape(_reward)
	_take_watch = handle("Take the pocket watch", Vector3(0.14, 0.1, 0.14), Vector3(0.52, 0.91, 0.1), _give_watch)
	_set_up()


func capture() -> Dictionary:
	return {"job": job, "fitted": fitted, "taken": watch_taken}


func restore(state: Dictionary) -> void:
	job = clampi(int(state.get("job", 0)), 0, JOBS.size())
	watch_taken = bool(state.get("taken", false))
	_set_up()
	var saved: Array = state.get("fitted", [])
	for i: int in mini(saved.size(), fitted.size()):
		fitted[i] = int(saved[i])
	_build_wheels()


## Fits a wheel in the chosen hole, or takes off what is there. Returns whether
## anything changed.
func fit() -> bool:
	if job >= JOBS.size() or _runs > 0.0:
		return false
	if fitted[_hole] > 0:
		fitted[_hole] = 0
		sound("mall_latch", PLATE, -10.0, 1.3)
		_build_wheels()
		return true
	var teeth := int(JOBS[job].tray[_chosen])
	if teeth in fitted:
		Captions.say(self, "That wheel is already in.", 1.4)
		return false
	var here := _holes[_hole + 1]
	for i: int in _holes.size():
		var other := _teeth_at(i)
		if i != _hole + 1 and other > 0 and here.distance_to(_holes[i]) < (teeth + other) * TOOTH - 0.0012:
			sound("museum_lab_scrape", PLATE, -12.0, 1.4)
			Captions.say(self, "Too big. It fouls the next wheel.", 1.6)
			return false
	fitted[_hole] = teeth
	sound("mall_gear", PLATE, -6.0)
	_build_wheels()
	if _reached() == _holes.size() - 1:
		_mended()
	return true


func choose(wheel: int, hole: int) -> void:
	if job >= JOBS.size():
		return
	_chosen = posmod(wheel, (JOBS[job].tray as Array).size())
	_hole = posmod(hole, fitted.size())
	_show_choice()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		choose(_chosen + 1, _hole)
	elif event.is_action_pressed(&"left"):
		choose(_chosen - 1, _hole)
	elif event.is_action_pressed(&"forward"):
		choose(_chosen, _hole + 1)
	elif event.is_action_pressed(&"back"):
		choose(_chosen, _hole - 1)
	elif event.is_action_pressed(&"interact") and _station._armed:
		if job >= JOBS.size():
			Captions.say(self, "Nothing left to mend. They would like to be left alone together now.")
		fit()


func _set_up() -> void:
	fitted.clear()
	_holes.clear()
	_runs = 0.0
	var now: Dictionary = JOBS[mini(job, JOBS.size() - 1)]
	var at := Vector2.ZERO
	var train: Array = now.train
	_holes.append(at)
	for i: int in range(1, train.size()):
		at += Vector2.from_angle(deg_to_rad(now.ways[i - 1])) * float(train[i - 1] + train[i]) * TOOTH
		_holes.append(at)
	var middle := Vector2((_holes[0].x + at.x) / 2, 0.02)
	for i: int in _holes.size():
		_holes[i] -= middle
		_holes[i].y = _holes[i].y + 0.03
	for i: int in train.size() - 2:
		fitted.append(int(train[i + 1]) if job >= JOBS.size() else 0)
	_chosen = 0
	_hole = 0
	for i: int in _lamps.size():
		_lamps[i].mesh = Blocks.cylinder_mesh(Vector3(0.024, 0.01, 0.024), "neon_amber" if i < job else "#3a2414 r0.3")
	_reward.visible = job >= JOBS.size() and not watch_taken
	_take_watch.enabled = _reward.visible
	_take_watch.collision_layer = Interactable.LAYER if _reward.visible else 0
	_build_wheels()
	if job >= JOBS.size():
		_runs = 1.0


func _teeth_at(i: int) -> int:
	if i == 0 or i == _holes.size() - 1:
		return int(JOBS[mini(job, JOBS.size() - 1)].train[i])
	return fitted[i - 1]


## The last wheel that the spring turns.
func _reached() -> int:
	for i: int in range(1, _holes.size()):
		var gap := _holes[i].distance_to(_holes[i - 1]) - (_teeth_at(i) + _teeth_at(i - 1)) * TOOTH
		if _teeth_at(i) == 0 or gap > 0.003:
			return i - 1
	return _holes.size() - 1


func _build_wheels() -> void:
	for old: Node in _plate.get_children():
		old.queue_free()
	_wheels.clear()
	_tray.clear()
	for i: int in _holes.size():
		var at := Vector3(_holes[i].x, _holes[i].y, 0.012)
		cylinder(0.005, 0.03, at, "chrome", _plate).rotation.x = PI / 2
		var teeth := _teeth_at(i)
		_wheels.append(_wheel(teeth, at + Vector3(0, 0, 0.003 + (i % 2) * 0.001), "brass" if i > 0 else "#c9704e r0.35 m0.7") if teeth > 0 else null)
	var tray: Array = JOBS[mini(job, JOBS.size() - 1)].tray
	var x := 0.0
	for teeth: int in tray:
		x -= teeth * TOOTH + 0.004
	for teeth: int in tray:
		x += teeth * TOOTH + 0.004
		_tray.append(_wheel(teeth, Vector3(x, -0.165, 0.03), "brass"))
		words(str(teeth), 0.013, Vector3(x, -0.235, 0.045), Color("ffd9a0"), "sign", _plate)
		x += teeth * TOOTH + 0.004
	_mark = cylinder(0.011, 0.004, Vector3.ZERO, "neon_pink", _plate)
	_mark.rotation.x = PI / 2
	_show_choice()


func _show_choice() -> void:
	if _mark == null:
		return
	var busy := _station.in_use() and job < JOBS.size() and _runs == 0.0
	_mark.visible = busy
	if busy:
		_mark.position = Vector3(_holes[_hole + 1].x, _holes[_hole + 1].y, 0.03)
	for i: int in _tray.size():
		_tray[i].visible = not int(JOBS[mini(job, JOBS.size() - 1)].tray[i]) in fitted
		_tray[i].position.z = 0.07 if busy and i == _chosen else 0.03
		_tray[i].scale = Vector3.ONE * (1.12 if busy and i == _chosen else 1.0)


func _process(delta: float) -> void:
	if not Stock.near(self, 7.0):
		if _hum.playing:
			_hum.stop()
		return
	_angle = wrapf(_angle + delta * 0.7, 0.0, TAU * 60.0)
	var reached := _reached()
	var turn := _angle
	for i: int in reached + 1:
		if _wheels[i] == null:
			break
		if i > 0:
			var way := (_holes[i] - _holes[i - 1]).angle()
			var ratio := float(_teeth_at(i - 1)) / _teeth_at(i)
			turn = way + PI - (turn - way) * ratio + PI / _teeth_at(i)
		_wheels[i].rotation.z = turn
	if _runs > 0.0 and not _hum.playing:
		_hum.play()
	elif _runs == 0.0 and _hum.playing:
		_hum.stop()


func _mended() -> void:
	_runs = 1.0
	_show_choice()
	sound("mall_strike_2", PLATE, -8.0)
	Captions.say(self, ["It runs. It sounds relieved.", "That one was only sulking.", "All three. Something has been left for you on the bench."][job])
	await get_tree().create_timer(3.2, false).timeout
	job += 1
	_set_up()
	if job == JOBS.size():
		sound("right", _reward.position, -10.0)
		Facts.put("mall_east16.watch")


func _give_watch(player: Player) -> void:
	if not _take_watch.enabled:
		return
	watch_taken = true
	_reward.visible = false
	_take_watch.enabled = false
	_take_watch.collision_layer = 0
	Hands.of(player).take(Watch.make())


## A toothed wheel with spokes, facing +Z.
func _wheel(teeth: int, at: Vector3, material: String) -> Node3D:
	var node := pivot(at, _plate)
	var outline := PackedVector2Array()
	var radius := teeth * TOOTH
	for i: int in teeth:
		for corner: Array in [[-0.27, -0.0024], [-0.13, 0.0022], [0.13, 0.0022], [0.27, -0.0024]]:
			outline.append(Vector2.from_angle(TAU * (i + float(corner[0])) / teeth) * (radius + float(corner[1])))
	part(Shapes.prism(outline, 0.005, Blocks.material(material)), Vector3.ZERO, node)
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	shade.set_material(Blocks.material("#5a3a18 r0.6 m0.4"))
	var spokes := 5
	for i: int in spokes: # The gaps between the spokes, painted on.
		var gap := PackedVector2Array()
		for step: int in 7:
			gap.append(Vector2.from_angle(TAU * (i + 0.12 + 0.76 * step / 6.0) / spokes) * radius * 0.76)
		gap.append(Vector2.from_angle(TAU * (i + 0.7) / spokes) * radius * 0.3)
		gap.append(Vector2.from_angle(TAU * (i + 0.3) / spokes) * radius * 0.3)
		shade.append_from(Shapes.prism(gap, 0.0056, null), 0, Transform3D.IDENTITY)
	part(shade.commit(), Vector3.ZERO, node)
	return node
