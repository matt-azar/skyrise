class_name PoolTouch
extends Prop
## The touch pool. The player's hand follows the mouse over and into the water,
## and what lives there makes up its own mind.
##
## Everything under the surface shares pool_ripples.gdshaderinc, so it bends
## with the rings the hand makes.

const WET := preload("res://game/props/aquarium/pool_wet.gdshader")
const SAND := preload("res://game/props/aquarium/pool_sand.gdshader")
const TOP := preload("res://game/props/aquarium/pool_surface.gdshader")
const HAND := preload("res://game/props/aquarium/pool_hand.gdshader")
const PRINT := preload("res://game/props/aquarium/pool_print.gdshader")
const GLAZE := preload("res://art/textures/aq_glaze/color.jpg")

const BOTTOM := 0.24
const WATER := 0.56
const RIM := 0.645
const HALF := Vector2(2.08, 1.12)
const RINGS := 10
const PRINTS := 6
const PRINT_SECONDS := 50.0
const AWAKE_WITHIN := 13.0
const MOUSE := 0.0021
const SHY_SPEED := 0.85 # A hand moving faster than this scares things.
const STILL := 1.1 # Seconds of keeping still before a skate is curious.
const COMPANY_AFTER := 38.0 # Seconds in the water before somebody else joins.
const COMPANY_SECONDS := 15.0
const STARS: Array[Array] = [
	[-0.55, 0.28, "#e0742c", "#f0c898"], [0.7, -0.42, "#7a3f86", "#e0b8c8"], [-0.95, 0.52, "#c8452f", "#f0c090"], [1.12, 0.3, "#d6a23c", "#f4e0b0"],
]
const ANEMONES: Array[Array] = [
	[-0.12, -0.74, 1.15, "#ffffff"], [0.12, -0.66, 0.85, "#e8ffd8"], [1.72, 0.02, 1.1, "#ffd8e8"], [-1.78, -0.1, 0.95, "#e0f0ff"], [-1.36, 0.42, 0.8, "#ffffff"],
]
const URCHINS: Array[Vector2] = [Vector2(-1.32, -0.32), Vector2(-1.02, -0.52), Vector2(1.62, 0.32), Vector2(0.02, -0.62), Vector2(1.4, -0.22)]
## Said the first time each thing is touched.
const FEELS: Dictionary[String, String] = {
	"skate": "Like wet velvet. It leans into your palm.",
	"star": "Hundreds of small feet take hold.",
	"urchin": "The spines tip toward you, to see who it is.",
	"anemone": "Sticky, then gone.",
	"crab": "Nobody home.",
}

var ripples: Array[Vector4] = [] # Local x and z, age, strength.
var hand_at := Vector3(0.3, WATER + 0.12, 0.35)
var hand_speed := 0.0
var still_for := 0.0
## 0 calm to 1 startled.
var fright := 0.0
var held_star: PoolStar
var skates: Array[PoolSkate] = []
var stars: Array[PoolStar] = []
var crab: PoolCrab
var in_water := false
## Where somebody else's hand is, while there is one.
var company := Vector3.INF

var _station: PropStation
var _materials: Array[ShaderMaterial] = []
var _sand: ShaderMaterial
var _hand: Node3D
var _skin: ShaderMaterial
var _sleeve: ShaderMaterial
var _anemones: Array[ShaderMaterial] = []
var _closing: Array[float] = []
var _prints: Array[MeshInstance3D] = []
var _print_left: Array[float] = []
var _next_print := 0
var _seen := true
var _goal := Vector2(0.3, 0.35)
var _reach := 0.0
var _roll := 0.0
var _slope := 0.3
var _curl := 0.0
var _drip := 0.0
var _wet := 0.0
var _soaked := 0.0 # Seconds the hand has been in the water this visit.
var _company_left := 0.0
var _company_ring := 0.0
var _company_from := Vector2.ZERO
var _on_rim := 0.0
var _touched: Dictionary = {}
var _water_sound: AudioStreamPlayer3D
var _touch_wait := 0.0


func _ready() -> void:
	remember()
	for i: int in RINGS:
		ripples.append(Vector4(0, 0, 99, 0))
	_build_water()
	_build_life()
	_build_hand()
	for i: int in PRINTS:
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(0.2, 0.2)
		var made := part(sheet, Vector3(0, RIM + 0.002, 0))
		var ink := ShaderMaterial.new()
		ink.shader = PRINT
		made.material_override = ink
		made.hide()
		_prints.append(made)
		_print_left.append(0.0)
	lamp(Vector3(0, 1.0, 0), Color("a8f0e4"), 0.55, 3.2)
	_water_sound = loop("loop_aquarium_lap", Vector3(0, WATER, 0), -14.0, 9.0)
	_water_sound.play(randf() * 4.0)
	_station = station("Roll up your sleeve", "", Vector3(4.2, 0.4, 0.4), Vector3(0, 0.73, 1.0),
			Vector3(0, 1.5, 1.0), Vector3(0, 0.5, 0.05))
	Blocks.add_shape(_station, "Far", Vector3(4.2, 0.4, 2.0), Vector3(0, 0, -1.2))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_on_pressed)
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-2.4, 0, -1.5), Vector3(4.8, 1.2, 3.0))
	seen.screen_entered.connect(func() -> void: _seen = true)
	seen.screen_exited.connect(func() -> void: _seen = false)
	add_child(seen)
	_send()


# --- Where things can be ---

## 0 at the water's edge and 1 in the middle. Below 0 outside.
static func depth_in(at: Vector2) -> float:
	var z := at.y + (0.36 * exp(-pow(at.x / 0.85, 2.0)) if at.y > 0.0 else 0.0)
	return 1.0 - pow(pow(absf(at.x) / HALF.x, 2.38) + pow(absf(z) / HALF.y, 2.38), 1.0 / 2.38)


static func bed(at: Vector2) -> float:
	return BOTTOM + 0.022 * sin(at.x * 2.1 + 0.6) * cos(at.y * 2.6) \
			+ 0.05 * pow(clampf((at / HALF).length() - 0.55, 0.0, 1.0), 1.5)


## A new ring where something touched the surface. Local coordinates.
func ripple(at: Vector2, strength: float) -> void:
	var oldest := 0
	for i: int in RINGS:
		if ripples[i].z > ripples[oldest].z:
			oldest = i
	ripples[oldest] = Vector4(at.x, at.y, 0.0, strength)


## Says how something feels, the first time.
func felt(kind: String) -> void:
	if _touch_wait <= 0.0 and not _touched.has(kind):
		_touched[kind] = true
		_touch_wait = 5.0
		Captions.say(self, FEELS[kind], 4.5)
		fact("touch_pool_" + kind)


# --- Building ---

func wet(shader: Shader, values := {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	var box := global_transform * AABB(Vector3(-2.1, BOTTOM - 0.05, -1.15), Vector3(4.2, WATER - BOTTOM + 0.05, 2.3))
	var all := {
		"box_min": box.position, "box_max": box.end, "hollow_min": Vector3.UP * 9000.0, "hollow_max": Vector3.UP * 9000.0,
		"water_color": Color("167a78"), "murk": 0.2, "light_color": Color("eafcf6"), "light_power": 0.74, "caustics": 1.35,
		"water_top": global_position.y + WATER,
	}.merged(values, true)
	for key: String in all:
		made.set_shader_parameter(key, all[key])
	_materials.append(made)
	return made


func _build_water() -> void:
	_sand = wet(SAND)
	PoolModels.add(self, "sand", _sand)
	PoolModels.add(self, "liner", wet(WET, {"picture": GLAZE, "picture_scale": 0.83, "color": Color("4fb09c"), "caustics": 0.5}))
	PoolModels.add(self, "stones", wet(WET, {"sway": 0.022}))
	PoolModels.add(self, "urchins", wet(WET, {"sway": 0.012}))
	var top := wet(TOP)
	PoolModels.add(self, "surface", top, Vector3(0, WATER, 0))


func _build_life() -> void:
	for spot: Array in ANEMONES:
		var skin := wet(WET, {"color": Color(String(spot[3])), "sway": 0.012})
		var made := PoolModels.add(self, "anemone", skin)
		var at := Vector2(spot[0], spot[1])
		made.position = Vector3(at.x, bed(at) - 0.004, at.y)
		made.scale = Vector3.ONE * float(spot[2])
		made.rotation.y = at.x * 9.0
		_anemones.append(skin)
		_closing.append(0.0)
	for i: int in 3:
		skates.append(PoolSkate.new(self, i))
	for i: int in STARS.size():
		stars.append(PoolStar.new(self, Vector2(STARS[i][0], STARS[i][1]), Color(String(STARS[i][2])), Color(String(STARS[i][3])), i))
	crab = PoolCrab.new(self)


func _build_hand() -> void:
	_hand = pivot(hand_at)
	_skin = wet(HAND, {"caustics": 0.6})
	_sleeve = wet(HAND, {"cloth": 1.0, "caustics": 0.6})
	PoolModels.add(_hand, "hand", _skin)
	PoolModels.add(_hand, "sleeve", _sleeve)
	_hand.hide()


# --- The visitor ---

func _begin() -> void:
	_soaked = 0.0
	_reach = 0.0
	_goal = Vector2(0.25, 0.3)
	hand_at = Vector3(0.35, 1.0, 1.0)
	_place_hand(0.0)
	_hand.show()
	fact("touch_pool")
	_describe()


func _finish() -> void:
	if held_star != null:
		held_star.put_back()
		held_star = null
	if _wet > 0.3 and is_inside_tree():
		_leave_print(Vector2(clampf(hand_at.x, -1.6, 1.6), 0.0), true)
	in_water = false
	_hand.hide()


func _describe() -> void:
	if held_star != null:
		_station.say_hint("[Q]  Turn it over      [Space]  Put it back")
	else:
		_station.say_hint("[Mouse]  Move your hand      Hold [Space]  Reach down")


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * MOUSE * Settings.mouse_sensitivity
		_move(motion)
	elif held_star != null and event.is_action_pressed(&"extra"):
		held_star.turn_over()
		sound("aquarium_pool_drip", hand_at, -12.0, 1.3)
	elif held_star != null and event.is_action_pressed(&"fire"):
		held_star.put_back()
		held_star = null
		_describe()


## Moves the hand's goal, no farther than an arm can reach.
func _move(by: Vector2) -> void:
	_goal += by
	_goal.x = clampf(_goal.x, -2.2, 2.2)
	_goal.y = clampf(_goal.y, -0.72, 1.2)


func _place_hand(delta: float) -> void:
	var before := hand_at
	var fingers := _goal # The point under the palm.
	var inside := depth_in(fingers) > 0.03
	var height := WATER + 0.012 if inside else RIM + 0.034
	var down := bed(fingers) + 0.075
	if inside and _reach > 0.0:
		height = lerpf(height, down, smoothstep(0.0, 1.0, _reach))
	if held_star != null:
		height = WATER + 0.13
	var goal := Vector3(fingers.x, height, fingers.y)
	hand_at = hand_at.lerp(goal, 1.0 - exp(-9.0 * delta))
	var breath := Vector3(0, sin(Time.get_ticks_msec() * 0.0013) * 0.002, 0)
	# The arm comes from the shoulder.
	var along := Vector3(0.34 - hand_at.x * 0.06, 0.0, 1.0).normalized()
	# Steep enough to clear the rim, wherever the rim is from here.
	var edge := 0.05
	while edge < 1.2 and depth_in(Vector2(hand_at.x, hand_at.z) + Vector2(along.x, along.z) * edge) > 0.0:
		edge += 0.08
	_slope = lerpf(_slope, clampf((RIM + 0.075 - hand_at.y) / (edge + 0.1), 0.2, 1.1), 1.0 - exp(-8.0 * delta))
	along.y = _slope
	var facing := Basis.looking_at(-along.normalized(), Vector3.UP)
	var carried := 1.0 if held_star != null else 0.0
	_roll = move_toward(_roll, carried, delta * 2.6)
	var turn := smoothstep(0.0, 1.0, _roll)
	# Carrying something, the wrist drops so the palm lies flat.
	if turn > 0.0:
		var level := Basis.looking_at(-Vector3(along.x, 0.22, along.z).normalized(), Vector3.UP)
		facing = facing.slerp(level, turn)
	# The wrist is behind the point under the palm.
	_hand.basis = facing * Basis(Vector3.BACK, -PI * 0.94 * turn)
	_hand.position = hand_at + breath + along * 0.075
	var moving := (hand_at - before).length() / maxf(delta, 0.001)
	hand_speed = lerpf(hand_speed, moving, 1.0 - exp(-14.0 * delta))
	var pitch := asin(clampf(along.y, -1.0, 1.0))
	var wanted := -pitch * 12.0 if held_star == null else -2.0
	wanted += _reach * 5.0
	if not inside and held_star == null:
		wanted = -pitch * 11.5
	_curl = lerpf(_curl, wanted, 1.0 - exp(-7.0 * delta))
	var time := Time.get_ticks_msec() * 0.001
	_skin.set_shader_parameter(&"curl", _curl)
	_skin.set_shader_parameter(&"loose", Vector4(sin(time * 0.8), sin(time * 0.66 + 1.0), sin(time * 0.71 + 2.0), sin(time * 0.6 + 3.2)) * 0.55 + Vector4(0.0, 0.5, 0.9, 1.6))


# --- Every moment ---

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _seen or camera.global_position.distance_to(global_position) > AWAKE_WITHIN:
		return
	delta = minf(delta, 0.05)
	var now_in := false
	if _station.in_use():
		_move(_station.stick() * delta * 1.1)
		var reaching := _station.is_held() and held_star == null and depth_in(_goal) > 0.03
		_reach = move_toward(_reach, 1.0 if reaching else 0.0, delta * 2.6)
		_place_hand(delta)
		_follow()
		now_in = hand_at.y < WATER + 0.05 and depth_in(Vector2(hand_at.x, hand_at.z)) > 0.02
		_feel_around(delta)
	if now_in != in_water:
		in_water = now_in
		ripple(Vector2(hand_at.x, hand_at.z), 1.1)
		sound("aquarium_dip" if now_in else "aquarium_pool_drip", hand_at, -12.0, randf_range(0.9, 1.15))
	_calm_down(delta)
	_keep_company(delta)
	_dry(delta)
	for skate: PoolSkate in skates:
		skate.swim(delta)
	for star: PoolStar in stars:
		star.live(delta)
	crab.live(delta)
	for i: int in _anemones.size():
		var at := Vector2(ANEMONES[i][0], ANEMONES[i][1])
		var near := in_water and Vector2(hand_at.x, hand_at.z).distance_to(at) < (0.2 if _reach < 0.3 else 0.27)
		if near:
			if _reach > 0.6:
				felt("anemone")
			_closing[i] = minf(_closing[i] + delta * 3.2, 1.0)
		else:
			_closing[i] = maxf(_closing[i] - delta * 0.14, 0.0)
		_anemones[i].set_shader_parameter(&"closed", smoothstep(0.0, 1.0, _closing[i]))
	for i: int in RINGS:
		ripples[i].z += delta
		if ripples[i].z > 5.0:
			ripples[i].w = 0.0
	_send()


## The eyes follow the hand a little.
func _follow() -> void:
	var eye := Vector3(hand_at.x * 0.8 - 0.04, 1.5, 0.98 + hand_at.z * 0.12)
	var look := Vector3(hand_at.x * 0.88, 0.5, lerpf(0.05, hand_at.z, 0.4))
	_station.aim(global_transform * Transform3D(Basis.looking_at(look - eye), eye))


func _calm_down(delta: float) -> void:
	_touch_wait -= delta
	if in_water and hand_speed > SHY_SPEED:
		fright = minf(fright + delta * 4.0, 1.0)
	else:
		fright = maxf(fright - delta * 0.35, 0.0)
	still_for = still_for + delta if in_water and hand_speed < 0.16 and held_star == null else 0.0
	if in_water:
		_drip -= delta * (1.0 + hand_speed * 9.0)
		if _drip <= 0.0:
			_drip = 1.0
			ripple(Vector2(hand_at.x, hand_at.z - 0.05), clampf(0.25 + hand_speed * 1.3, 0.25, 1.2))
			if hand_speed > 0.6:
				sound("aquarium_dip", hand_at, -22.0 + minf(hand_speed, 2.0) * 4.0, randf_range(1.1, 1.5))
	elif held_star != null or _wet > 0.75:
		_drip -= delta * 0.7
		if _drip <= 0.0 and depth_in(Vector2(hand_at.x, hand_at.z)) > 0.0 and _hand.visible:
			_drip = randf_range(0.5, 1.2)
			ripple(Vector2(hand_at.x, hand_at.z) + Vector2(randf_range(-0.03, 0.03), randf_range(-0.05, 0.02)), 0.5)
			sound("aquarium_pool_drip", hand_at, -18.0, randf_range(0.9, 1.3))


## What the fingers find at the bottom.
func _feel_around(delta: float) -> void:
	if _reach < 0.9 or held_star != null:
		return
	var at := Vector2(hand_at.x, hand_at.z - 0.03)
	for star: PoolStar in stars:
		if star.at.distance_to(at) < 0.11:
			felt("star")
			if star.cling(delta):
				held_star = star
				_reach = 0.0
				star.lift()
				ripple(at, 1.2)
				sound("aquarium_pool_drip", hand_at, -8.0, 0.8)
				_describe()
			return
	for spot: Vector2 in URCHINS:
		if spot.distance_to(at) < 0.12:
			felt("urchin")
	if crab.at.distance_to(at) < 0.12:
		crab.hide_away()
		felt("crab")


# --- The other hand ---

func _keep_company(delta: float) -> void:
	if in_water:
		_soaked += delta
	if _company_left <= 0.0:
		if _soaked > COMPANY_AFTER and fright < 0.2:
			_soaked = -45.0
			_company_left = COMPANY_SECONDS
			_company_from = Vector2(-1.45 if hand_at.x > 0.0 else 1.45, -0.35)
			_company_ring = 0.0
			fact("touch_pool_company")
		return
	_company_left -= delta
	var gone := COMPANY_SECONDS - _company_left
	var at := _company_from + Vector2(sin(gone * 0.45) * 0.28 - signf(_company_from.x) * gone * 0.035, cos(gone * 0.37) * 0.16)
	company = Vector3(at.x, WATER, at.y)
	_company_ring -= delta
	if _company_ring <= 0.0:
		_company_ring = randf_range(0.7, 1.1)
		ripple(at, 1.0 if gone < 1.0 else 0.6)
		sound("aquarium_dip", company, -20.0 if gone > 1.0 else -10.0, randf_range(0.8, 0.95))
	# A quick move and there was never anything there.
	if fright > 0.5:
		_company_left = 0.0
	if _company_left <= 0.0:
		company = Vector3.INF
		_leave_print(Vector2(_company_from.x, -1.0), false)


# --- Wet hands ---

func _dry(delta: float) -> void:
	_wet = 1.0 if in_water else maxf(_wet - delta * 0.06, 0.0)
	_skin.set_shader_parameter(&"wetness", _wet)
	var outside := _station.in_use() and depth_in(Vector2(hand_at.x, hand_at.z)) < 0.0 and hand_speed < 0.12 and held_star == null
	_on_rim = _on_rim + delta if outside else 0.0
	if outside and _on_rim > 0.35 and _on_rim - delta <= 0.35 and _wet > 0.3:
		_leave_print(Vector2(hand_at.x, hand_at.z), true, true)
	for i: int in PRINTS:
		if _print_left[i] > 0.0:
			_print_left[i] -= delta
			_prints[i].set_instance_shader_parameter(&"wet", clampf(_print_left[i] / PRINT_SECONDS, 0.0, 1.0))
			_prints[i].visible = _print_left[i] > 0.0


## Called by the towel.
func dry_off() -> void:
	_wet = 0.0


## A print on the rim nearest a point, or right there.
func _leave_print(at: Vector2, ours: bool, exact := false) -> void:
	if not exact:
		# Walk out from the middle until the water ends.
		var way := Vector2(0, 1) if at.y >= 0.0 else Vector2(0, -1)
		at.y = 0.0
		while depth_in(at) > 0.0:
			at += way * 0.02
		at += way * 0.1
	var made := _prints[_next_print]
	made.position = Vector3(at.x, RIM + 0.0025, at.y)
	made.rotation.y = randf_range(-0.2, 0.2) + (0.0 if at.y >= 0.0 else PI)
	made.scale = Vector3.ONE * (1.0 if ours else 0.8)
	made.set_instance_shader_parameter(&"wet", 1.0)
	made.show()
	_print_left[_next_print] = PRINT_SECONDS
	_next_print = (_next_print + 1) % PRINTS


# --- What the shaders need ---

func _send() -> void:
	var there := global_transform
	var world: Array[Vector4] = []
	for ring: Vector4 in ripples:
		var at := there * Vector3(ring.x, 0, ring.y)
		world.append(Vector4(at.x, at.z, ring.z, ring.w * 0.55))
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"rings", world)
	var shades: Array[Vector4] = []
	for skate: PoolSkate in skates:
		var at := there * skate.position
		var high := skate.position.y - bed(Vector2(skate.position.x, skate.position.z))
		shades.append(Vector4(at.x, at.z, 0.17 + high * 0.35, clampf(0.62 - high * 1.3, 0.12, 0.6)))
	var palm := there * hand_at
	shades.append(Vector4(palm.x, palm.z - 0.05, 0.12, 0.34 if in_water else 0.0))
	shades.append(Vector4(palm.x + 0.02, palm.z + 0.1, 0.1, 0.25 if in_water else 0.0))
	var shell := there * crab.position
	shades.append(Vector4(shell.x, shell.z, 0.05, 0.5))
	var other := there * company if company != Vector3.INF else Vector3.ZERO
	shades.append(Vector4(other.x, other.z, 0.13, 0.22 if company != Vector3.INF else 0.0))
	_sand.set_shader_parameter(&"shades", shades)


func capture() -> Variant:
	var where: Array = []
	for star: PoolStar in stars:
		where.append([star.at.x, star.at.y])
	return {"stars": where, "touched": _touched.keys(), "shell": crab.wearing}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	var where: Array = saved.get("stars", [])
	for i: int in mini(where.size(), stars.size()):
		stars[i].settle(Vector2(where[i][0], where[i][1]))
	_touched.clear()
	for kind: String in saved.get("touched", []):
		_touched[kind] = true
	crab.wear(int(saved.get("shell", 0)))
