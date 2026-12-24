class_name LibMapsRollers
extends Prop
## Three long maps on spring rollers. One tug brings one down, another lets it go
## with a snap. Left alone, one sometimes goes up by itself. The case is in
## tools/floors/lib_maps.py: its back is at z = 0 and its underside at `UNDER`.

const SHEETS: Array[String] = ["subway", "birds_eye", "korea"]
const UNDER := 3.05
const WIDE := 1.02 ## From one roller to the next.
const CORD := 1.45 ## Where the pull cords end.
const LOWEST := 0.55 ## No map comes nearer the floor than this.
const AWAY := 5.0 ## A map goes up by itself only with the player this far off, looking elsewhere.

var down: Array[bool] = [true, false, false]

var _cloths: Array[MeshInstance3D] = []
var _bars: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _stations: Array[PropStation] = []
var _longs: Array[float] = []
var _out: Array[float] = [1.0, 0.0, 0.0]
var _waits := 0.0
var _clock: Timer


func _ready() -> void:
	remember()
	for i: int in SHEETS.size():
		_make(i)
	_clock = Timer.new()
	_clock.wait_time = 5.0
	_clock.autostart = true
	_clock.timeout.connect(_idle)
	add_child(_clock)
	_waits = randf_range(60, 150)
	for i: int in SHEETS.size():
		_show(i, 1.0 if down[i] else 0.0)


func _make(i: int) -> void:
	var about := LibMaps.sheet(SHEETS[i])
	var picture := load(LibMaps.FOLDER + "drawers/%s.webp" % SHEETS[i]) as Texture2D
	var shape := picture.get_size()
	var long := minf(UNDER - LOWEST, 0.82 * shape.y / shape.x)
	var wide := long * shape.x / shape.y
	_longs.append(long)
	var x := (i - 1) * WIDE
	var plane := QuadMesh.new()
	plane.size = Vector2(wide, 1.0)
	plane.center_offset = Vector3(0, 0.5, 0)
	var paint := LibMaps.paint(picture)
	plane.material = paint
	var cloth := part(plane, Vector3(x, UNDER, 0.075 + i * 0.004))
	_cloths.append(cloth)
	var bar := pivot(Vector3(x, 0, 0.078 + i * 0.004))
	part(Ironwork.join([
		[Shapes.tube(PackedVector3Array([Vector3(-wide / 2.0 - 0.02, 0, 0), Vector3(wide / 2.0 + 0.02, 0, 0)]), 0.012, Blocks.material("lib_oak_loose")), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, -0.01, 0), Vector3(0, -0.16, 0), 0.002, "#d9c9a0 r0.95", 5), Vector3.ZERO],
		[Ironwork.spun(_acorn(), Ironwork.BRASS, 12), Vector3(0, -0.19, 0)]]), Vector3.ZERO, bar)
	_bars.append(bar)
	var side := x + 0.45 # A cord within reach, whether the map is up or down.
	part(Ironwork.join([
		[Ironwork.rod(Vector3(side, UNDER + 0.03, 0.12), Vector3(side, CORD, 0.12), 0.002, "#d9c9a0 r0.95", 5), Vector3.ZERO],
		[Ironwork.spun(_acorn(), Ironwork.BRASS, 12), Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(side, CORD - 0.04, 0.12))]]), Vector3.ZERO)
	_pulls.append(handle("", Vector3(0.1, 0.5, 0.12), Vector3(side, CORD + 0.08, 0.12), func(_player: Player) -> void: pull(i)))
	var stop := station("Look at " + about.title, "", Vector3(wide, maxf(0.2, long - 0.3), 0.04), Vector3(x, UNDER - long / 2.0, 0.07), Vector3(x, 1.7, 1.25), Vector3(x, 1.72, 0))
	var viewer := LibMapsViewer.new()
	viewer.sheet = SHEETS[i]
	add_child(viewer)
	viewer.serve(stop)
	_stations.append(stop)


func _acorn() -> Array[Vector2]:
	return [Vector2(0, -0.001), Vector2(0.009, 0), Vector2(0.012, 0.01), Vector2(0.006, 0.026), Vector2(0.002, 0.03)]


func capture() -> Variant:
	return down.duplicate()


func restore(state: Variant) -> void:
	for i: int in SHEETS.size():
		down[i] = bool(state[i])
		_show(i, 1.0 if down[i] else 0.0)


## Brings a map down, or lets it up.
func pull(i: int) -> void:
	down[i] = not down[i]
	var from := _out[i]
	var at := _bars[i].position
	var move := create_tween()
	if down[i]:
		sound("lib_maps_roller_down", at, -6.0)
		move.tween_method(func(k: float) -> void: _show(i, k), from, 1.03, 0.8).set_trans(Tween.TRANS_SINE)
		move.tween_method(func(k: float) -> void: _show(i, k), 1.03, 1.0, 0.15)
	else:
		sound("lib_maps_roller_up", at, -3.0)
		move.tween_method(func(k: float) -> void: _show(i, k), from, 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _show(i: int, k: float) -> void:
	_out[i] = k
	var long := maxf(0.02, k * _longs[i])
	_cloths[i].scale.y = long
	_cloths[i].position.y = UNDER - long
	var paint := (_cloths[i].mesh as QuadMesh).material as StandardMaterial3D
	paint.uv1_scale.y = long / _longs[i] # The foot of the map comes out of the case first.
	paint.uv1_offset.y = 1.0 - long / _longs[i]
	_bars[i].position.y = UNDER - long
	_pulls[i].prompt = ("Let go of " if down[i] else "Pull down ") + String(LibMaps.sheet(SHEETS[i]).title)
	_stations[i].enabled = k > 0.9
	_stations[i].collision_layer = _pulls[i].collision_layer if k > 0.9 else 0


func _idle() -> void:
	_waits -= _clock.wait_time
	if _waits > 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var library := Lanthorn.of(self)
	var up: Array[int] = []
	for i: int in SHEETS.size():
		if down[i]:
			up.append(i)
	if up.is_empty() or player == null or library == null or player.global_position.distance_to(global_position) < AWAY:
		return
	if player.global_position.distance_to(global_position) > 16.0 or library.is_watched(to_global(Vector3(0, 1.8, 0.3))):
		return
	_waits = randf_range(150, 400)
	pull(up.pick_random())
