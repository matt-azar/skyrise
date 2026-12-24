class_name GymHallClimbingWall
extends GymHallRig
## The climbing wall. From the ground the player takes the two nearest holds,
## then looks at the next one and presses to reach it. Big holds rest the arms
## and small ones tire them. Whoever lets go is lowered on the rope.

enum Phase { IDLE, CLIMB, TOP, LOWER }

const WIDTH := 8.4
const HEIGHT := 7.6
const REACH := 1.12 # From the hand that stays to the next hold.
const AIM := 0.24 # How far from the middle of the view a hold may be.
const EYE_OUT := 0.6
const LOWERING := 1.9
const TOP_Y := 7.55
const OUT := 1.25 # Where the ropes hang, clear of the wall.
const HINT := "Look at a hold and press [Space] to reach it     [Q]  Let go"

## How far the corners of the panels stand out from the wall, from the ground up.
const DEPTHS: Array[Array] = [
	[0.18, 0.20, 0.30, 0.30, 0.24, 0.20, 0.26, 0.18],
	[0.18, 0.30, 0.42, 0.32, 0.26, 0.38, 0.30, 0.18],
	[0.20, 0.44, 0.64, 0.46, 0.30, 0.56, 0.40, 0.20],
	[0.22, 0.50, 0.86, 0.66, 0.40, 0.72, 0.54, 0.22],
	[0.22, 0.38, 0.62, 0.84, 0.60, 0.52, 0.66, 0.22],
	[0.20, 0.30, 0.44, 0.52, 0.66, 0.40, 0.46, 0.20],
	[0.18, 0.24, 0.32, 0.38, 0.42, 0.34, 0.28, 0.18],
]
## Kinds of hold: size, how fast it tires a hand in a second (below 0 it rests).
const JUG := 0
const PINCH := 1
const SLOPER := 2
const CRIMP := 3
const SIZES: Array[Vector3] = [Vector3(0.23, 0.14, 0.12), Vector3(0.11, 0.2, 0.1), Vector3(0.28, 0.2, 0.1), Vector3(0.17, 0.075, 0.055)]
const TIRES: Array[float] = [-0.16, 0.05, 0.045, 0.085]
## Each route: name, grade, color, where it wanders, and the holds it uses in turn.
const ROUTES: Array[Dictionary] = [
	{"name": "SUNDAY", "grade": "5.5", "color": "3f8f5f", "path": [-3.3, -3.5, -3.0, -3.4, -3.2], "step": 0.34, "kinds": [0, 0, 1, 0, 2, 0], "top": 7.0},
	{"name": "LAPWING", "grade": "5.8", "color": "f2b632", "path": [-1.5, -0.9, -1.7, -1.1, -1.4], "step": 0.4, "kinds": [0, 1, 2, 1, 0, 3], "top": 7.0},
	{"name": "NADIA'S ANSWER", "grade": "5.10", "color": "e4572e", "path": [0.7, 1.3, 0.5, 0.2, 0.8], "step": 0.44, "kinds": [1, 3, 2, 0, 3, 3], "top": 7.0},
	{"name": "QUIET, PLEASE", "grade": "5.11", "color": "1f57b8", "path": [2.7, 3.3, 2.5, 3.0, 2.9], "step": 0.47, "kinds": [2, 3, 3, 1, 3, 0, 3], "top": 6.2},
]

var phase := Phase.IDLE
var grip := 1.0
var seconds := 0.0
var hands: Array[int] = [-1, -1] ## Which hold each hand is on.

var _holds: Array[Dictionary] = [] # at, kind, color, normal, route
var _shapes: Array[MultiMesh] = []
var _corners: Array[Array] = []
var _next := -1 # The hold looked at, or -1. Bells count on after the holds.
var _ring: MeshInstance3D
var _ring_paint: StandardMaterial3D
var _bells: Array[Node3D] = []
var _bell_spots: Array[Vector3] = []
var _ropes: Array[MeshInstance3D] = []
var _rope := 0
var _moving := 0.0 # Seconds left of a reach.
var _move_time := 1.0
var _eye := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _speed := 0.0
var _shake := 0.0
var _shown := ""
var _reel: AudioStreamPlayer3D
var _swing := 0.0


func _ready() -> void:
	look_limit = Vector2(1.9, 1.35)
	_make_corners()
	_make_panels()
	_make_holds()
	_make_tops()
	_ring_paint = StandardMaterial3D.new()
	_ring_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_paint.no_depth_test = true
	var circle: Array[Vector3] = []
	for i: int in 29:
		circle.append(Vector3(cos(TAU * i / 28.0), sin(TAU * i / 28.0), 0) * 0.13)
	_ring = part(Shapes.tube(PackedVector3Array(circle), 0.006, _ring_paint, 6), Vector3.ZERO)
	_ring.visibility_range_end = 0.0
	_ring.hide()
	_reel = loop("loop_gym_hall_belay", Vector3(0, TOP_Y, 0.6), -8.0, 16.0)
	open_desk("Climb the wall", HINT, Vector3(WIDTH - 0.2, 1.7, 1.0), Vector3(0, 1.05, 0.55), Vector3(0, 1.6, 1.2), Vector3(0, 1.9, 0))


## How far the wall stands out at a place on it.
func depth_at(x: float, y: float) -> float:
	var spot := Vector2(clampf(x, -WIDTH / 2.0 + 0.01, WIDTH / 2.0 - 0.01), clampf(y, 0.01, HEIGHT - 0.01))
	for facet: Array in _facets():
		var a: Vector3 = facet[0]
		var b: Vector3 = facet[1]
		var c: Vector3 = facet[2]
		var share := _shares(spot, a, b, c)
		if share.x > -0.001 and share.y > -0.001 and share.z > -0.001:
			return a.z * share.x + b.z * share.y + c.z * share.z
	return 0.2


func hold_count() -> int:
	return _holds.size()


## Where a hold is, from the wall. Bells come after the holds.
func spot_of(id: int) -> Vector3:
	return _holds[id].at if id < _holds.size() else _bell_spots[id - _holds.size()]


## Reaches for a hold or bell. Returns false if it is too far or a hand is busy.
func reach(id: int) -> bool:
	if phase != Phase.CLIMB or _moving > 0.0 or id < 0 or id in hands:
		return false
	var hand := _hand_for(id)
	if hand < 0:
		return false
	if id >= _holds.size():
		_ring_bell(id - _holds.size())
		return true
	var far := spot_of(id).distance_to(spot_of(hands[hand]))
	hands[hand] = id
	_move_time = 0.24 + far * 0.24
	_moving = _move_time
	_from = _eye
	_to = _hang()
	grip -= 0.025 * tiring()
	_chalk_mark(id)
	sound("gym_hall_grab", spot_of(id), -9.0, randf_range(0.88, 1.12) - 0.1 * float(_holds[id].kind == JUG))
	if seconds == 0.0:
		seconds = 0.001
	return true


func let_go(slipped := false) -> void:
	if phase != Phase.CLIMB and phase != Phase.TOP:
		return
	if slipped:
		sound("gym_hall_slip", _eye, -5.0)
	phase = Phase.LOWER
	_speed = 0.8 if not slipped else 2.6
	_swing = 0.0
	hands = [-1, -1]
	_ring.hide()
	_reel.play()
	desk.say_hint("")


func _mount() -> void:
	var by := to_local(desk.player.global_position)
	var ahead := global_basis.inverse() * -desk.player.camera.global_basis.z
	var x := clampf(by.x + ahead.x / maxf(-ahead.z, 0.4) * maxf(by.z - 0.4, 0.0), -3.9, 3.9)
	# Two holds for the hands, at about the height of the shoulders.
	var order := range(_holds.size())
	order = order.filter(func(i: int) -> bool: return _holds[i].route >= 0 and absf(_holds[i].at.y - 1.6) < 0.4)
	order.sort_custom(func(a: int, b: int) -> bool: return absf(_holds[a].at.x - x) < absf(_holds[b].at.x - x))
	hands = [order[0], order[1]]
	_rope = _holds[order[0]].route
	phase = Phase.CLIMB
	grip = 1.0
	seconds = 0.0
	_moving = 0.0
	_shake = 0.0
	_eye = _hang()
	turn = Vector2(0, 0.35)
	_shown = ""
	sound("gym_hall_clip", Vector3(_eye.x, 1.1, 1.0), -6.0)
	_chalk_mark(hands[0])
	_chalk_mark(hands[1])
	see(_eye, Basis.IDENTITY)
	GymClub.tell(self, &"hall_climbing", {"route": ROUTES[_rope].name})


func _dismount() -> void:
	phase = Phase.IDLE
	_ring.hide()
	_reel.stop()
	_hang_rope(_rope, Vector3(_rope_x(_rope), 1.15, OUT + 0.03))


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		if phase == Phase.CLIMB and _eye.y < 1.75:
			desk.leave()
		else:
			let_go()
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		if phase == Phase.TOP:
			let_go()
		elif phase == Phase.CLIMB:
			if not reach(_next):
				sound("gym_hall_brush", _eye + Vector3(0, 0.2, -0.4), -20.0)


func _ride(delta: float) -> void:
	match phase:
		Phase.CLIMB:
			_climb(delta)
		Phase.TOP:
			see(_eye, Basis.IDENTITY)
		Phase.LOWER:
			_lower(delta)
	if phase != Phase.IDLE:
		_hang_rope(_rope, _eye + Vector3(0.24, -0.55, 0.14))


func _climb(delta: float) -> void:
	if seconds > 0.0:
		seconds += delta
	if _moving > 0.0:
		_moving = maxf(_moving - delta, 0.0)
		var part_done := smoothstep(0.0, 1.0, 1.0 - _moving / _move_time)
		_eye = _from.lerp(_to, part_done) + Vector3(0, -0.05, 0.05) * sin(part_done * PI)
	var load := 0.0
	for hand: int in hands:
		load += TIRES[_holds[hand].kind] * 0.5
	if seconds > 0.0:
		grip = minf(grip - load * delta * (tiring() if load > 0.0 else 1.0), 1.0)
	_shake = lerpf(_shake, clampf(0.35 - grip, 0.0, 0.35), 1.0 - exp(-4.0 * delta))
	var now := Time.get_ticks_msec() / 1000.0
	var tremble := Vector3(sin(now * 31.0), sin(now * 37.0), 0) * 0.012 * _shake
	see(_eye + tremble, Basis.IDENTITY)
	if grip <= 0.0:
		let_go(true)
		return
	_find_next()


func _lower(delta: float) -> void:
	_speed = move_toward(_speed, LOWERING, delta * 3.0)
	_swing += delta
	_eye.y -= _speed * delta
	var out := depth_at(_eye.x, maxf(_eye.y - 0.4, 0.1)) + 0.85 + 0.25 * sin(_swing * 2.2)
	_eye.z = lerpf(_eye.z, maxf(out, 0.9), 1.0 - exp(-3.0 * delta))
	turn.y = lerpf(turn.y, -0.1, 1.0 - exp(-1.5 * delta))
	see(_eye, Basis.IDENTITY)
	_reel.pitch_scale = clampf(_speed / LOWERING, 0.6, 1.5)
	if _eye.y <= EYES:
		sound("gym_hall_mat", Vector3(_eye.x, 0, _eye.z), -10.0)
		set_down(Vector3(_eye.x, 0.05, maxf(_eye.z, 1.35)), Vector3.FORWARD)
		desk.leave()


## Where the eyes are while the hands hold on where they do.
func _hang() -> Vector3:
	var middle := (spot_of(hands[0]) + spot_of(hands[1])) / 2.0
	middle.y -= 0.16
	middle.z = maxf(maxf(depth_at(middle.x, middle.y), depth_at(middle.x, middle.y + 0.35)), depth_at(middle.x, middle.y - 0.5) - 0.15) + EYE_OUT
	return middle


## The hand that would reach for a hold, or -1 if neither can. The lower one goes first.
func _hand_for(id: int) -> int:
	var to := spot_of(id)
	var low := 0 if spot_of(hands[0]).y <= spot_of(hands[1]).y else 1
	for hand: int in [low, 1 - low]:
		if spot_of(hands[1 - hand]).distance_to(to) <= REACH:
			return hand
	return -1


func _find_next() -> void:
	var view := eyes()
	var way := -view.basis.z
	_next = -1
	var best := AIM
	if _moving <= 0.0:
		for id: int in _holds.size() + _bells.size():
			var to := spot_of(id) - view.origin
			if absf(to.y) > 1.7 or absf(to.x) > 1.5 or id in hands:
				continue
			var along := to.dot(way)
			var off := (to - way * along).length()
			if along > 0.1 and off < best and _hand_for(id) >= 0:
				best = off
				_next = id
	_ring.visible = _next >= 0
	if _next >= 0:
		var spot := spot_of(_next)
		_ring.transform = Transform3D(Basis.looking_at(-(_eye - spot).normalized()), spot + (_eye - spot).normalized() * 0.08)
	_ring_paint.albedo_color = Color("e4572e").lerp(Color("fffaf0"), clampf(grip * 1.4 - 0.2, 0.0, 1.0))


func _ring_bell(which: int) -> void:
	phase = Phase.TOP
	_ring.hide()
	sound("gym_hall_bell", _bell_spots[which], 0.0)
	var bell := _bells[which]
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	for i: int in 5:
		swing.tween_property(bell, "rotation:z", (0.5 - 0.09 * i) * (1.0 if i % 2 == 0 else -1.0), 0.12)
	swing.tween_property(bell, "rotation:z", 0.0, 0.15)
	var is_best := GymClub.post(self, "climb", seconds)
	var line := "%s.  %s" % [ROUTES[which].name.capitalize(), GymClub.written("climb", seconds)]
	Captions.say(self, line + (".  Your best." if is_best else "."), 4.0)
	fact("gym_climb_" + str(which))
	desk.say_hint("[Space]  Come down")


func _chalk_mark(id: int) -> void:
	var hold := _holds[id]
	hold.color = (hold.color as Color).lerp(Color("f4f1ea"), 0.3)
	_shapes[hold.kind].set_instance_color(hold.index, hold.color)


func _rope_x(route: int) -> float:
	return float((ROUTES[route].path as Array)[4])


func _hang_rope(route: int, end: Vector3) -> void:
	var top := Vector3(_rope_x(route), TOP_Y - 0.1, OUT)
	var along := end - top
	var side := along.cross(Vector3.FORWARD).normalized()
	_ropes[route].transform = Transform3D(Basis(side, -along, side.cross(-along.normalized())), (top + end) / 2.0)


func _make_corners() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1974
	for row: int in DEPTHS.size():
		var line := []
		for column: int in 8:
			var at := Vector3(-WIDTH / 2.0 + WIDTH * column / 7.0, HEIGHT * row / 6.0, DEPTHS[row][column])
			if column > 0 and column < 7:
				at.x += dice.randf_range(-0.24, 0.24)
			if row > 0 and row < 6:
				at.y += dice.randf_range(-0.26, 0.26)
			line.append(at)
		_corners.append(line)


var _facet_list: Array[Array] = []


func _facets() -> Array[Array]:
	if _facet_list.is_empty():
		for row: int in 6:
			for column: int in 7:
				var a: Vector3 = _corners[row][column]
				var b: Vector3 = _corners[row][column + 1]
				var c: Vector3 = _corners[row + 1][column + 1]
				var d: Vector3 = _corners[row + 1][column]
				if (row + column) % 2 == 0:
					_facet_list.append([a, b, c])
					_facet_list.append([a, c, d])
				else:
					_facet_list.append([a, b, d])
					_facet_list.append([b, c, d])
	return _facet_list


static func _shares(at: Vector2, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var all := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
	var first := ((b.y - c.y) * (at.x - c.x) + (c.x - b.x) * (at.y - c.y)) / all
	var second := ((c.y - a.y) * (at.x - c.x) + (a.x - c.x) * (at.y - c.y)) / all
	return Vector3(first, second, 1.0 - first - second)


func _make_panels() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/gym/hall_climb_panel.gdshader") as Shader
	tool.set_material(paint)
	for facet: Array in _facets():
		var middle: Vector3 = (facet[0] + facet[1] + facet[2]) / 3.0
		# Broad stripes climb to the east, broken by the edges of the panels.
		var band := fposmod(middle.y + middle.x * 0.62 + 0.4, 5.2)
		var color := Color("f1ece0")
		if band < 1.15:
			color = Color("7fb9e0")
		elif band < 1.9:
			color = Color("4a93cc")
		if middle.y > 6.3 and middle.x > 2.0: # Chalk shows on this.
			color = Color("4a93cc")
		_add_facet(tool, facet, color)
	# The sides, back to the wall behind.
	for column: int in [0, 7]:
		for row: int in 6:
			var low: Vector3 = _corners[row][column]
			var high: Vector3 = _corners[row + 1][column]
			var low_back := Vector3(low.x, low.y, 0)
			var high_back := Vector3(high.x, high.y, 0)
			var quads: Array = [[low_back, low, high], [low_back, high, high_back]]
			for facet: Array in quads:
				if column == 7:
					facet.reverse()
				_add_facet(tool, facet, Color("1c2b4a"))
	for column: int in 7:
		var left: Vector3 = _corners[6][column]
		var right: Vector3 = _corners[6][column + 1]
		_add_facet(tool, [left, right, Vector3(right.x, right.y, 0)], Color("1c2b4a"))
		_add_facet(tool, [left, Vector3(right.x, right.y, 0), Vector3(left.x, left.y, 0)], Color("1c2b4a"))
	var mesh := tool.commit()
	part(mesh, Vector3.ZERO)
	var shape := CollisionShape3D.new()
	shape.name = "Panels"
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)


func _add_facet(tool: SurfaceTool, facet: Array, color: Color) -> void:
	var a: Vector3 = facet[0]
	var b: Vector3 = facet[1]
	var c: Vector3 = facet[2]
	var normal := (b - a).cross(c - a).normalized()
	var corners: Array[Vector3] = [a, c, b] # Godot's front faces wind clockwise.
	var places: Array[Vector2] = [Vector2(1, 0), Vector2(0, 0), Vector2(0, 1)]
	for i: int in 3:
		tool.set_color(color.srgb_to_linear())
		tool.set_normal(normal)
		tool.set_uv(Vector2(corners[i].x + corners[i].z * absf(normal.x), corners[i].y))
		tool.set_uv2(places[i])
		tool.add_vertex(corners[i])


func _normal_at(x: float, y: float) -> Vector3:
	var across := depth_at(x + 0.03, y) - depth_at(x - 0.03, y)
	var rise := depth_at(x, y + 0.03) - depth_at(x, y - 0.03)
	return Vector3(-across, -rise, 0.06).normalized()


func _add_hold(x: float, y: float, kind: int, color: Color, route: int) -> void:
	var at := Vector3(x, y, depth_at(x, y))
	_holds.append({"at": at, "kind": kind, "color": color, "normal": _normal_at(x, y), "route": route, "index": 0})


func _make_holds() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 64
	for id: int in ROUTES.size():
		var route := ROUTES[id]
		var y := 0.42
		var count := 0
		while y < route.top:
			var kind: int = route.kinds[count % (route.kinds as Array).size()]
			if y < 2.1:
				kind = JUG if id < 2 else kind
			var x := _wander(route.path, y / 7.2) + (0.21 if count % 2 == 0 else -0.21) + dice.randf_range(-0.05, 0.05)
			_add_hold(x, y, kind, Color(route.color), id)
			y += float(route.step) * dice.randf_range(0.85, 1.1)
			count += 1
	# Feet need somewhere to go too. The small ones are poor things to hang from.
	var paints: Array[String] = ["f1ece0", "c9a877", "7fb9e0", "1c2b4a", "f2b632", "e4572e", "3f8f5f"]
	var tries := 0
	while _holds.size() < 270 and tries < 2000:
		tries += 1
		var x := dice.randf_range(-4.0, 4.0)
		var y := dice.randf_range(0.25, 7.25)
		var free := true
		for other: Dictionary in _holds:
			if Vector2(other.at.x - x, other.at.y - y).length() < 0.24:
				free = false
				break
		if free and not (x > 1.9 and y > 6.1): # Nothing leads up to the last print.
			_add_hold(x, y, SLOPER if tries % 9 == 0 else CRIMP, Color(paints[tries % paints.size()]), -1)
	for kind: int in SIZES.size():
		var mine := _holds.filter(func(hold: Dictionary) -> bool: return hold.kind == kind)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = _hold_mesh(kind)
		many.instance_count = mine.size()
		for i: int in mine.size():
			var hold: Dictionary = mine[i]
			hold.index = i
			var out: Vector3 = hold.normal
			var side := Vector3.UP.cross(out).normalized()
			var tilt := dice.randf_range(-0.45, 0.45)
			var stand := Basis(side, out.cross(side), out) * Basis(Vector3.BACK, tilt)
			var big := dice.randf_range(0.88, 1.15) * (0.8 if hold.route < 0 else 1.0)
			many.set_instance_transform(i, Transform3D(stand.scaled_local(Vector3.ONE * big), hold.at))
			many.set_instance_color(i, hold.color)
		_shapes.append(many)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(node)


static func _wander(path: Array, share: float) -> float:
	var at := clampf(share, 0.0, 0.999) * (path.size() - 1)
	var first := floori(at)
	return lerpf(path[first], path[first + 1], smoothstep(0.0, 1.0, at - first))


## A lump of painted resin, flat at the back, with a lip or a pocket to hold.
static func _hold_mesh(kind: int) -> ArrayMesh:
	const AROUND := 14
	const RINGS := 6
	var size := SIZES[kind]
	var points: Array[Array] = []
	for ring: int in RINGS + 1:
		var rise := float(ring) / RINGS # 0 at the wall, 1 at the front.
		var line: Array[Vector3] = []
		for i: int in AROUND + 1:
			var angle := TAU * (i % AROUND) / AROUND
			var wide := pow(cos(rise * PI / 2.0), 0.55)
			var lump := 1.0 + 0.09 * sin(angle * 3.0 + kind * 1.7) + 0.05 * sin(angle * 5.0 + 0.8)
			var at := Vector3(cos(angle) * size.x * 0.5 * wide * lump, sin(angle) * size.y * 0.5 * wide * lump, rise * size.z)
			if kind == JUG: # A lip to curl the fingers over.
				at.z *= 1.0 + 0.35 * clampf(sin(angle), -0.6, 1.0) * wide
				at.y += 0.02 * rise
				at.z -= 0.035 * rise * exp(-pow((at.y - 0.012) / 0.02, 2.0)) * (1.0 - absf(at.x) / size.x)
			elif kind == CRIMP:
				at.y += 0.012 * rise
			elif kind == PINCH:
				at.x *= 1.0 - 0.3 * exp(-pow(at.y / 0.04, 2.0))
			line.append(at)
		points.append(line)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring: int in RINGS:
		for i: int in AROUND:
			for corner: Vector3 in [points[ring][i], points[ring + 1][i], points[ring][i + 1],
					points[ring][i + 1], points[ring + 1][i], points[ring + 1][i + 1]]:
				tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.62
	tool.set_material(paint)
	return tool.commit()


func _make_tops() -> void:
	for id: int in ROUTES.size():
		var route := ROUTES[id]
		var x := _wander(route.path, 0.98)
		var y := 7.12 if id < 3 else 6.75
		var out := depth_at(x, y)
		_bell_spots.append(Vector3(x, y, out + 0.12))
		tube([Vector3(x, y + 0.13, out - 0.02), Vector3(x, y + 0.13, out + 0.12)], 0.009, "chrome")
		var bell := pivot(Vector3(x, y + 0.13, out + 0.12))
		lathe([Vector2(0.0, -0.09), Vector2(0.052, -0.105), Vector2(0.06, -0.105), Vector2(0.042, -0.075), Vector2(0.036, -0.03), Vector2(0.018, -0.004), Vector2(0.0, 0.0)],
				Vector3.ZERO, "chrome", bell)
		ball(0.013, Vector3(0, -0.108, 0), "#1d1f24 r0.5", bell)
		_bells.append(bell)
		# The belay: a drum that pays out rope by itself.
		var top_x := _rope_x(id)
		rounded(Vector3(0.24, 0.3, 0.2), 0.04, Vector3(top_x, TOP_Y - 0.02, OUT), "#1c2b4a r0.5")
		box(Vector3(0.08, 0.05, OUT), Vector3(top_x, TOP_Y + 0.06, OUT / 2.0), "chrome")
		cylinder(0.075, 0.012, Vector3(top_x, TOP_Y - 0.02, OUT + 0.105), "chrome").rotation.x = PI / 2.0
		_ropes.append(cylinder(0.0075, 1.0, Vector3.ZERO, "#%s r0.8" % route.color))
		_ropes[id].visibility_range_end = 0.0
		_hang_rope(id, Vector3(top_x, 1.15, OUT + 0.03))
		# The name of the route, at the bottom.
		var tag_x := _wander(route.path, 0.06)
		var plate := pivot(Vector3(tag_x, 0.3, depth_at(tag_x, 0.3) + 0.012))
		plate.basis = Basis.looking_at(-_normal_at(tag_x, 0.3))
		rounded(Vector3(0.44, 0.13, 0.014), 0.006, Vector3.ZERO, "#%s r0.45" % route.color, plate)
		var dark := Color("1c2b4a") if id == 1 else Color("f6f1e6")
		words(route.name, 0.05, Vector3(0, 0.024, 0.009), dark, "round", plate)
		words(route.grade, 0.036, Vector3(0, -0.032, 0.009), dark, "round", plate)
	# A hand in chalk, above the last hold of the last route.
	_print_hand(Vector3(3.3, 7.32, 0), 0.32)


## A print of a chalked right hand: a palm, a thumb and four fingers.
func _print_hand(at: Vector3, tilt: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blobs: Array[Array] = [[Vector2(-0.018, -0.012), Vector2(0.021, 0.034), 0.1], [Vector2(0.021, -0.012), Vector2(0.021, 0.034), -0.1],
			[Vector2(-0.066, 0.004), Vector2(0.011, 0.03), 0.75]]
	for i: int in 4:
		blobs.append([Vector2(-0.036 + i * 0.026, 0.074 - absf(i - 1.3) * 0.009), Vector2(0.0092, 0.034 - absf(i - 1.3) * 0.004), 0.13 - i * 0.09])
	for blob: Array in blobs:
		var center: Vector2 = blob[0]
		var size: Vector2 = blob[1]
		for i: int in 14:
			for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * (i + 1) / 14.0), Vector2.from_angle(TAU * i / 14.0)]:
				var flat := center + (corner * size).rotated(blob[2])
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3(flat.x, flat.y, 0))
	var chalk_paint := StandardMaterial3D.new()
	chalk_paint.albedo_color = Color("fbf9f4")
	chalk_paint.roughness = 1.0
	tool.set_material(chalk_paint)
	var hand := part(tool.commit(), at)
	hand.visibility_range_end = 0.0
	at.z = depth_at(at.x, at.y) + 0.006
	hand.transform = Transform3D(Basis.looking_at(-_normal_at(at.x, at.y)) * Basis(Vector3.BACK, tilt), at)
