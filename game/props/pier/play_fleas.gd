class_name PierPlayFleas
extends Prop
## A flea circus. Captain Tuck, a flea with a red ruff, does three acts, and the player gives the
## word for each jump: across the trapezes, off the high board into a thimble that won't keep
## still, and out of a cannon through a paper hoop. One key, and good timing.

enum Doing { WAIT, FLY, SWING, BOARD, GUN, SHOT, BOW }

const FLOOR := 0.94 # The sawdust.
const EYE := Vector3(0, 1.45, 0.72)
const BARS: Array[float] = [-0.34, -0.18] # Where the trapezes hang.
const HANG := FLOOR + 0.37
const ROPE := 0.15
const SWINGS: Array[float] = [4.1, 4.9] # Radians a second.
const PERCH := Vector3(-0.045, FLOOR + 0.215, -0.06)
const GAP := 0.058 # How far he can jump between bars.
const BOARD := Vector3(0.17, FLOOR + 0.405, -0.09)
const LADDER := Vector3(0.135, FLOOR, -0.09)
const POOL := Vector3(0.31, FLOOR + 0.034, -0.09)
const POOL_SWAY := 0.095
const POOL_PACE := 1.8
const POOL_WIDE := 0.024
const DIVE := 0.62
const GUN := Vector3(-0.24, FLOOR + 0.055, 0.1)
const BARREL := 0.075
const HOOP := Vector3(0.13, FLOOR + 0.22, 0.1)
const HOOP_WIDE := 0.036
const GONG := Vector3(0.37, FLOOR + 0.13, 0.1)
const PULL := 1.6 # The fall of a flea shot from a cannon, slow enough to see.
const PUFF := 0.86 # And how fast he leaves it.
const BRASS := "#c09a52 r0.3 m0.85"
const DULL := "#4a3a24 r0.3"
const LIT := "#ffb04a r0.3 g3.0"
const LOOKS: Array[Vector3] = [Vector3(-0.17, FLOOR + 0.2, -0.05), Vector3(0.22, FLOOR + 0.21, -0.08), Vector3(0.05, FLOOR + 0.16, 0.05)]
const LINES: Array[String] = ["[Space]  Jump to the next bar when it is near", "[Space]  Dive when the thimble is coming", "[Space]  Fire at the paper hoop"]
## Tickets by the number of falls.
const PRIZES: Array[int] = [12, 9, 7, 5, 5]

## The fewest falls in a whole show, or -1.
var best := -1
var falls := 0
var act := 0
var doing := Doing.WAIT

var _station: PropStation
var _time := 0.0
var _flea: Node3D
var _on := 0 # Which trapeze he is on.
var _trapezes: Array[Node3D] = []
var _pool: Node3D
var _water: MeshInstance3D
var _barrel: Node3D
var _paper: MeshInstance3D
var _torn: MeshInstance3D
var _gong: Node3D
var _net: MeshInstance3D
var _flags: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _dust: PierThrowingGame.Bits
var _music: AudioStreamPlayer3D
var _slate: Label3D
var _glow: OmniLight3D
var _look := LOOKS[0]
var _from := Vector3.ZERO
var _to: Callable # Where he comes down, asked for all the way there.
var _high := 0.0
var _long := 1.0
var _gone := 0.0
var _then: Callable
var _speed := Vector3.ZERO
var _through := false
var _net_dip := 0.0
var _gong_swing := 0.0
var _rest := 0.0


func _ready() -> void:
	remember()
	_build_trapezes()
	_build_board()
	_build_gun()
	_build_front()
	_build_flea()
	_dust = PierThrowingGame.Bits.new()
	_dust.scale = Vector3.ONE * 0.25
	add_child(_dust)
	_music = loop("loop_pier_rolling_music_box", Vector3(0, FLOOR, 0), -20.0, 6.0)
	_glow = lamp(Vector3(0, FLOOR + 0.5, 0.35), Color("ffcf94"), 0.35, 1.3)
	_station = station("Start the flea circus", "", Vector3(1.05, 0.66, 0.5), Vector3(0, FLOOR + 0.3, 0), EYE, Vector3(0, FLOOR + 0.2, 0))
	_station.field_of_view = 40.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if PierRollingGame.is_press(event) and not event.is_echo():
			call_jump())
	_reset()
	_show_best()
	_place(0.0)
	set_process(false)


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", -1))
	_show_best()


# --- Building ---

func _build_trapezes() -> void:
	var art := BowlingAssembly.new()
	for x: float in [-0.43, -0.09]:
		for z: float in [-0.115, -0.005]:
			art.tube([Vector3(x, FLOOR, z), Vector3(x, HANG + 0.012, -0.06)], 0.0035, "#a8503f r0.6", 6)
	art.tube([Vector3(-0.445, HANG + 0.012, -0.06), Vector3(-0.075, HANG + 0.012, -0.06)], 0.004, BRASS, 8)
	for x: float in [-0.445, -0.075]:
		art.ball(Vector3.ONE * 0.014, Vector3(x, HANG + 0.012, -0.06), BRASS, Vector3.ZERO, 10)
	# The perch at the end, on a turned pole
	art.lathe([Vector2(0.012, 0), Vector2(0.012, 0.005), Vector2(0.004, 0.012), Vector2(0.0035, 0.205), Vector2(0.016, 0.21), Vector2(0.016, 0.214), Vector2(0, 0.214)], Vector3(PERCH.x, FLOOR, PERCH.z), "#4b7f79 r0.6", Vector3.ZERO, 14)
	for x: float in [-0.42, -0.1]: # The net's posts
		for z: float in [-0.13, 0.01]:
			art.cylinder(0.002, 0.07, Vector3(x, FLOOR + 0.035, z), "#2a2420 r0.7", Vector3.ZERO, 6)
	part(art.build(), Vector3.ZERO)
	var mesh := BowlingAssembly.new()
	for i: int in 17:
		mesh.tube([Vector3(-0.16 + i * 0.02, 0, -0.07), Vector3(-0.16 + i * 0.02, -0.007, 0), Vector3(-0.16 + i * 0.02, 0, 0.07)], 0.0006, "#cfc0a0 r0.9", 3)
	for i: int in 8:
		mesh.tube([Vector3(-0.16, 0, -0.07 + i * 0.02), Vector3(0, -0.007, -0.07 + i * 0.02), Vector3(0.16, 0, -0.07 + i * 0.02)], 0.0006, "#cfc0a0 r0.9", 3)
	_net = part(mesh.build(), Vector3(-0.26, FLOOR + 0.07, -0.06))
	for i: int in 2:
		var swing := pivot(Vector3(BARS[i], HANG + 0.01, -0.06))
		var one := BowlingAssembly.new()
		for z: float in [-0.022, 0.022]:
			one.tube([Vector3(0, 0, z * 0.6), Vector3(0, -ROPE, z)], 0.0009, "#d8cba6 r0.9", 4)
		one.cylinder(0.0024, 0.054, Vector3(0, -ROPE, 0), "#c9a05a r0.4", Vector3(90, 0, 0), 8)
		part(one.build(), Vector3.ZERO, swing)
		_trapezes.append(swing)


func _build_board() -> void:
	var art := BowlingAssembly.new()
	for z: float in [-0.014, 0.014]:
		art.tube([Vector3(LADDER.x, FLOOR, BOARD.z + z), Vector3(LADDER.x, BOARD.y + 0.02, BOARD.z + z)], 0.0022, "#cfc0a0 r0.7", 6)
	for i: int in 19:
		art.cylinder(0.0014, 0.028, Vector3(LADDER.x, FLOOR + 0.02 + i * 0.02, BOARD.z), "#cfc0a0 r0.7", Vector3(90, 0, 0), 6)
	art.box(Vector3(0.06, 0.003, 0.03), Vector3(BOARD.x - 0.018, BOARD.y - 0.003, BOARD.z), "#a8503f r0.6")
	for side: float in [-1.0, 1.0]: # Stays
		art.tube([Vector3(LADDER.x, BOARD.y - 0.01, BOARD.z), Vector3(LADDER.x - 0.02 + side * 0.05, FLOOR, BOARD.z - 0.09)], 0.0007, "#2a2420 r0.9", 3)
	# The rails its thimble runs on
	for z: float in [-0.013, 0.013]:
		art.tube([Vector3(POOL.x - 0.125, FLOOR + 0.004, POOL.z + z), Vector3(POOL.x + 0.13, FLOOR + 0.004, POOL.z + z)], 0.0016, "#6d6f6c r0.4 m0.8", 5)
	part(art.build(), Vector3.ZERO)
	_pool = pivot(Vector3(POOL.x, FLOOR, POOL.z))
	var cart := BowlingAssembly.new()
	cart.rounded(Vector3(0.05, 0.006, 0.034), 0.002, Vector3(0, 0.0125, 0), "#4b7f79 r0.6")
	for x: float in [-0.017, 0.017]:
		for z: float in [-0.013, 0.013]:
			cart.cylinder(0.0055, 0.003, Vector3(x, 0.0095, z), BRASS, Vector3(90, 0, 0), 12)
	# A silver thimble, upside down and full of water
	cart.lathe([Vector2(0, 0.001), Vector2(0.011, 0.001), Vector2(0.014, 0.006), Vector2(0.0185, 0.026), Vector2(0.0205, 0.027), Vector2(0.0205, 0.0295), Vector2(0.0175, 0.0295), Vector2(0.0125, 0.008), Vector2(0, 0.007)], Vector3(0, 0.0155, 0), "#c4c8ca r0.25 m0.9", Vector3.ZERO, 24)
	for ring: int in 4:
		for i: int in 14:
			var angle := TAU * (i + 0.5 * (ring % 2)) / 14.0
			var out := 0.0147 + ring * 0.0011
			cart.ball(Vector3.ONE * 0.0015, Vector3(cos(angle) * out, 0.024 + ring * 0.0052, sin(angle) * out), "#7c8082 r0.4 m0.8", Vector3.ZERO, 5)
	part(cart.build(), Vector3.ZERO, _pool)
	_water = cylinder(0.0172, 0.0008, Vector3(0, 0.0415, 0), "#5aa0a8 r0.05 m0.2", _pool)


func _build_gun() -> void:
	var art := BowlingAssembly.new()
	for z: float in [-0.022, 0.022]:
		art.prism(PackedVector2Array([Vector2(-0.05, -0.03), Vector2(0.02, -0.03), Vector2(0.014, 0.008), Vector2(-0.008, 0.012)]), 0.005, GUN + Vector3(0, -0.012, z), "#a8503f r0.6")
		art.cylinder(0.027, 0.005, GUN + Vector3(0.004, -0.026, z * 1.45), "#c9a05a r0.5", Vector3(90, 0, 0), 20)
		art.cylinder(0.019, 0.0056, GUN + Vector3(0.004, -0.026, z * 1.45), "#a8503f r0.6", Vector3(90, 0, 0), 20)
		art.cylinder(0.007, 0.008, GUN + Vector3(0.004, -0.026, z * 1.45), BRASS, Vector3(90, 0, 0), 12)
	# The hoop on its stand
	art.tube([Vector3(HOOP.x, FLOOR, HOOP.z), Vector3(HOOP.x, HOOP.y - HOOP_WIDE - 0.003, HOOP.z)], 0.0025, BRASS, 6)
	art.lathe([Vector2(0.018, 0), Vector2(0.018, 0.004), Vector2(0.004, 0.01)], Vector3(HOOP.x, FLOOR, HOOP.z), BRASS, Vector3.ZERO, 14)
	var round_: Array[Vector3] = []
	for i: int in 25:
		round_.append(HOOP + Vector3(0.012 * cos(TAU * i / 24.0), sin(TAU * i / 24.0), cos(TAU * i / 24.0)) * Vector3(1, 1, 1) * (HOOP_WIDE + 0.002))
	art.tube(round_, 0.0028, "#a8503f r0.5", 6)
	# A bell on a bracket, for the end of the flight
	art.tube([Vector3(GONG.x + 0.03, FLOOR, GONG.z), Vector3(GONG.x + 0.03, GONG.y + 0.05, GONG.z), Vector3(GONG.x + 0.02, GONG.y + 0.062, GONG.z), Vector3(GONG.x, GONG.y + 0.06, GONG.z)], 0.0025, "#3a3a3a r0.6 m0.5", 6)
	part(art.build(), Vector3.ZERO)
	_barrel = pivot(GUN)
	var tube_ := BowlingAssembly.new()
	tube_.lathe([Vector2(0, -0.035), Vector2(0.008, -0.034), Vector2(0.006, -0.028), Vector2(0.018, -0.024), Vector2(0.019, 0.0), Vector2(0.0145, 0.03), Vector2(0.0135, 0.066), Vector2(0.018, 0.069), Vector2(0.018, BARREL), Vector2(0.0105, BARREL), Vector2(0.0105, 0.03)], Vector3.ZERO, BRASS, Vector3(0, 0, -90), 20)
	part(tube_.build(), Vector3.ZERO, _barrel)
	var sheet := CylinderMesh.new()
	sheet.top_radius = HOOP_WIDE
	sheet.bottom_radius = HOOP_WIDE
	sheet.height = 0.0006
	sheet.radial_segments = 24
	sheet.material = Blocks.material("#e2d2aa r0.95")
	_paper = part(sheet, HOOP)
	_paper.rotation.z = PI / 2.0
	var rags := BowlingAssembly.new()
	for i: int in 9: # What is left of it afterward
		var angle := TAU * i / 9.0
		var out := Vector3(0, sin(angle), cos(angle))
		var next := Vector3(0, sin(angle + 0.62), cos(angle + 0.62))
		var flap := SurfaceTool.new()
		flap.begin(Mesh.PRIMITIVE_TRIANGLES)
		flap.set_material(Blocks.material("#e2d2aa r0.95"))
		for turn: int in 2:
			flap.set_normal(Vector3.LEFT if turn == 0 else Vector3.RIGHT)
			var corners: Array[Vector3] = [out * HOOP_WIDE, next * HOOP_WIDE, (out + next).normalized() * HOOP_WIDE * 0.5 + Vector3(0.008 + 0.004 * (i % 3), 0, 0)]
			for k: int in ([0, 1, 2] if turn == 0 else [0, 2, 1]):
				flap.add_vertex(corners[k])
		flap.index()
		rags.whole(flap.commit(), Transform3D.IDENTITY)
	_torn = part(rags.build(), HOOP)
	_gong = pivot(GONG + Vector3(0, 0.058, 0))
	var bell := BowlingAssembly.new()
	bell.lathe([Vector2(0.021, 0), Vector2(0.022, 0.003), Vector2(0.015, 0.014), Vector2(0.011, 0.028), Vector2(0.004, 0.034), Vector2(0, 0.035)], Vector3(0, -0.04, 0), BRASS, Vector3.ZERO, 20)
	bell.ball(Vector3.ONE * 0.008, Vector3(0, -0.041, 0), "#3a3a3a r0.5 m0.6", Vector3.ZERO, 8)
	part(bell.build(), Vector3.ZERO, _gong)


func _build_front() -> void:
	var art := BowlingAssembly.new()
	art.text("FLEA CIRCUS", 0.082, Vector3(0, FLOOR + 0.583, -0.2185), "#e2d2aa r0.7", "sign")
	art.text("CAPTAIN TUCK  ·  THREE ACTS", 0.026, Vector3(0, FLOOR + 0.532, -0.2185), "#e2d2aa r0.7", "sign")
	art.text("GIVE THE WORD AND HE JUMPS", 0.03, Vector3(-0.2, FLOOR - 0.004, 0.2265), "#e2d2aa r0.7", "sign")
	for i: int in 3: # Cups for a lamp to each act
		art.lathe([Vector2(0.017, 0), Vector2(0.017, 0.008), Vector2(0.01, 0.014)], Vector3(-0.07 + i * 0.07, FLOOR + 0.655, -0.228), BRASS, Vector3.ZERO, 14)
	part(art.build(), Vector3.ZERO)
	for i: int in 3:
		_lamps.append(ball(0.014, Vector3(-0.07 + i * 0.07, FLOOR + 0.677, -0.228), DULL))
	_slate = words("", 0.03, Vector3(0.34, FLOOR - 0.004, 0.2265), Color("e2d2aa"), "sign_light")
	for side: float in [-1.0, 1.0]: # Flags that go up at the end
		var pole := pivot(Vector3(side * 0.485, FLOOR + 0.6, -0.225))
		var flag := BowlingAssembly.new()
		flag.tube([Vector3.ZERO, Vector3(0, 0.17, 0)], 0.003, "#cfc0a0 r0.7", 6)
		var cloth := PackedVector2Array([Vector2(0, 0.165), Vector2(0, 0.105), Vector2(side * -0.1, 0.135)] if side > 0.0 else [Vector2(0, 0.105), Vector2(0, 0.165), Vector2(0.1, 0.135)])
		if side > 0.0:
			cloth.reverse()
		flag.prism(cloth, 0.002, Vector3.ZERO, "#a8503f r0.9")
		part(flag.build(), Vector3.ZERO, pole)
		_flags.append(pole)


func _build_flea() -> void:
	_flea = pivot(Vector3.ZERO)
	var art := BowlingAssembly.new()
	var shell := "#2b1710 r0.35"
	art.ball(Vector3(0.0062, 0.0056, 0.0036), Vector3(-0.0006, 0.0034, 0), shell, Vector3(0, 0, -18), 12)
	art.ball(Vector3(0.0028, 0.0026, 0.0024), Vector3(0.0032, 0.0046, 0), shell, Vector3.ZERO, 10)
	art.cylinder(0.0025, 0.0009, Vector3(0.0021, 0.0043, 0), "#d8402c r0.8", Vector3(0, 0, 70), 12)
	art.tube([Vector3(0.0032, 0.0058, 0), Vector3(0.0022, 0.0088, 0), Vector3(0.0002, 0.0098, 0)], 0.0005, "#f4ecd8 r0.9", 5) # His plume
	for side: float in [-1.0, 1.0]:
		art.tube([Vector3(-0.001, 0.0028, side * 0.0014), Vector3(-0.0034, 0.0044, side * 0.0024), Vector3(-0.0036, 0.0002, side * 0.0026)], 0.0004, shell, 4)
		art.tube([Vector3(0.0014, 0.0028, side * 0.001), Vector3(0.0024, 0.0014, side * 0.002), Vector3(0.0024, 0.0001, side * 0.0022)], 0.0003, shell, 4)
	var body := part(art.build(), Vector3.ZERO, _flea)
	body.scale = Vector3.ONE * 1.25
	body.visibility_range_end = 5.0


# --- The show ---

func _begin() -> void:
	_reset()
	set_process(true)
	_music.play()
	_say()


func _end() -> void:
	_music.stop()
	_reset()
	_place(0.0)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, FLOOR + 0.2, 0) - EYE), EYE - _station.position)


func _reset() -> void:
	falls = 0
	act = 0
	_on = 0
	doing = Doing.SWING
	_paper.show()
	_torn.hide()
	for one: MeshInstance3D in _lamps:
		one.material_override = null
	for pole: Node3D in _flags:
		pole.position.y = FLOOR + 0.42
	_flea.show()


func _say() -> void:
	_station.say_hint(LINES[act] + "      Falls  %d" % falls + ("      Best  %d" % best if best >= 0 else ""))


## The word is given.
func call_jump() -> void:
	match doing:
		Doing.SWING:
			var goal := bar_at(1) if _on == 0 else PERCH
			var from := _flea.position
			sound("pier_throwing_spring", from, -18.0, 2.2)
			if absf(goal.x - from.x) < GAP:
				if _on == 0:
					_hop(func() -> Vector3: return bar_at(1), 0.02, 0.2, func() -> void:
						_on = 1
						doing = Doing.SWING
						_catch())
				else:
					_hop(func() -> Vector3: return PERCH, 0.02, 0.2, func() -> void:
						_catch()
						_done_with_act())
			else:
				# Off he goes, and there is nothing there.
				var drift := cos(_time * SWINGS[_on]) * 0.05
				var down := Vector3(clampf(from.x + 0.03 + drift, -0.4, -0.12), FLOOR + 0.068, -0.06)
				_hop(func() -> Vector3: return down, 0.012, 0.3, func() -> void:
					_net_dip = 1.0
					sound("pier_throwing_canvas", down, -14.0, 1.7)
					_fell()
					_hop(func() -> Vector3: return down + Vector3(-0.01, 0, 0), 0.05, 0.4, func() -> void:
						_on = 0
						_hop(func() -> Vector3: return bar_at(0), 0.06, 0.45, func() -> void:
							doing = Doing.SWING
							_catch())))
		Doing.BOARD:
			sound("pier_throwing_spring", BOARD, -14.0, 1.7)
			_hop(func() -> Vector3: return POOL, 0.075, DIVE, _land_dive)
		Doing.GUN:
			var angle := _barrel.rotation.z
			_speed = Vector3(cos(angle), sin(angle), 0) * PUFF
			_flea.position = GUN + Vector3(cos(angle), sin(angle), 0) * BARREL
			_flea.show()
			_through = false
			doing = Doing.SHOT
			_dust.burst((_flea.position - Vector3.FORWARD * 0.0) / _dust.scale.x, Color("8a8478"), 0.5)
			sound("pier_rolling_pop", _flea.position, -4.0, 0.8)


func _land_dive() -> void:
	if absf(_pool.position.x - POOL.x) < POOL_WIDE:
		sound("pier_rolling_drip", POOL, 0.0, 1.1)
		_dust.burst((_pool.position + Vector3(0, 0.045, 0)) / _dust.scale.x, Color("bfe6ea"), 0.55)
		_flea.hide()
		doing = Doing.WAIT
		await get_tree().create_timer(0.7, false).timeout
		if not _station.in_use():
			return
		_flea.position = _pool.position + Vector3(0, 0.045, 0)
		_flea.show()
		_done_with_act()
	else:
		_fell()
		_thud(POOL)
		_climb()


## He walks to the ladder and goes up it, a rung at a time.
func _climb(rung := -1) -> void:
	if rung < 0:
		_hop(func() -> Vector3: return LADDER, 0.04, 0.45, _climb.bind(0))
	elif rung < 9:
		sound("pier_throwing_tick", _flea.position, -20.0, 1.6 + rung * 0.05)
		_hop(func() -> Vector3: return LADDER + Vector3(0, (rung + 1) * 0.0432, 0), 0.004, 0.07, _climb.bind(rung + 1))
	else:
		_hop(func() -> Vector3: return BOARD, 0.01, 0.15, func() -> void: doing = Doing.BOARD)


func _load_gun() -> void:
	_hop(func() -> Vector3: return GUN + Vector3(0.03, 0.035, 0.03), 0.09, 0.6, func() -> void:
		_flea.hide()
		sound("pier_rolling_cork", GUN, -12.0, 1.2)
		doing = Doing.GUN)


func _catch() -> void:
	sound("pier_throwing_tick", _flea.position, -10.0, 1.4)


func _thud(at: Vector3) -> void:
	sound("pier_rolling_soft", at, -12.0, 1.6)
	_dust.burst((at + Vector3(0, 0.004, 0)) / _dust.scale.x, Color("b39a63"), 0.4)


func _fell() -> void:
	falls += 1
	_say()


func _done_with_act() -> void:
	_lamps[act].material_override = Blocks.material(LIT)
	sound("pier_food_bell", _lamps[act].position, -10.0, 1.0 + act * 0.15)
	act += 1
	if act == 1:
		_climb()
		_say()
	elif act == 2:
		_load_gun()
		_say()
	else:
		_finish()


func _finish() -> void:
	doing = Doing.BOW
	_rest = 4.0
	act = 2
	var record := best < 0 or falls < best
	if record:
		best = falls
		_show_best()
	var how := "He never fell" if falls == 0 else "He fell once" if falls == 1 else "He fell %d times" % falls
	_station.say_hint(how + (". That is the best yet." if record else ".      Best  %d" % best))
	sound("pier_rolling_flag", _flags[0].position, -4.0)
	Pier.pay(self, "fleas", PRIZES[mini(falls, PRIZES.size() - 1)])
	fact("pier_fleas")


func _show_best() -> void:
	_slate.text = "FEWEST FALLS  %d" % best if best >= 0 else ""


# --- Moving ---

func bar_at(i: int) -> Vector3:
	var angle := _trapezes[i].rotation.z
	return Vector3(BARS[i] + sin(angle) * ROPE, HANG + 0.0125 - cos(angle) * ROPE, -0.06)


## Sends him to a place, which may move, and calls `then` when he is there.
func _hop(to: Callable, high: float, seconds: float, then: Callable) -> void:
	_from = _flea.position
	_to = to
	_high = high
	_long = seconds
	_gone = 0.0
	_then = then
	doing = Doing.FLY


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	_dust.tick(delta)
	_place(delta)
	if not _station.in_use():
		if not _dust.visible:
			set_process(false)
		return
	match doing:
		Doing.FLY:
			_gone = minf(_gone + delta / _long, 1.0)
			var goal: Vector3 = _to.call()
			_flea.position = _from.lerp(goal, _gone) + Vector3.UP * _high * 4.0 * _gone * (1.0 - _gone)
			_flea.rotation.z = -TAU * _gone if _long > 0.5 else 0.0
			if _gone >= 1.0:
				_flea.rotation.z = 0.0
				doing = Doing.WAIT
				_then.call()
		Doing.SHOT:
			_shoot(delta)
		Doing.BOW:
			for pole: Node3D in _flags:
				pole.position.y = move_toward(pole.position.y, FLOOR + 0.6, delta * 0.35)
			_flea.position.y = GONG.y - 0.13 + 0.03 * absf(sin(_rest * 6.0))
			_rest -= delta
			if _rest <= 0.0:
				_reset()
				_say()
	var goal := LOOKS[act] if doing != Doing.BOW else Vector3(0.03, FLOOR + 0.3, 0)
	_look = _look.lerp(goal, 1.0 - exp(-2.6 * delta))
	_station.field_of_view = lerpf(_station.field_of_view, 33.0 if doing != Doing.BOW else 58.0, 1.0 - exp(-2.6 * delta))
	var eye := Vector3(_look.x * 0.7, EYE.y - 0.03, EYE.z)
	_station.aim(global_transform * Transform3D(Basis.looking_at(_look - eye), eye))


func _shoot(delta: float) -> void:
	var before := _flea.position
	_speed.y -= PULL * delta
	_flea.position += _speed * delta
	_flea.rotation.z -= delta * 14.0
	if not _through and before.x < HOOP.x and _flea.position.x >= HOOP.x:
		if absf(_flea.position.y - HOOP.y) < HOOP_WIDE:
			_through = true
			_paper.hide()
			_torn.show()
			_dust.burst(HOOP / _dust.scale.x, Color("e2d2aa"), 0.6)
			sound("pier_food_paper", HOOP, 0.0, 1.3)
			# And on into the bell.
			_hop(func() -> Vector3: return GONG + Vector3(-0.018, 0.02, 0), 0.02, 0.35, func() -> void:
				_gong_swing = 1.0
				sound("pier_throwing_bell", GONG, -4.0, 1.9)
				_hop(func() -> Vector3: return Vector3(GONG.x - 0.05, FLOOR, GONG.z), 0.03, 0.35, _done_with_act))
			return
	if _flea.position.y < FLOOR or _flea.position.x > 0.47:
		_flea.position = Vector3(minf(_flea.position.x, 0.46), maxf(_flea.position.y, FLOOR), GUN.z)
		_flea.rotation.z = 0.0
		_fell()
		_thud(_flea.position)
		_load_gun()


## Everything that swings, runs or rocks by clockwork.
func _place(delta: float) -> void:
	for i: int in 2:
		_trapezes[i].rotation.z = 0.62 * sin(_time * SWINGS[i] + i * 2.0)
	_pool.position.x = POOL.x + POOL_SWAY * sin(_time * POOL_PACE)
	_barrel.rotation.z = deg_to_rad(44.0 + 27.0 * sin(_time * 1.25))
	_net_dip = move_toward(_net_dip, 0.0, delta * 2.2)
	_net.position.y = FLOOR + 0.07 - 0.02 * _net_dip * sin(_net_dip * 9.0)
	_gong_swing = move_toward(_gong_swing, 0.0, delta * 0.7)
	_gong.rotation.z = 0.7 * _gong_swing * sin(_gong_swing * 24.0)
	if doing == Doing.SWING:
		_flea.position = bar_at(_on)


## For pictures: any act, at its first moment.
func show_off(which := 0) -> void:
	act = which
	_look = LOOKS[which]
	if which == 1:
		_flea.position = BOARD
		doing = Doing.BOARD
	elif which == 2:
		doing = Doing.GUN
		_flea.hide()
