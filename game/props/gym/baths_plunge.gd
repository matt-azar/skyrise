class_name GymBathsPlunge
extends Prop
## A plunge on its tiled platform: water to wade in and sit in, and jets if it is
## the hot one. The still parts are its boxes. The pool's own numbers are here and
## in tools/floors/gym_baths.py.
##
## It runs each frame only while somebody is in the water or the jets change.

@export var hot := true
@export var surface := 1.03
@export var depth := 0.93
## Width and length of the water. Round tubs use x as their diameter.
@export var across := Vector3(3.9, 0, 3.9)
@export var middle := Vector3.ZERO

const JET_SECONDS := 90.0

var jets := false

var _water: Water
var _top: ShaderMaterial
var _steam: MultiMeshInstance3D
var _rumble: AudioStreamPlayer3D
var _button: Interactable
var _lamp: MeshInstance3D
var _strength := 0.0
var _left := 0.0
var _stir := 0.0
var _where := Vector2.ZERO
var _visits := 0


func _ready() -> void:
	_water = GymRoundWater.new() if hot else Water.new()
	_water.name = "Water"
	_water.size = Vector3(across.x, depth, across.z)
	_water.position = middle + Vector3(0, surface, 0)
	add_child(_water)
	_water.entered.connect(_entered)
	_water.left.connect(_left_water)
	_top = GymBaths.shader("water", {"waves": GymBaths.picture("waves"), "rim": across.x / 2.0})
	var sheet: Mesh
	if hot:
		sheet = Shapes.lathe(PackedVector2Array([Vector2(across.x / 2.0, 0), Vector2(0, 0.0001)]), _top, 48)
	else:
		var flat := PlaneMesh.new()
		flat.size = Vector2(across.x, across.z)
		flat.material = _top
		sheet = flat
		_top.set_shader_parameter("tint", Color(0.12, 0.42, 0.72))
		_top.set_shader_parameter("churn", 0.45)
	var node := part(sheet, _water.position)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 0.0
	if hot:
		_steam = GymBaths.steam(self, _water.position + Vector3(0, 0.02, 0), Vector3(across.x * 0.86, 1.25, across.z * 0.86), 16, {"round_space": true, "strength": 0.36, "card": 1.15, "speed": 0.09})
		_rumble = loop("loop_gym_baths_jets", _water.position, -7.0, 16.0)
		_add_button()
	for i: int in 6 if hot else 2:
		_add_seat(i)
	set_process(false)


## Six round the hot tub's ledge, leaving the steps free. Two facing each other in the cold one.
func _add_seat(i: int) -> void:
	var seat := Seat.new()
	seat.name = "Ledge%d" % (i + 1)
	seat.size = Vector3(0.75, surface + 0.32, 0.5)
	seat.prompt = "Sit in the hot water" if hot else "Sit in the cold water"
	if hot:
		var turn := deg_to_rad(60.0 + i * 48.0)
		seat.position = Vector3(cos(turn) * 1.66, 0.53, sin(turn) * 1.66)
		seat.rotation.y = -turn - PI / 2.0
	else:
		var side := -1.0 if i == 0 else 1.0
		seat.position = middle + Vector3(side * (across.x / 2.0 - 0.25), 0.53, -0.35)
		seat.rotation.y = -side * PI / 2.0
	add_child(seat)
	seat.used.connect(func(_player: Player) -> void:
		sound("hotel_slosh", seat.position, -9.0, 0.8)
		_where = Vector2(seat.position.x - middle.x, seat.position.z - middle.z)
		_stir = 1.0
		set_process(true)
		Captions.say(self, _next("hot_seat" if hot else "cold_seat")))


func _next(id: String) -> String:
	var lines: Array = GymBaths.data().says[id]
	_visits += 1
	return lines[(_visits - 1) % lines.size()]


func _add_button() -> void:
	var at := Vector3(1.78, 1.15, 1.28)
	lathe([Vector2(0.06, 0), Vector2(0.05, 0.02), Vector2(0.032, 0.03), Vector2(0.032, 0.3), Vector2(0.05, 0.33), Vector2(0.05, 0.36), Vector2(0, 0.365)], at, "chrome")
	_lamp = cylinder(0.034, 0.022, at + Vector3(0, 0.373, 0), "#2f7a50 r0.25")
	_button = handle("Start the jets", Vector3(0.18, 0.22, 0.18), at + Vector3(0, 0.32, 0), func(_player: Player) -> void: run(not jets))


func run(now: bool) -> void:
	jets = now
	_left = JET_SECONDS
	sound("click", _button.position, -4.0, 0.7)
	_lamp.position.y = 1.523 - (0.012 if now else 0.0)
	_lamp.material_override = Blocks.material("#7dffb0 r0.3 g1.4" if now else "#2f7a50 r0.25")
	_button.prompt = "Stop the jets" if now else "Start the jets"
	if now:
		_rumble.play()
		if GymBaths.player_of(self) != null and _water.swimmer != null:
			Captions.say(self, GymBaths.data().says.jets)
	set_process(true)


func _entered(player: Player, speed: float) -> void:
	sound("hotel_splash" if speed > 1.5 else "hotel_slosh", to_local(player.global_position) + Vector3.UP * 0.8, -4.0 if speed > 1.5 else -9.0, 0.85)
	if not player.stepped.is_connected(_waded):
		player.stepped.connect(_waded)
	_stir = 1.0
	set_process(true)
	if not hot:
		sound("gym_baths_gasp", to_local(player.global_position) + Vector3.UP * 1.5, -8.0)
		Captions.say(self, _next("cold"))


func _left_water(player: Player) -> void:
	if player.stepped.is_connected(_waded):
		player.stepped.disconnect(_waded)
	if is_inside_tree():
		sound("hotel_slosh", to_local(player.global_position) + Vector3.UP, -12.0, 1.2)


func _waded(speed: float) -> void:
	_stir = minf(_stir + 0.35, 1.0)
	sound("hotel_slosh", to_local(_water.swimmer.global_position) + Vector3.UP * 0.8, -17.0 + speed * 2.0, randf_range(0.8, 1.1))


func _process(delta: float) -> void:
	if jets:
		_left -= delta
		if _left <= 0.0:
			run(false)
	_strength = move_toward(_strength, 1.0 if jets else 0.0, delta * 0.8)
	_stir = move_toward(_stir, 0.12 if _water.swimmer != null else 0.0, delta * 0.35)
	if _water.swimmer != null:
		var at := to_local(_water.swimmer.global_position) - middle
		_where = Vector2(at.x, at.z)
	_top.set_shader_parameter("body", Vector3(_where.x, _where.y, _stir))
	_top.set_shader_parameter("jets", _strength)
	if _rumble != null and not jets:
		_rumble.volume_db = linear_to_db(maxf(_strength, 0.001)) - 7.0
		if _strength <= 0.0:
			_rumble.stop()
			_rumble.volume_db = -7.0
	if _water.swimmer == null and _stir <= 0.0 and not jets and _strength <= 0.0:
		set_process(false)
