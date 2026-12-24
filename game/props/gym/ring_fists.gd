class_name GymRingFists
extends Node3D
## The player's own gloves, seen from behind. Put it under a station's view.
##
## A tap throws a quick punch. Held, a glove winds up: the longer the harder,
## until it is held too long.

signal landed(hand: int, power: float) ## 0 is the left. Power is from 0 to 1.

const REST: Array[Vector3] = [Vector3(-0.19, -0.23, -0.44), Vector3(0.21, -0.25, -0.38)]
const BACK: Array[Vector3] = [Vector3(-0.27, -0.27, -0.2), Vector3(0.29, -0.28, -0.16)]
const OUT_SECONDS := 0.075
const HOME_SECONDS := 0.2
const BEST_AT := 0.85 ## Seconds of winding up for the hardest punch.
const TAP := 0.2

enum { RESTING, WINDING, OUT, HOME }

## Where punches go, in the station's view.
var target := Vector3(0, -0.12, -0.72)
## Also throw with A and D.
var letters := true
var power := 0.0

var _gloves: Array[Node3D] = []
var _doing: Array[int] = [RESTING, RESTING]
var _since: Array[float] = [0.0, 0.0]
var _force: Array[float] = [0.0, 0.0]
var _next := 0
var _space_hand := -1
var _breath := 0.0


func _init(color := "#e4572e r0.34") -> void:
	for hand: int in 2:
		var glove := Node3D.new()
		var mesh := MeshInstance3D.new()
		mesh.mesh = _glove(color, -1.0 if hand == 0 else 1.0)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glove.add_child(mesh)
		glove.position = REST[hand]
		add_child(glove)
		_gloves.append(glove)
	_pose(0.0)


func _process(delta: float) -> void:
	_pose(delta)


## Passes on what the station's `pressed` gives. True if it was a punch.
func take(event: InputEvent) -> bool:
	for hand: int in 2:
		var down := false
		var up := false
		if event is InputEventMouseButton:
			if (event as InputEventMouseButton).button_index != (MOUSE_BUTTON_LEFT if hand == 0 else MOUSE_BUTTON_RIGHT):
				continue
			down = event.is_pressed()
			up = not down
		elif letters:
			var key := &"left" if hand == 0 else &"right"
			down = event.is_action_pressed(key)
			up = event.is_action_released(key)
		if down:
			wind(hand)
			return true
		if up:
			throw(hand)
			return true
	if event is InputEventMouse:
		return false
	if event.is_action_pressed(&"fire"):
		_space_hand = _next
		wind(_next)
		return true
	if event.is_action_released(&"fire") and _space_hand >= 0:
		throw(_space_hand)
		_space_hand = -1
		return true
	return false


func wind(hand: int) -> void:
	if _doing[hand] == RESTING or _doing[hand] == HOME:
		_doing[hand] = WINDING
		_since[hand] = 0.0


func throw(hand: int) -> void:
	if _doing[hand] == WINDING:
		_force[hand] = strength(_since[hand])
		_start(hand)


## Throws at once, without winding up.
func flick(hand: int, force := TAP) -> void:
	_force[hand] = force
	_start(hand)


## How hard a punch wound up for `seconds` is. It fades past the best moment.
func strength(seconds: float) -> float:
	if seconds <= BEST_AT:
		return lerpf(TAP, 1.0, pow(seconds / BEST_AT, 1.4))
	return maxf(1.0 - (seconds - BEST_AT) * 1.6, 0.45)


func rest() -> void:
	_space_hand = -1
	for hand: int in 2:
		_doing[hand] = RESTING
	_pose(0.0)


func _start(hand: int) -> void:
	_doing[hand] = OUT
	_since[hand] = 0.0
	_next = 1 - hand
	Sounds.play(self, "gym_ring_whoosh", target, -14.0 + _force[hand] * 8.0, 1.25 - _force[hand] * 0.4)


func _pose(delta: float) -> void:
	_breath += delta
	power = 0.0
	for hand: int in 2:
		_since[hand] += delta
		var side := -1.0 if hand == 0 else 1.0
		var at := REST[hand] + Vector3(0, sin(_breath * 2.1 + hand) * 0.006, 0)
		var turn := Vector3(0.42, side * 0.16, side * -0.2)
		match _doing[hand]:
			WINDING:
				var pull := minf(_since[hand] / BEST_AT, 1.0)
				power = maxf(power, strength(_since[hand]))
				at = at.lerp(BACK[hand], pull)
				if _since[hand] > BEST_AT: # The arm begins to shake.
					at += Vector3(sin(_breath * 61.0), cos(_breath * 53.0), 0) * 0.004
			OUT:
				var gone := minf(_since[hand] / OUT_SECONDS, 1.0)
				at = _gloves[hand].position.lerp(target + Vector3(side * 0.03, 0, 0), gone)
				turn = turn.lerp(Vector3(0.05, side * 0.08, side * -1.2), gone)
				if gone >= 1.0:
					_doing[hand] = HOME
					_since[hand] = 0.0
					landed.emit(hand, _force[hand])
			HOME:
				var back := smoothstep(0.0, 1.0, _since[hand] / HOME_SECONDS)
				at = target.lerp(at, back)
				turn = Vector3(0.05, side * 0.08, side * -1.2).lerp(turn, back)
				if _since[hand] >= HOME_SECONDS:
					_doing[hand] = RESTING
		_gloves[hand].position = at
		_gloves[hand].rotation = turn


## A laced glove with a wrapped forearm, pointing along -Z. `side` is -1 for the left.
func _glove(color: String, side: float) -> ArrayMesh:
	var leather := Blocks.material(color)
	var white := Blocks.material("#f1ece0 r0.75")
	var along := Basis(Vector3.RIGHT, PI / 2.0)
	var parts: Array[Array] = [
		[Shapes.sphere(Vector3(0.136, 0.13, 0.155), leather, 18), Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.03))],
		[Shapes.sphere(Vector3(0.122, 0.088, 0.13), leather, 18), Transform3D(Basis.IDENTITY, Vector3(0, -0.022, 0.018))],
		[Shapes.sphere(Vector3(0.118, 0.106, 0.19), leather, 18), Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0.045))],
		[Shapes.sphere(Vector3(0.05, 0.056, 0.105), leather, 16), Transform3D(Basis.from_euler(Vector3(-0.25, side * 0.1, 0)), Vector3(-side * 0.055, 0.016, 0.006))],
		[Shapes.lathe(PackedVector2Array([Vector2(0.046, 0), Vector2(0.052, 0.012), Vector2(0.05, 0.09), Vector2(0.044, 0.1)]), leather, 18), Transform3D(along, Vector3(0, 0, 0.1))],
		[Shapes.lathe(PackedVector2Array([Vector2(0.053, 0), Vector2(0.0535, 0.034), Vector2(0.052, 0.035)]), white, 18), Transform3D(along, Vector3(0, 0, 0.142))],
		[Shapes.lathe(PackedVector2Array([Vector2(0.036, 0), Vector2(0.041, 0.12), Vector2(0.047, 0.34)]), white, 14), Transform3D(along, Vector3(0, 0, 0.19))],
	]
	for i: int in 5: # The wrap goes round and round.
		parts.append([Shapes.lathe(PackedVector2Array([Vector2(0.037 + i * 0.0017, 0), Vector2(0.0395 + i * 0.0017, 0.003), Vector2(0.038 + i * 0.0017, 0.006)]), white, 14),
				Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.16), Vector3(0, 0, 0.215 + i * 0.026))])
	parts.append([Blocks.box_mesh(Vector3(0.05, 0.002, 0.018), "#1c2b4a r0.6"), Transform3D(Basis.IDENTITY, Vector3(0, 0.0535, 0.159))])
	var tools: Dictionary[Material, SurfaceTool] = {}
	for each: Array in parts:
		var mesh := each[0] as Mesh
		var paint := mesh.surface_get_material(0)
		if not tools.has(paint):
			tools[paint] = SurfaceTool.new()
			tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[paint].set_material(paint)
		tools[paint].append_from(mesh, 0, each[1])
	var made := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(made)
	return made
