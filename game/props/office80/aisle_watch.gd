class_name Office80AisleWatch
extends Node3D
## Runs every aisle light on the floor. Fixtures come on near the player and go
## off a while after. Only the nearest few cast real light; the rest just glow.
##
## Once in a few minutes, somewhere far off, a row comes on by itself, one after
## another at a walking pace, and stops.

const MOST_LIGHTS := 4
const HOLD := 14.0 # Seconds a fixture stays on after the player leaves.
const BEYOND := 2.0 # How far past its end a fixture notices somebody.
const ASIDE := 1.25 # And to the side: an aisle, not the next one.
const SHY := 9.0 # No fixture comes on by itself closer than this.
const WALK := 1.25 # Meters a second.
const START := 0.85 # Seconds a tube stutters before it holds.
const STUTTER: Array[float] = [0.4, 0.0, 0.0, 0.9, 0.0, 0.4, 0.0, 0.0, 1.0, 0.4, 0.0, 1.0]

static var _watch: Office80AisleWatch

var fixtures: Array[Fixture] = []
## Seconds until the far lights come on by themselves.
var quiet := 0.0

var _lights: Array[OmniLight3D] = []
var _hum: AudioStreamPlayer3D
var _player: Player
var _since := 0.0
var _path: Array[Fixture] = []
var _next := 0.0


class Fixture:
	var place := Vector3.ZERO
	var along := Vector3.RIGHT
	var half := 1.5
	var on := false
	var hold := 0.0
	var age := 0.0
	var glow := 0.0
	var owner: Office80AisleLight
	var number := 0

	func notices(who: Vector3) -> bool:
		var way := who - place
		if way.y > 0.5 or way.y < -5.0:
			return false
		way.y = 0.0
		var far := absf(way.dot(along))
		return far < half + BEYOND and (way - along * way.dot(along)).length() < ASIDE


static func of(light: Office80AisleLight) -> Office80AisleWatch:
	if not is_instance_valid(_watch) or _watch.is_queued_for_deletion() or not _watch.is_inside_tree():
		_watch = Office80AisleWatch.new()
		_watch.name = "Watch"
		light.add_child(_watch)
	return _watch


static func forget(light: Office80AisleLight) -> void:
	if is_instance_valid(_watch):
		_watch.fixtures = _watch.fixtures.filter(func(fixture: Fixture) -> bool: return fixture.owner != light)
		_watch._path.clear()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	quiet = randf_range(100.0, 200.0)
	for i: int in MOST_LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = Color("fff0d2")
		light.omni_range = 5.2
		light.omni_attenuation = 1.2
		light.light_specular = 0.25
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.visible = false
		add_child(light)
		_lights.append(light)
	Sounds.set_up()
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = Sounds.stream("loop_office80_tube_hum")
	_hum.bus = Sounds.ROOM_BUS
	_hum.volume_db = -20.0
	_hum.max_distance = 9.0
	add_child(_hum)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
		return
	_since += delta
	var busy := fixtures.any(func(fixture: Fixture) -> bool: return fixture.on and fixture.age < START)
	if _since < (0.03 if busy else 0.1):
		return
	watch(_since, _player.global_position)
	_since = 0.0
	_shine(_player.global_position)


## One step of the logic, without lights or pictures. Returns what changed.
func watch(delta: float, who: Vector3) -> Array[Fixture]:
	var changed: Array[Fixture] = []
	for fixture: Fixture in fixtures:
		if fixture.notices(who):
			fixture.hold = HOLD
			if not fixture.on:
				_switch(fixture, true)
				changed.append(fixture)
		if not fixture.on:
			continue
		fixture.age += delta
		fixture.hold -= delta
		fixture.glow = 1.0 if fixture.age >= START else STUTTER[int(fixture.age / START * STUTTER.size())]
		if fixture.hold <= 0.0:
			_switch(fixture, false)
			changed.append(fixture)
	changed.append_array(_wander(delta, who))
	return changed


## The fixtures that get a real light: those that are lit, nearest first.
func nearest_lit(who: Vector3) -> Array[Fixture]:
	var lit := fixtures.filter(func(fixture: Fixture) -> bool: return fixture.on)
	lit.sort_custom(func(a: Fixture, b: Fixture) -> bool:
		return a.place.distance_squared_to(who) < b.place.distance_squared_to(who))
	return lit.slice(0, MOST_LIGHTS)


## A row of fixtures well away from the player, in walking order.
func far_row(who: Vector3) -> Array[Fixture]:
	var rows: Dictionary[Vector3i, Array] = {}
	for fixture: Fixture in fixtures:
		var side := fixture.place - fixture.along * fixture.place.dot(fixture.along)
		var key := Vector3i((side * 2.0).round())
		if not rows.has(key):
			rows[key] = []
		rows[key].append(fixture)
	var possible: Array[Array] = []
	for key: Vector3i in rows:
		var row: Array = rows[key]
		if row.size() >= 2 and row.all(func(fixture: Fixture) -> bool:
				return not fixture.on and fixture.place.distance_to(who) > SHY):
			possible.append(row)
	var found: Array[Fixture] = []
	if possible.is_empty():
		return found
	found.assign(possible.pick_random())
	found.sort_custom(func(a: Fixture, b: Fixture) -> bool: return a.place.dot(a.along) < b.place.dot(a.along))
	if randf() < 0.5:
		found.reverse()
	return found


func _wander(delta: float, who: Vector3) -> Array[Fixture]:
	var changed: Array[Fixture] = []
	quiet -= delta
	if _path.is_empty():
		if quiet > 0.0:
			return changed
		_path = far_row(who)
		quiet = randf_range(140.0, 320.0) if not _path.is_empty() else 20.0
		if _path.size() > 3: # It doesn't always get to the end.
			_path = _path.slice(0, randi_range(3, _path.size()))
		_next = 0.0
		return changed
	_next -= delta
	if _next > 0.0:
		return changed
	var fixture := _path.pop_front() as Fixture
	if fixture.place.distance_to(who) < SHY:
		_path.clear() # Not with somebody there.
		return changed
	if not fixture.on:
		_switch(fixture, true)
		fixture.hold = 6.5
		changed.append(fixture)
	if not _path.is_empty():
		_next = fixture.place.distance_to(_path[0].place) / WALK
	return changed


func _switch(fixture: Fixture, on: bool) -> void:
	fixture.on = on
	fixture.age = 0.0
	fixture.glow = 0.0
	if is_instance_valid(fixture.owner):
		fixture.owner.show_glow(fixture.number, 0.0)
		if is_inside_tree():
			Sounds.play(self, "office80_tube_start" if on else "office80_relay_clack", fixture.place, -7.0, randf_range(0.93, 1.07))


func _shine(who: Vector3) -> void:
	for fixture: Fixture in fixtures:
		if fixture.on and is_instance_valid(fixture.owner):
			fixture.owner.show_glow(fixture.number, fixture.glow)
	var lit := nearest_lit(who)
	for i: int in MOST_LIGHTS:
		_lights[i].visible = i < lit.size() and lit[i].glow > 0.05
		if _lights[i].visible:
			_lights[i].position = lit[i].place - Vector3.UP * 0.35
			_lights[i].light_energy = 1.5 * lit[i].glow
	if lit.is_empty():
		_hum.stop()
	else:
		_hum.position = lit[0].place
		if not _hum.playing:
			_hum.play()
