class_name Shoal
extends Node3D
## Some animals of one kind in a tank, drawn together.
##
## Schools follow the wake of a leader nobody sees, so nobody has to look at
## its neighbors. The rest are Swimmers. ShoalHabits says how each kind lives.
## In the group "sea_life": ask `positions()` or `in_view(camera)`.

const GROUP := &"sea_life"
const SKIN := preload("res://game/props/aquarium/fish.gdshader")
const STRIDE := 16 ## Numbers for each animal: a transform and four of our own.
const TURNS := 4 ## Each fish in a school steers on one frame in this many.
const WAKE := 96 ## Points kept behind a leader.
const WAKE_GAP := 0.12
const FAR := 11.0 ## Farther from the tank than this, they move every other frame.

var tank: Tank
var species := ""
var count := 0
var habit: ShoalHabits
var mood: ShoalMood
var bed: ShoalBed
## Each animal, except in a school.
var swimmers: Array[Swimmer] = []
## Somebody else who may tell an animal what to do. Gets the swimmer and its number, a few
## times a second, and gives true if it has told it.
var minder := Callable()
## Where a visitor's light is in the water, for a school to gather around, or INF.
var lure := Vector3.INF
## 0 to 1. How much they care for it. They crowd closer as it grows.
var keen := 0.0

var _diet: Array = []
var _length := 1.0
var _many := MultiMesh.new()
var _skin: ShaderMaterial
var _numbers := PackedFloat32Array()
var _dice := RandomNumberGenerator.new()
var _clock := 0.0
var _saved_up := 0.0
var _turn := 0

# A leader and its wake.
var _guide: Swimmer
var _wake := PackedVector3Array()
var _wake_right := PackedVector3Array()
var _wake_head := 0
var _wake_part := 0.0
var _stretch := 1.0
var _snug := 1.0
var _circling := false
var _circle := Vector3.ZERO
var _mode_left := 20.0
var _hiding := 0.0
var _food: Morsel

# A school, one entry for each fish.
var _at := PackedVector3Array()
var _going := PackedVector3Array()
var _wanted := PackedVector3Array()
var _slots := PackedVector3Array()
var _own := PackedFloat32Array()
var _phases := PackedFloat32Array()

var _stones: Array[MeshInstance3D] = []
var _carried: MeshInstance3D
var _carrier: Swimmer


func _init(new_tank: Tank, new_species: String, new_count: int) -> void:
	tank = new_tank
	species = new_species
	count = new_count
	name = new_species.to_pascal_case()


func _ready() -> void:
	add_to_group(GROUP)
	if not FishShapes.has(species):
		set_process(false)
		return
	habit = ShoalHabits.new(species)
	mood = ShoalMood.of(tank)
	bed = ShoalBed.of(tank)
	tank.startled.connect(_on_startled)
	var facts: Dictionary = SeaLife.species()[species]
	_diet = facts.diet
	_length = facts.length
	_dice.seed = hash(tank.tank_id + species)
	_skin = tank.wet(SKIN, FishShapes.skin(species))
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_custom_data = true
	_many.mesh = FishShapes.mesh(species)
	_many.instance_count = count
	_numbers.resize(count * STRIDE)
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = _many
	drawn.material_override = _skin
	drawn.custom_aabb = tank.water
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(drawn)
	if habit.style == ShoalHabits.Style.SCHOOL or habit.style == ShoalHabits.Style.FORMATION:
		_start_guide()
	if habit.style == ShoalHabits.Style.SCHOOL:
		_start_school()
	else:
		for i: int in count:
			swimmers.append(_new_swimmer(i))
	# So nobody sees them take their places.
	for i: int in 24:
		_advance(0.12)
	_many.buffer = _numbers


## Where each of them is, in the tank's own space.
func positions() -> PackedVector3Array:
	if habit != null and habit.style == ShoalHabits.Style.SCHOOL:
		return _at
	var result := PackedVector3Array()
	for swimmer: Swimmer in swimmers:
		result.append(swimmer.at)
	return result


## Whether a camera has one of them in front of it, no farther than `reach`.
func in_view(camera: Camera3D, reach := 12.0) -> bool:
	var origin := tank.global_position
	for at: Vector3 in positions():
		if camera.global_position.distance_to(origin + at) < reach and camera.is_position_in_frustum(origin + at):
			return true
	return false


func _process(delta: float) -> void:
	if not tank.awake:
		return
	delta = minf(delta, 0.1)
	mood.tick(delta)
	_saved_up += delta
	_turn += 1
	if _turn % 2 == 1 and mood.face != Vector3.INF and mood.face.distance_squared_to(mood.eye) > FAR * FAR:
		return
	_advance(minf(_saved_up, 0.12))
	_saved_up = 0.0
	_many.buffer = _numbers


func _advance(delta: float) -> void:
	_clock += delta
	if habit.pales:
		_skin.set_shader_parameter(&"pale", mood.rest)
	match habit.style:
		ShoalHabits.Style.SCHOOL:
			_lead(delta)
			_move_school(delta)
		ShoalHabits.Style.FORMATION:
			_lead(delta)
			_swap_places(delta)
			_move_swimmers(delta)
		_:
			_move_swimmers(delta)


func _on_startled(at: Vector3) -> void:
	if _guide != null and _guide.at.distance_to(at) < 4.0:
		_hiding = 5.0
	for swimmer: Swimmer in swimmers:
		var away := swimmer.at.distance_to(at)
		if away > 3.2 or habit.style == ShoalHabits.Style.CRAWL:
			continue
		_stop_watching(swimmer)
		if _dice.randf() < habit.brave and away > 0.7:
			swimmer.doing = Swimmer.Doing.LOOK
			swimmer.goal = tank.keep_in(at, habit.margin + 0.05)
			swimmer.face = at
			swimmer.left = _dice.randf_range(4.0, 7.0)
		else:
			swimmer.doing = Swimmer.Doing.FLEE
			swimmer.face = Vector3.INF
			swimmer.goal = swimmer.home if habit.style == ShoalHabits.Style.HOME \
					else tank.keep_in(swimmer.at + (swimmer.at - at).normalized() * 1.8, habit.margin)
			swimmer.left = 1.6


# --- Swimmers ---

func _new_swimmer(number: int) -> Swimmer:
	var made := Swimmer.new()
	made.own = _dice.randf()
	made.size = 0.9 + 0.2 * made.own
	made.phase = _dice.randf() * TAU
	made.yaw = _dice.randf_range(-PI, PI)
	made.breath = _dice.randf_range(25.0, 60.0)
	made.think = _dice.randf() * 0.3
	made.at = _somewhere()
	match habit.style:
		ShoalHabits.Style.LOOP:
			var angle := TAU * number / count
			made.at = tank.keep_in(_loop_at(angle), habit.margin)
			made.yaw = angle_of(_loop_at(angle + 0.1) - _loop_at(angle))
		ShoalHabits.Style.HOME:
			var homes: Array = (tank.facts.get("homes", {}) as Dictionary).get(species, [])
			made.home = SeaLife.vector(homes[number % homes.size()]) if not homes.is_empty() else _somewhere()
			made.home = tank.keep_in(made.home, habit.margin) if habit.stray == 0.0 else _over(made.home)
			made.at = made.home + _any_way() * habit.stray * 0.5
			if species == "moray":
				made.yaw = _outward(made.home)
		ShoalHabits.Style.FORMATION:
			made.at = _guide.at - _guide.way() * 0.8 * number
			made.yaw = _guide.yaw
		ShoalHabits.Style.CRAWL:
			made.at.y = bed.sand(made.at.x, made.at.z)
	made.goal = made.at
	return made


static func angle_of(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


## The way to turn at home, to look out through the glass.
func _outward(from: Vector3) -> float:
	var outs: Dictionary[String, Vector3] = {"north": Vector3.FORWARD, "south": Vector3.BACK, "west": Vector3.LEFT, "east": Vector3.RIGHT}
	var glass: Array = tank.facts.glass
	return angle_of(outs[glass[0]] if not glass.is_empty() else tank.water.get_center() - from)


func _any_way() -> Vector3:
	return Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-0.6, 0.6), _dice.randf_range(-1, 1))


## Lifts a goal over what stands there.
func _over(at: Vector3) -> Vector3:
	at.y = maxf(at.y, minf(bed.top(at.x, at.z) + habit.margin * 1.2, tank.water.end.y - habit.margin))
	return tank.keep_in(at, habit.margin)


## A place in the part of the tank this kind likes. Lower at rest.
func _somewhere() -> Vector3:
	var size := tank.water.size
	var top := lerpf(habit.high, habit.low + 0.1, mood.rest)
	var at := tank.water.position + size * Vector3(_dice.randf(), _dice.randf_range(habit.low, maxf(top, habit.low)), _dice.randf())
	if habit.style == ShoalHabits.Style.CRAWL:
		for i: int in 12:
			if bed.is_bare(at.x, at.z):
				break
			at.x = tank.water.position.x + tank.water.size.x * _dice.randf_range(0.15, 0.85)
			at.z = tank.water.position.z + tank.water.size.z * _dice.randf_range(0.05, 0.95)
	return tank.keep_in(_over(at), habit.margin * 1.25)


## A long tilted ring through the tank. Where a tunnel lies on the bottom, only
## the side by the glass dips down in front of it.
func _loop_at(angle: float) -> Vector3:
	var water := tank.water
	var middle := water.get_center()
	var wide := maxf(water.size.x / 2.0 - habit.margin * 1.7 - 0.35, 0.4)
	var deep := maxf(water.size.z / 2.0 - habit.margin * 1.5 - 0.35, 0.4)
	var wander := sin(_clock * 0.05 + angle) * 0.5 + 0.5
	var low := water.position.y + water.size.y * habit.low
	var high := water.position.y + water.size.y * lerpf(habit.low + 0.08, habit.high, wander)
	var dip := smoothstep(0.45, 1.0, -sin(angle))
	if tank.hollows.is_empty():
		dip = 0.5 + 0.5 * sin(angle + _clock * 0.03)
	else:
		high = maxf(high, tank.hollows[0].end.y + habit.margin + 0.6)
	return Vector3(middle.x + cos(angle) * wide, lerpf(high, low, dip * (0.75 + 0.25 * wander)), middle.z + sin(angle) * deep)


func _loop_angle(at: Vector3) -> float:
	var middle := tank.water.get_center()
	var wide := maxf(tank.water.size.x / 2.0 - habit.margin * 1.7 - 0.35, 0.4)
	var deep := maxf(tank.water.size.z / 2.0 - habit.margin * 1.5 - 0.35, 0.4)
	return atan2((at.z - middle.z) / deep, (at.x - middle.x) / wide)


func _move_swimmers(delta: float) -> void:
	for number: int in swimmers.size():
		var swimmer := swimmers[number]
		swimmer.left -= delta
		swimmer.think -= delta
		swimmer.bite -= delta
		swimmer.breath -= delta
		if swimmer.think <= 0.0:
			swimmer.think = 0.22
			if not minder.is_valid() or not bool(minder.call(swimmer, number)):
				_decide(swimmer)
		_steer(swimmer, number)
		if habit.style == ShoalHabits.Style.CRAWL:
			_crawl(swimmer, delta)
		elif species == "moray":
			_slide(swimmer, delta)
		else:
			swimmer.move(delta, habit, tank)
			if habit.stray > 0.0:
				swimmer.at = tank.keep_in(bed.clear(swimmer.at, habit.margin * 0.8, delta * 0.5), habit.margin)
		_write(number, swimmer)
	if habit.hunter:
		mood.hunts[species] = positions()
	if habit.gift:
		_carry()


## Picks something to do, a few times a second.
func _decide(swimmer: Swimmer) -> void:
	var rested := mood.rest > 0.6
	if species == "moray":
		_mind_the_hole(swimmer)
		return
	if swimmer.doing == Swimmer.Doing.FLEE and swimmer.left > 0.0:
		return
	if not _diet.is_empty() and not tank.morsels.is_empty():
		var morsel := tank.nearest_morsel(swimmer.at, _diet)
		var reach := INF if habit.style != ShoalHabits.Style.HOME else 1.6 if species == "clownfish" else 3.5
		if morsel != null and morsel.at.distance_to(swimmer.home if reach < INF else swimmer.at) < reach:
			_stop_watching(swimmer)
			swimmer.doing = Swimmer.Doing.EAT
			swimmer.goal = morsel.at
			swimmer.left = 1.0
			var mouth := swimmer.at + swimmer.way() * _length * 0.42
			if swimmer.bite <= 0.0 and mouth.distance_to(morsel.at) < 0.12 + _length * 0.28:
				morsel.eat()
				swimmer.bite = _dice.randf_range(0.7, 1.6)
				# Past it and around again, so that they all get a turn.
				swimmer.goal = tank.keep_in(swimmer.at + swimmer.way() * 0.5 + _any_way() * 0.5, habit.margin)
				swimmer.think = 0.7
			return
	if swimmer.doing == Swimmer.Doing.WATCH:
		if swimmer.left <= 0.0 or mood.still <= 0.0:
			_stop_watching(swimmer)
		return
	if swimmer.doing == Swimmer.Doing.LOOK and swimmer.left > 0.0:
		return
	if habit.curious > 0.0 and not rested and mood.watchers < mood.watchers_wanted() \
			and swimmer.at.distance_to(mood.face) < 5.0 and _dice.randf() < habit.curious * 0.12:
		mood.watchers += 1
		swimmer.doing = Swimmer.Doing.WATCH
		var side := (mood.face - mood.eye).cross(Vector3.UP).normalized() * _dice.randf_range(-0.45, 0.45)
		swimmer.goal = tank.keep_in(mood.face + side + Vector3(0, _dice.randf_range(-0.2, 0.05), 0), habit.margin + 0.04)
		swimmer.left = _dice.randf_range(9.0, 16.0)
		return
	if habit.breathes and swimmer.doing != Swimmer.Doing.BREATHE and swimmer.breath <= 0.0:
		swimmer.doing = Swimmer.Doing.BREATHE
		swimmer.goal = tank.keep_in(Vector3(swimmer.at.x, tank.water.end.y, swimmer.at.z) + swimmer.way() * Vector3(3, 0, 3), habit.margin)
		swimmer.goal.y = tank.water.end.y - 0.06
		swimmer.left = 45.0
	if swimmer.doing == Swimmer.Doing.BREATHE:
		if swimmer.at.y > tank.water.end.y - habit.margin - 0.12:
			swimmer.left = minf(swimmer.left, 5.0)
		if swimmer.left <= 0.0:
			swimmer.breath = _dice.randf_range(70.0, 140.0)
			swimmer.doing = Swimmer.Doing.ROAM
			swimmer.goal = _somewhere()
			swimmer.left = 20.0
		return
	if swimmer.doing != Swimmer.Doing.ROAM:
		swimmer.doing = Swimmer.Doing.ROAM
		swimmer.face = Vector3.INF
		swimmer.left = 0.0
	if habit.style == ShoalHabits.Style.LOOP or habit.style == ShoalHabits.Style.FORMATION:
		return
	if swimmer.left <= 0.0 or (swimmer.pace > 0.0 and swimmer.at.distance_to(swimmer.goal) < 0.15 + habit.margin * 0.4):
		if swimmer.pace > 0.0 and _dice.randf() < habit.pause:
			swimmer.pace = 0.0
			swimmer.goal = swimmer.at
			swimmer.left = _dice.randf_range(2.0, 6.0)
			return
		swimmer.pace = habit.speed * _dice.randf_range(0.6, 1.15)
		swimmer.left = _dice.randf_range(6.0, 16.0)
		if habit.style == ShoalHabits.Style.HOME:
			var far := habit.stray * lerpf(1.0, 0.15, mood.rest) * (2.2 if _dice.randf() < 0.12 else 1.0)
			swimmer.goal = _over(swimmer.home + _any_way() * far)
		else:
			swimmer.goal = _somewhere()


## Turns what it is doing into a place to go and a pace.
func _steer(swimmer: Swimmer, number: int) -> void:
	var calm := lerpf(1.0, habit.drowsy, mood.rest)
	match swimmer.doing:
		Swimmer.Doing.EAT:
			swimmer.pace = habit.speed * 2.0
		Swimmer.Doing.FLEE:
			swimmer.pace = habit.speed * 4.0
		Swimmer.Doing.LOOK:
			swimmer.pace = habit.speed * 1.2 * swimmer.hurry
		Swimmer.Doing.WATCH:
			swimmer.pace = habit.speed
			swimmer.face = mood.eye
		Swimmer.Doing.BREATHE:
			swimmer.pace = habit.speed
		_:
			match habit.style:
				ShoalHabits.Style.LOOP:
					var angle := _loop_angle(swimmer.at)
					# They spread out along the ring.
					var gap := 0.0
					if count > 1:
						gap = angle_difference(angle, _loop_angle(swimmers[(number + 1) % count].at) - TAU / count * (1.0 if number == 0 else -1.0))
					swimmer.pace = habit.speed * calm * (1.0 + clampf(gap, -1.0, 1.0) * 0.2)
					if swimmer.pace < 0.03:
						# Asleep on the sand.
						swimmer.pace = 0.12 if swimmer.at.y > maxf(tank.water.position.y, bed.top(swimmer.at.x, swimmer.at.z) - habit.margin * 0.3) + habit.margin + 0.02 else 0.0
						swimmer.goal = swimmer.at + swimmer.way() * Vector3(0.6, 0, 0.6) + Vector3.DOWN * (0.3 if swimmer.pace > 0.0 else 0.0)
						if swimmer.pace == 0.0:
							swimmer.goal = swimmer.at
					else:
						swimmer.goal = _over(_loop_at(angle + 0.62))
				ShoalHabits.Style.FORMATION:
					var slot := _slots[number]
					var wake := _wake_at(slot.z)
					swimmer.goal = wake + _guide.way() * 0.9 + _wake_right[_wake_index(slot.z)] * slot.x + Vector3.UP * slot.y
					var behind := (wake - swimmer.at).dot(_guide.way())
					swimmer.pace = _guide.speed * clampf(1.0 + behind * 0.7, 0.5, 1.8)
				_:
					if swimmer.pace > 0.0 and mood.rest > 0.0:
						swimmer.pace = minf(swimmer.pace, maxf(habit.speed * calm, 0.03))
					if mood.rest > 0.6 and swimmer.goal.y > swimmer.at.y and habit.style == ShoalHabits.Style.ROAM:
						swimmer.goal.y = swimmer.at.y - 0.1


## The moray stays in its hole with its head out, and leans out for food.
func _mind_the_hole(swimmer: Swimmer) -> void:
	var out := _outward(swimmer.home)
	var way := Vector3(-sin(out), 0, -cos(out))
	var reach := 0.0
	if swimmer.doing == Swimmer.Doing.FLEE and swimmer.left > 0.0:
		reach = -0.16
	else:
		swimmer.doing = Swimmer.Doing.ROAM
		var morsel := tank.nearest_morsel(swimmer.at, _diet)
		if morsel != null:
			reach = 0.3
			var mouth := swimmer.at + swimmer.way() * _length * 0.5
			if swimmer.bite <= 0.0 and mouth.distance_to(morsel.at) < 0.8:
				morsel.eat()
				swimmer.bite = 1.4
	swimmer.goal = swimmer.home + way * (reach + 0.04 * sin(_clock * 0.21))


## It slides along the hole without turning, so it does not use `move`.
func _slide(swimmer: Swimmer, delta: float) -> void:
	var before := swimmer.at
	swimmer.at = tank.keep_in(swimmer.at.lerp(swimmer.goal, minf(delta * (4.0 if swimmer.doing == Swimmer.Doing.FLEE else 0.9), 1.0)), habit.margin)
	swimmer.yaw = _outward(swimmer.home) + 0.07 * sin(_clock * 0.17)
	swimmer.pitch = 0.05 + 0.04 * sin(_clock * 0.31)
	swimmer.phase = fposmod(swimmer.phase + delta * habit.strokes, TAU)
	swimmer.beat = lerpf(swimmer.beat, 0.12 + minf(before.distance_to(swimmer.at) / maxf(delta, 0.001), 0.6), minf(delta * 2.0, 1.0))


## Crabs push along the sand and stop to dig.
func _crawl(swimmer: Swimmer, delta: float) -> void:
	var to := swimmer.goal - swimmer.at
	var off := angle_difference(swimmer.yaw, angle_of(to)) if swimmer.pace > 0.0 else 0.0
	swimmer.yaw_rate = lerpf(swimmer.yaw_rate, clampf(off, -habit.turn, habit.turn), minf(delta * 2.0, 1.0))
	swimmer.yaw += swimmer.yaw_rate * delta
	var push := 0.6 + 0.4 * sin(_clock * 2.3 + swimmer.own * 9.0)
	swimmer.speed = lerpf(swimmer.speed, swimmer.pace * lerpf(1.0, habit.drowsy, mood.rest) * push * (0.2 if absf(off) > 0.6 else 1.0), minf(delta * 3.0, 1.0))
	var next := swimmer.at + Vector3(-sin(swimmer.yaw), 0, -cos(swimmer.yaw)) * swimmer.speed * delta
	next = tank.keep_in(next, habit.margin)
	var nose := next + swimmer.way() * 0.2
	if not bed.is_bare(nose.x, nose.z) and bed.is_bare(swimmer.at.x, swimmer.at.z):
		# Something is in the way. Turn on the spot and try elsewhere.
		next = swimmer.at
		if swimmer.left > 1.0:
			swimmer.goal = _somewhere()
			swimmer.left = 1.0
	swimmer.at = Vector3(next.x, move_toward(swimmer.at.y, bed.sand(next.x, next.z), delta * 0.1), next.z)
	swimmer.pitch = 0.02 * sin(_clock * 2.3 + swimmer.own * 9.0) * (1.0 if swimmer.pace > 0.0 else 0.2)
	swimmer.beat = 0.3


func _stop_watching(swimmer: Swimmer) -> void:
	if swimmer.doing == Swimmer.Doing.WATCH:
		mood.watchers -= 1
		swimmer.doing = Swimmer.Doing.ROAM
		swimmer.left = 0.0
	swimmer.face = Vector3.INF


func _write(number: int, swimmer: Swimmer) -> void:
	var lean := clampf(-swimmer.yaw_rate * habit.bank, -0.45, 0.45)
	var turned := Basis.from_euler(Vector3(swimmer.pitch, swimmer.yaw, -lean)).scaled(Vector3.ONE * swimmer.size)
	var i := number * STRIDE
	_numbers[i] = turned.x.x
	_numbers[i + 1] = turned.y.x
	_numbers[i + 2] = turned.z.x
	_numbers[i + 3] = swimmer.at.x
	_numbers[i + 4] = turned.x.y
	_numbers[i + 5] = turned.y.y
	_numbers[i + 6] = turned.z.y
	_numbers[i + 7] = swimmer.at.y
	_numbers[i + 8] = turned.x.z
	_numbers[i + 9] = turned.y.z
	_numbers[i + 10] = turned.z.z
	_numbers[i + 11] = swimmer.at.z
	_numbers[i + 12] = swimmer.phase
	_numbers[i + 13] = swimmer.beat
	# The tail trails to the outside of a turn.
	_numbers[i + 14] = clampf(swimmer.yaw_rate, -1.2, 1.2) * 0.42
	_numbers[i + 15] = swimmer.own


## Whoever looks out at the player brings a stone, and leaves it by the glass.
func _carry() -> void:
	if _carrier == null:
		for swimmer: Swimmer in swimmers:
			if swimmer.doing == Swimmer.Doing.WATCH:
				_carrier = swimmer
				_carried = _new_stone()
				break
	if _carrier == null:
		return
	if _carrier.doing == Swimmer.Doing.WATCH:
		_carried.position = _carrier.at + _carrier.way() * _length * _carrier.size * 0.5 + Vector3.DOWN * 0.008
		return
	var fall := create_tween()
	var ground := Vector3(_carried.position.x, bed.top(_carried.position.x, _carried.position.z) + 0.01, _carried.position.z)
	fall.tween_property(_carried, "position", ground, maxf(_carried.position.y - ground.y, 0.1) / 0.5).set_ease(Tween.EASE_IN)
	_carrier = null
	_carried = null


func _new_stone() -> MeshInstance3D:
	const MOST := 7
	if _stones.size() >= MOST:
		_stones.append(_stones.pop_front())
		return _stones[-1]
	var stone := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = _dice.randf_range(0.013, 0.019)
	ball.height = ball.radius * 1.3
	ball.radial_segments = 10
	ball.rings = 5
	stone.mesh = ball
	stone.material_override = tank.paint(Color(0.62, 0.58, 0.5).lerp(Color(0.3, 0.36, 0.36), _dice.randf()), {"speckle": 0.5})
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stone.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(stone)
	_stones.append(stone)
	return stone


# --- Leaders ---

func _start_guide() -> void:
	_guide = Swimmer.new()
	_guide.at = _somewhere()
	if _wide_open():
		_guide.at = tank.keep_in(_loop_at(PI if species == "sardine" else 0.0), _guide_margin())
		_guide.yaw = angle_of(_loop_at(PI + 0.2) - _loop_at(PI)) if species == "sardine" else angle_of(Vector3.BACK)
	_guide.pace = habit.speed
	_guide.speed = habit.speed
	_guide.goal = _guide.at + _guide.way()
	var way := _guide.way()
	var right := way.cross(Vector3.UP).normalized()
	for i: int in WAKE:
		_wake.append(tank.keep_in(_guide.at - way * WAKE_GAP * i, habit.margin))
		_wake_right.append(right)
	if habit.style == ShoalHabits.Style.FORMATION:
		for i: int in count:
			# A loose V: the first in front, the rest back on both sides.
			var rank := (i + 1) / 2
			_slots.append(Vector3(0.78 * rank * (1.0 if i % 2 == 1 else -1.0), 0.12 * (i % 3) - 0.1, 0.15 + 0.95 * rank))


func _start_school() -> void:
	for i: int in count:
		# Even spread through an egg, thicker toward the front.
		var way := Vector3(_dice.randfn(), _dice.randfn(), _dice.randfn()).normalized()
		var spot := way * pow(_dice.randf(), 0.42)
		_slots.append(Vector3(spot.x * habit.shape.x, spot.y * habit.shape.y, (0.5 + 0.5 * spot.z) * habit.shape.z))
		var index := _wake_index(_slots[i].z)
		_at.append(tank.keep_in(_wake[index] + _wake_right[index] * _slots[i].x + Vector3.UP * _slots[i].y, habit.margin))
		_going.append(_guide.way() * habit.speed)
		_wanted.append(_going[i])
		_own.append(_dice.randf())
		_phases.append(_dice.randf() * TAU)


func _wide_open() -> bool:
	return tank.water.size.x > 8.0


func _guide_margin() -> float:
	var room := minf(tank.water.size.x, tank.water.size.z) / 2.0
	return minf(habit.margin + habit.shape.x * 0.7, room * 0.75)


func _wake_index(lag: float) -> int:
	return (_wake_head + mini(int(lag / WAKE_GAP), WAKE - 1)) % WAKE


func _wake_at(lag: float) -> Vector3:
	return _wake[_wake_index(lag)]


func _lead(delta: float) -> void:
	_mode_left -= delta
	_hiding -= delta
	_guide.left -= delta
	_guide.think -= delta
	var calm := lerpf(1.0, habit.drowsy, mood.rest)
	if _guide.think <= 0.0:
		_guide.think = 0.3
		_food = null if _diet.is_empty() or tank.morsels.is_empty() else tank.nearest_morsel(_guide.at, _diet)
	_guide.pace = habit.speed * calm
	var margin := _guide_margin()
	if _food != null and not _food.is_gone():
		_guide.goal = _food.at
		_guide.pace = habit.speed * 1.8
		_snug = move_toward(_snug, 0.45, delta * 0.5)
	elif lure != Vector3.INF:
		# Round and round the light. The leader hurries to where it is.
		var from := _guide.at - lure
		var off := Vector2(from.x, from.z).length()
		var round_ := lerpf(1.15, 0.75, keen)
		var angle := atan2(from.z, from.x) + (0.95 if off < 2.0 else 0.25)
		_guide.goal = tank.keep_in(lure + Vector3(cos(angle) * round_, 0.25 * sin(_clock * 0.9), sin(angle) * round_), margin * 0.8)
		_guide.pace = habit.speed * calm * lerpf(1.1, 1.7, smoothstep(0.8, 2.5, off))
		_snug = move_toward(_snug, lerpf(1.2, 0.5, keen), delta * 0.35)
	elif _hiding > 0.0 and species == "chromis":
		# Down into the coral.
		_guide.goal = Vector3(_guide.at.x, tank.water.position.y + 0.45, _guide.at.z) - Vector3(0.4, 0, 0)
		_guide.pace = habit.speed * 4.0
		_snug = move_toward(_snug, 0.5, delta * 1.5)
	else:
		_snug = move_toward(_snug, 1.0 + 0.18 * sin(_clock * 0.23) + mood.rest * 0.2, delta * 0.2)
		if _wide_open():
			_lead_around(margin)
		elif _guide.left <= 0.0 or _guide.at.distance_to(_guide.goal) < 0.5:
			_guide.left = 25.0
			_guide.goal = _far_end() if species == "menhaden" else _somewhere()
	_stretch = move_toward(_stretch, 1.45 if _circling and lure == Vector3.INF else 1.0, delta * 0.08)
	var keep := habit.margin
	habit.margin = margin
	_guide.goal = _over(_guide.goal)
	_guide.move(delta, habit, tank)
	habit.margin = keep
	_wake_part += _guide.speed * delta
	while _wake_part >= WAKE_GAP:
		_wake_part -= WAKE_GAP
		_wake_head = (_wake_head + WAKE - 1) % WAKE
		_wake[_wake_head] = _guide.at
		_wake_right[_wake_head] = Vector3(cos(_guide.yaw), 0, -sin(_guide.yaw))


## Long rounds of the big tank. Sardines sometimes wind up into a ball.
func _lead_around(margin: float) -> void:
	if species == "sardine" and _mode_left <= 0.0:
		_circling = not _circling
		_mode_left = _dice.randf_range(16.0, 30.0) if _circling else _dice.randf_range(30.0, 55.0)
		var ahead := _guide.at + _guide.way() * 1.5
		_circle = tank.keep_in(Vector3(clampf(ahead.x, -4.5, 4.5), clampf(ahead.y, 4.0, 5.2), 9.6), margin + 1.2)
	if _circling:
		var from := _guide.at - _circle
		var angle := atan2(from.z, from.x) + 0.85
		_guide.goal = _circle + Vector3(cos(angle) * 1.15, 0.4 * sin(_clock * 0.4), sin(angle) * 1.15)
		return
	var on := _loop_angle(_guide.at)
	_guide.goal = _loop_at(on + (0.6 if species == "sardine" else -0.6))
	if species == "sardine":
		_guide.goal.y = maxf(_guide.goal.y, 2.4) + 0.6
	_guide.goal = tank.keep_in(_guide.goal, margin)


## Back and forth in a long tank.
func _far_end() -> Vector3:
	var middle := tank.water.get_center()
	var end := signf(middle.z - _guide.at.z) * (tank.water.size.z / 2.0 - 1.1)
	return Vector3(middle.x + _dice.randf_range(-0.3, 0.3), _somewhere().y, middle.z + end)


## The rays change places, but only while nobody is looking.
func _swap_places(delta: float) -> void:
	_mode_left -= delta
	if _mode_left > 0.0 or not is_inside_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.is_position_in_frustum(tank.global_position + _guide.at):
		return
	_mode_left = _dice.randf_range(15.0, 40.0)
	var other := _dice.randi_range(1, count - 1)
	var front := _slots[0]
	_slots[0] = _slots[other]
	_slots[other] = front


# --- Schools ---

## One loop with everything written out, because it runs for hundreds of fish.
func _move_school(delta: float) -> void:
	var low := tank.water.position + Vector3.ONE * habit.margin
	var high := tank.water.end - Vector3.ONE * habit.margin
	var dry := tank.hollows[0].grow(habit.margin) if not tank.hollows.is_empty() else AABB(Vector3.UP * 9000.0, Vector3.ZERO)
	var ahead := _guide.way()
	var cruise := _guide.speed
	var most := maxf(habit.speed * 1.9, 0.25) * lerpf(1.0, 0.6, mood.rest)
	var gather := habit.gather
	var wide := _snug * (1.0 + 0.12 * sin(_clock * 0.7))
	var tall := _snug * (1.0 + 0.12 * sin(_clock * 0.53 + 1.0))
	var longer := _stretch * lerpf(_snug, 1.0, 0.4)
	var blend := 1.0 - exp(-delta * 5.0)
	var scares := mood.scares
	var hunters := mood.hunters
	var feeding := _food != null and not _food.is_gone()
	var stroke := delta * habit.strokes
	var per_speed := 0.55 / maxf(habit.speed, 0.05)
	var idle := habit.idle
	var clock := _clock
	var part := _wake_part
	var turn := _turn % TURNS
	var margin := habit.margin * 0.7
	var i := 0
	for number: int in count:
		var at := _at[number]
		if number % TURNS == turn:
			var slot := _slots[number]
			var own := _own[number]
			var lag := maxf(slot.z * longer - part, 0.0)
			var index := (_wake_head + mini(int(lag / WAKE_GAP), WAKE - 1)) % WAKE
			var right := _wake_right[index]
			var target := _wake[index] + right * (slot.x * wide)
			target -= Vector3(right.z, 0, -right.x) * (lag - WAKE_GAP * int(lag / WAKE_GAP))
			target.y += slot.y * tall + 0.07 * sin(clock * (0.6 + own) + own * 20.0)
			target = target.clamp(low, high)
			# The wake is where the leader was. Lead it by as much as the gain gives away.
			var going := Vector3(right.z, ahead.y * 0.5, -right.x) * cruise * (0.92 + 0.16 * own)
			var pull := (target - at) * gather
			going += pull
			for hunter: Vector3 in hunters:
				var off := at - hunter
				var gap := off.length_squared()
				if gap < 2.0:
					going += off * (2.4 * (1.42 - sqrt(gap)))
			var limit := most
			for scare: ShoalMood.Scare in scares:
				var off := at - scare.at
				var gap := off.length()
				if gap < 2.6 and scare.left > 0.8:
					going += off * (4.0 * (2.6 - gap) / maxf(gap, 0.1))
					limit = most * 1.8 + 0.5
			if feeding and own < 0.8 and at.distance_squared_to(_food.at) < 0.03 and _dice.randf() < 0.12:
				_food.eat()
			_wanted[number] = going.limit_length(limit)
			if dry.has_point(at):
				at = tank.keep_in(at, habit.margin)
			if bed.top(at.x, at.z) > at.y - margin:
				at = bed.clear(at, margin, delta * TURNS * 0.8)
			_phases[number] = fmod(_phases[number], TAU)
		var velocity := _going[number].lerp(_wanted[number], blend)
		_going[number] = velocity
		at = (at + velocity * delta).clamp(low, high)
		_at[number] = at
		# Which way it points. Never steep, and never sideways.
		var flat := velocity.x * velocity.x + velocity.z * velocity.z
		var pace := sqrt(flat) + 0.0001
		var rise := clampf(velocity.y / (pace + 0.05), -0.5, 0.5)
		var x := velocity.x / pace
		var z := velocity.z / pace
		if pace < 0.004:
			x = ahead.x
			z = ahead.z
		var level := 1.0 / sqrt(1.0 + rise * rise)
		rise *= level
		_phases[number] += stroke * (0.4 + pace * per_speed)
		_numbers[i] = -z
		_numbers[i + 1] = -x * rise
		_numbers[i + 2] = -x * level
		_numbers[i + 3] = at.x
		_numbers[i + 5] = level
		_numbers[i + 6] = -rise
		_numbers[i + 7] = at.y
		_numbers[i + 8] = x
		_numbers[i + 9] = -z * rise
		_numbers[i + 10] = -z * level
		_numbers[i + 11] = at.z
		_numbers[i + 12] = _phases[number]
		_numbers[i + 13] = minf(idle + pace * per_speed * 0.6, 1.0)
		_numbers[i + 15] = _own[number]
		i += STRIDE
