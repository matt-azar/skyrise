class_name DinerMoonwatch
extends Prop
## Whatever moves in the painted sky: the satellite that nobody painted, the real
## stars Mel did paint, a falling one, and what little Ruthie has seen up there. It
## stands at the floor's origin and works the sky's shader for everybody.
##
## The satellite crosses every few minutes in about 50 seconds, and tells
## `satellite` when it rises and sets. Radios ask `loudness()`.

signal timed(result: Dictionary)
signal found_star(constellation: Dictionary)
signal sighted(id: String)

const GROUP := &"diner_moonwatch"
const SECONDS := 50.0
const PAUSE := 165.0 # Between two passes.
const FIRST := 35.0
const SPAN := deg_to_rad(86.0) # From the meridian to either horizon.
const HURRY := 1.2 # How much faster it goes high up than low down.
const GOOD := 0.6 # Seconds beside the true time that still go on the chart.
const SKY := "diner_sky"
const DARK := 0.36 # The picture's exposure while every sign is out.
const NIGHT_SECONDS := 64.0
const VOICES: Array[String] = ["lot_1", "lot_2", "lot_3", "lot_4"]
## What Ruthie's notebook lists, in her order, and where: from the floor's origin.
const SIGHTINGS: Array[Dictionary] = [
	{"id": "light", "title": "A light that beeps"},
	{"id": "falling", "title": "A star that falls and gets put back"},
	{"id": "kite", "title": "My kite. It is stuck to the sky", "at": Vector3(2.7, 7.35, -9.3)},
	{"id": "plane", "title": "Skip's airplane", "at": Vector3(-0.9, 7.42, 4.6)},
	{"id": "owl", "title": "An owl who never pays", "at": Vector3(4.78, 3.86, -11.9)},
	{"id": "moths", "title": "Moths, going to the moon", "at": Vector3(4.62, 2.5, -6.9)},
	{"id": "five", "title": "A star with five points", "at": Vector3(4.86, 4.55, -5.4)},
]
const SAID: Dictionary[String, String] = {
	"light": "Ruthie's list: a light that beeps. Seen.",
	"falling": "Ruthie's list: a star that falls and gets put back. Seen.",
	"kite": "A kite, stuck to the sky. That's on Ruthie's list.",
	"plane": "A paper airplane, stuck nose first in the night. That's on Ruthie's list.",
	"owl": "An owl on the roof. That's on Ruthie's list.",
	"moths": "Moths, on their way to the moon. That's on Ruthie's list.",
	"five": "One star has five points. A child painted it. That's on Ruthie's list.",
}

static var _stars: Dictionary = {}

var is_up := false
## Where it crosses the meridian: degrees above the northern horizon.
var altitude := 48.0
## Seconds into the pass at which it crosses the meridian.
var crossing := 25.0
## Seconds since it rose.
var clock := 0.0
var stars_on := true
var is_dark := false

var results: Array = [] # Every pass that was timed.
var constellations: Array = [] # Names found with the telescopes.
var sightings: Array = [] # Ids from SIGHTINGS.
var nights := 0 # How often the stars came out.

var _sky: ShaderMaterial
var _paint: ShaderMaterial
var _next := FIRST
var _light := 0.0
var _starlight := 1.0
var _fade: Tween
var _fall_at := 0.0
var _fall_from := Vector3.UP
var _until_fall := 55.0
var _looked := 0.0
var _looking := ""
var _up_for := 0.0
var _world: WorldEnvironment
var _day: Environment
var _night: Environment
var _crowd: AudioStreamPlayer3D
var _voice: Voice
var _came_out := false


static func of(node: Node) -> DinerMoonwatch:
	return node.get_tree().get_first_node_in_group(GROUP) as DinerMoonwatch if node.is_inside_tree() else null


## The constellations and the stars in them. See data/diner/yard_stars.json.
static func stars() -> Dictionary:
	if _stars.is_empty():
		_stars = JSON.parse_string(FileAccess.get_file_as_string("res://data/diner/yard_stars.json"))
	return _stars


static func way_of(star: Array) -> Vector3:
	return Vector3(star[0], star[1], star[2]).normalized()


static func middle_of(constellation: Dictionary) -> Vector3:
	var sum := Vector3.ZERO
	for star: Array in constellation.stars:
		sum += way_of(star)
	return sum.normalized()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_sky = Blocks.material(SKY) as ShaderMaterial
	_build_stars()
	_build_sightings()
	_crowd = loop("loop_diner_yard_lot", Vector3(-9, 1.5, -1), -60.0, 60.0)
	_crowd.unit_size = 14.0
	_voice = Voice.add_to(self, Vector3(-6, 1.5, -2), -15.0)
	_voice.unit_size = 14.0
	_voice.max_distance = 60.0
	_voice.earshot = 30.0
	_show_satellite(0.0)
	_set_starlight(1.0)
	var watch := Timer.new() # Four times a second is enough for all that waits.
	watch.name = "Watch"
	watch.wait_time = 0.25
	watch.autostart = true
	watch.timeout.connect(_wait.bind(0.25))
	add_child(watch)
	set_process(false)


func capture() -> Variant:
	return {"results": results, "constellations": constellations, "sightings": sightings, "nights": nights, "stars": stars_on}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	results = (saved.get("results", []) as Array).duplicate(true)
	constellations = (saved.get("constellations", []) as Array).duplicate()
	sightings = (saved.get("sightings", []) as Array).duplicate()
	nights = int(saved.get("nights", 0))
	stars_on = bool(saved.get("stars", true))
	_set_starlight(1.0 if stars_on else 0.0)


func _exit_tree() -> void:
	_put_day_back()
	if _sky != null: # The material outlives the floor.
		_sky.set_shader_parameter(&"satellite_light", 0.0)
		_sky.set_shader_parameter(&"starlight", 1.0)


# --- The satellite


## Lets it rise now, or after a few seconds. Does nothing while it is up.
func call_it(seconds := 0.0) -> void:
	if not is_up:
		_next = minf(_next, seconds)
		if seconds <= 0.0:
			_rise()


## Seconds until it rises.
func wait_left() -> float:
	return 0.0 if is_up else maxf(_next, 0.0)


## Which way it is, `at` seconds after it rose.
func way(at := clock) -> Vector3:
	var share := (at - crossing) / (SECONDS / 2.0)
	var angle := atan(share * HURRY) / atan(HURRY) * SPAN
	var high := deg_to_rad(altitude)
	return Vector3(0, sin(high), -cos(high)) * cos(angle) + Vector3.RIGHT * sin(angle)


## How well a radio hears it, from 0 to 1.
func loudness() -> float:
	return clampf(way().y * 1.6, 0.0, 1.0) if is_up else 0.0


## Somebody says it crosses the meridian now. `held` is the share of the time they
## kept it in the ring. Returns {"error", "held", "good", "altitude"}, or empty.
func mark(held := 1.0) -> Dictionary:
	if not is_up:
		return {}
	var result := {"error": snappedf(clock - crossing, 0.1), "held": snappedf(held, 0.01), "altitude": altitude,
			"good": absf(clock - crossing) <= GOOD}
	results.append(result)
	timed.emit(result)
	return result


func count_good() -> int:
	return results.filter(func(one: Dictionary) -> bool: return one.good).size()


func _rise() -> void:
	is_up = true
	clock = 0.0
	altitude = snappedf(randf_range(38.0, 58.0), 0.5)
	crossing = randf_range(22.0, 28.0)
	set_process(true)
	_tell(&"satellite", {"up": true})


func _track_set() -> void:
	is_up = false
	_next = PAUSE
	_show_satellite(0.0)
	_tell(&"satellite", {"up": false})


func _tell(what: StringName, about: Dictionary) -> void:
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(what, about)


func _show_satellite(light: float) -> void:
	_light = light
	_sky.set_shader_parameter(&"satellite", way())
	_sky.set_shader_parameter(&"satellite_light", light)


func _process(delta: float) -> void:
	if is_up:
		clock += delta
		if clock >= SECONDS:
			_track_set()
		else: # It turns end over end, so it brightens and fades.
			_show_satellite(smoothstep(0.02, 0.22, way().y) * (0.8 + 0.3 * sin(clock * 1.9)))
	if _fall_at > 0.0:
		_fall_at = maxf(_fall_at - delta, 0.0)
		var gone := 1.0 - _fall_at / 0.9
		var here := (_fall_from + Vector3(0.3, -0.2, 0) * gone).normalized()
		_paint.set_shader_parameter(&"falling", Vector4(here.x, here.y, here.z, sin(gone * PI) * 1.3))
	if not is_up and _fall_at <= 0.0:
		set_process(false)


# --- The stars


## Turns Mel's stars on or off, as the switch in the store room does.
func switch_stars(on: bool) -> void:
	stars_on = on
	if not is_dark:
		_fade_stars(1.0 if on else 0.0, 3.2)


func starlight() -> float:
	return _starlight


func _fade_stars(to: float, seconds: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_starlight, _starlight, to, seconds).set_trans(Tween.TRANS_SINE)


func _set_starlight(amount: float) -> void:
	_starlight = amount
	_sky.set_shader_parameter(&"starlight", amount)
	_paint.set_shader_parameter(&"starlight", amount)


func _build_stars() -> void:
	var all: Array = []
	for constellation: Dictionary in stars().constellations:
		all.append_array(constellation.stars)
	all.append_array(stars().others)
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/diner/yard_stars.gdshader")
	var card := QuadMesh.new()
	card.size = Vector2(2, 2)
	card.material = _paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = all.size() + 1
	many.custom_aabb = AABB(Vector3(-20, 0, -15), Vector3(25, 7.6, 30))
	for i: int in all.size():
		var way_ := way_of(all[i])
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(way_.x, way_.y, way_.z, 1.5 * pow(10.0, -0.17 * float(all[i][3]))))
	many.set_instance_transform(all.size(), Transform3D.IDENTITY)
	many.set_instance_custom_data(all.size(), Color(0, 1, 0, -1))
	var shown := MultiMeshInstance3D.new()
	shown.name = "Stars"
	shown.multimesh = many
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)


## The constellation at the middle of a view, or empty.
func constellation_at(looking: Vector3, within := 5.0) -> Dictionary:
	var best: Dictionary = {}
	var nearest := deg_to_rad(within)
	for constellation: Dictionary in stars().constellations:
		var away := looking.angle_to(middle_of(constellation))
		if away < nearest:
			nearest = away
			best = constellation
	return best


func find(constellation: Dictionary) -> bool:
	if constellation.name in constellations:
		return false
	constellations.append(constellation.name)
	found_star.emit(constellation)
	return true


## A star falls near where somebody looks.
func fall(near: Vector3) -> void:
	_fall_from = (near + Vector3(-0.15, 0.12, 0)).normalized()
	_fall_at = 0.9
	_paint.set_shader_parameter(&"fall", Vector3(0.3, -0.2, 0))
	set_process(true)


# --- What Ruthie saw


func _build_sightings() -> void:
	var things := BowlingAssembly.new()
	var kite: Vector3 = SIGHTINGS[2].at
	things.prism(PackedVector2Array([Vector2(0, 0.42), Vector2(0.27, 0.12), Vector2(0, -0.42), Vector2(-0.27, 0.12)]), 0.012, kite, "#c4302c r0.8", Vector3(76, 24, 0))
	things.prism(PackedVector2Array([Vector2(0, 0.41), Vector2(0.01, 0.12), Vector2(0.262, 0.12), Vector2(0, 0.0)]), 0.013, kite + Vector3(0, -0.004, 0), "#ecd9a4 r0.8", Vector3(76, 24, 0))
	var tail: Array[Vector3] = [kite + Vector3(0.17, -0.1, 0.38), kite + Vector3(0.24, -0.5, 0.46), kite + Vector3(0.14, -0.9, 0.42), kite + Vector3(0.22, -1.3, 0.5), kite + Vector3(0.16, -1.65, 0.46)]
	things.tube(tail, 0.004, "#e6dcc4 r0.9", 5)
	for i: int in 3:
		things.box(Vector3(0.11, 0.035, 0.012), tail[i + 1], ["#3fb5ac r0.8", "#e8c258 r0.8", "#c4302c r0.8"][i], Vector3(0, 30.0 * i, 32))
	var plane: Vector3 = SIGHTINGS[3].at
	for side: float in [-1.0, 1.0]:
		things.prism(PackedVector2Array([Vector2(0, 0.17), Vector2(side * 0.085, -0.13), Vector2(0, -0.13)]), 0.002, plane, "#efe9da r0.8", Vector3(24, side * 14.0, 0))
	things.prism(PackedVector2Array([Vector2(0, 0.17), Vector2(-0.05, -0.13), Vector2(0, -0.13)]), 0.002, plane + Vector3(0, 0, -0.012), "#dcd4c0 r0.8", Vector3(24, 90, 0))
	var five := PackedVector2Array()
	for i: int in 10:
		five.append(Vector2.from_angle(TAU * i / 10.0 + PI / 2.0 + 0.15) * (0.085 if i % 2 == 0 else 0.036))
	things.prism(five, 0.006, SIGHTINGS[6].at, "#fff3c0 r0.6 g1.4", Vector3(0, -90, 0))
	part(things.build(), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func count_seen() -> int:
	return sightings.size()


func sight(id: String) -> void:
	if id in sightings:
		return
	sightings.append(id)
	Captions.say(self, SAID[id] if sightings.size() < SIGHTINGS.size() else "That's all of Ruthie's list. Sit down somewhere and look up.")
	sound("diner_yard_pencil", to_local(DinerYard.player_of(self).global_position), -16.0)
	sighted.emit(id)


## What the player looks at, a few times a second.
func _watch_eyes(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var player := DinerYard.player_of(self)
	if camera == null or player == null:
		return
	var eye := to_local(camera.global_position)
	var ahead := -(global_basis.inverse() * camera.global_basis).z
	var outside := eye.x < 5.0 and eye.y > 0.0 and eye.y < 7.6 and not (absf(eye.x) < 2.6 and eye.z > -3.0 and eye.z < 1.3)
	_up_for = _up_for + delta if outside and ahead.y > 0.2 and _is_settled(player) else 0.0
	if not outside:
		_looking = ""
		return
	_until_fall -= delta
	if _until_fall <= 0.0 and ahead.y > 0.3:
		_until_fall = randf_range(70.0, 140.0)
		fall(ahead)
	var now := ""
	if _fall_at > 0.0 and ahead.angle_to(_fall_from) < 0.6:
		sight("falling")
	elif is_up and _light > 0.35 and ahead.angle_to(way()) < 0.14 and _is_clear(camera, eye + way() * 9.0):
		now = "light"
	else:
		for sighting: Dictionary in SIGHTINGS:
			if sighting.has("at") and sighting.id not in sightings:
				var to: Vector3 = sighting.at - eye
				if to.length() < 15.0 and ahead.angle_to(to) < 0.1 and _is_clear(camera, sighting.at):
					now = sighting.id
	_looked = _looked + delta if now == _looking and not now.is_empty() else 0.0
	_looking = now
	if _looked >= 0.7:
		sight(now)


## True while somebody sits or lies down, but not while they work at a telescope.
func _is_settled(player: Player) -> bool:
	return player.seat != null or (player.station != null and not player.station.get_parent() is DinerYardScopes)


## True if nothing solid is before a point, or before the painted sky on the way to it.
func _is_clear(camera: Camera3D, point: Vector3) -> bool:
	var player := DinerYard.player_of(self)
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, to_global(point), 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.position as Vector3).distance_to(to_global(point)) < 0.6:
		return true
	var at := to_local(hit.position)
	return at.y > 7.3 or at.x < -19.7 or absf(at.z) > 14.6 or (at.x > 4.7 and at.y > 3.6)


func _wait(delta: float) -> void:
	if not is_up:
		_next -= delta
		if _next <= 0.0:
			_rise()
	_watch_eyes(delta)
	if _up_for > 3.0 and not is_dark and may_come_out():
		come_out()


# --- When the stars come out


## True once somebody has earned it, and not again until they come back.
func may_come_out() -> bool:
	return not _came_out and (count_good() >= 3 or sightings.size() >= SIGHTINGS.size())


## Every sign goes dark, and for a minute the stars are as bright as they were that
## night. `dark` tells the signs. The picture darkens too, since baked light can't.
func come_out() -> void:
	if is_dark:
		return
	is_dark = true
	nights += 1
	_came_out = true
	_tell(&"dark", {"on": true})
	sound("diner_yard_stars_out", Vector3(0, 5, 2), 2.0)
	if _night == null:
		for node: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			_world = node as WorldEnvironment
			break
		if _world != null and _world.environment != null:
			_day = _world.environment
			_night = _day.duplicate() as Environment
			_world.environment = _night
	_fade_stars(9.0, 7.0)
	var show_ := create_tween()
	if _night != null:
		show_.tween_property(_night, ^"tonemap_exposure", _day.tonemap_exposure * DARK, 2.0)
	_crowd.play()
	create_tween().tween_property(_crowd, ^"volume_db", -13.0, 8.0).from(-40.0)
	for i: int in VOICES.size():
		get_tree().create_timer(9.0 + i * 11.0, false).timeout.connect(func() -> void:
			if is_dark:
				_voice.speak("diner_yard/" + VOICES[i]))
	call_it(12.0)
	get_tree().create_timer(NIGHT_SECONDS, false).timeout.connect(_go_in)


func _go_in() -> void:
	if not is_dark:
		return
	is_dark = false
	_fade_stars(1.0 if stars_on else 0.0, 5.0)
	var quiet := create_tween()
	quiet.tween_property(_crowd, ^"volume_db", -50.0, 5.0)
	quiet.tween_callback(_crowd.stop)
	if _night != null:
		var light := create_tween()
		light.tween_property(_night, ^"tonemap_exposure", _day.tonemap_exposure, 3.0)
		light.tween_callback(_put_day_back)
	_tell(&"dark", {"on": false})


func _put_day_back() -> void:
	if _night != null and is_instance_valid(_world) and _world.environment == _night:
		_world.environment = _day
	_night = null
