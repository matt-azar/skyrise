extends Prop
## The counter board for the three lanes: lengths, then the time of this one or the last.

const BLANK := 10
const COLON := 11
const POINT := 12

var _bulbs := ShaderMaterial.new()
var _pool: GymPool
var _shown := PackedInt32Array()


func _ready() -> void:
	_bulbs.shader = load(GymPool.FOLDER + "pool_board.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2(2.36, 1.104)
	var face := part(quad, Vector3(0.42, 0.66, 0.0815))
	face.material_override = _bulbs
	face.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var pale := Color("f1ece0")
	for lane: int in 3:
		words("LANE %d" % (lane + 1), 0.14, Vector3(-1.32, 1.02 - lane * 0.375, 0.082), pale, "round")
	words("LENGTHS", 0.052, Vector3(-0.53, 1.268, 0.082), Color("7fb9e0"), "round")
	words("TIME, 25 M", 0.052, Vector3(0.9, 1.268, 0.082), Color("7fb9e0"), "round")
	_pool = GymPool.of(self)
	var timer := Timer.new() # Ten times a second is as fine as the bulbs can show.
	timer.wait_time = 0.1
	timer.autostart = true
	timer.timeout.connect(_show)
	add_child(timer)
	_show()


## What a lane's row says now: lengths and seconds, for tests.
func row(lane: int) -> Array:
	var laps := _pool.laps
	if lane == GymPoolIvy.LANE and laps.is_idle(lane):
		return [_pool.ivy.shown(), NAN]
	return [int(laps.lanes[lane].lengths), laps.shown_seconds(lane)]


func _show() -> void:
	var places := PackedInt32Array()
	for lane: int in 3:
		var now := row(lane)
		var lengths := int(now[0]) % 100
		places.append(lengths / 10 if lengths > 9 else BLANK)
		places.append(lengths % 10)
		places.append_array([BLANK, BLANK])
		var seconds := float(now[1])
		if is_nan(seconds):
			places.append_array([BLANK, BLANK, BLANK, BLANK, BLANK, BLANK])
			continue
		var tenths := mini(floori(seconds * 10.0), 5999)
		places.append_array([tenths / 600 if tenths >= 600 else BLANK, COLON if tenths >= 600 else BLANK,
				(tenths / 100) % 6, (tenths / 10) % 10, POINT, tenths % 10])
	if places != _shown:
		if not _shown.is_empty() and places[10] * 10 + places[11] != _shown[10] * 10 + _shown[11]:
			sound("gym_pool_flip", Vector3(0, 0.7, 0.1), -14.0, 0.8)
		_shown = places
		_bulbs.set_shader_parameter(&"text", places)
