class_name PlantIceLane
extends Prop
## The ice tank of the cold water hall, and the lane beside it, where the shift
## slides blocks of ice at a target painted on the tiles.
##
## Four cans of water freeze in cold brine. One is lifted, its block slides out, and
## a pole shoves it down the lane. Four blocks make a set, and the ones that lie near
## the middle when all have stopped count. Each used can takes a while to freeze again,
## and only while the power is on.
##
## The lane runs along +X from the origin, where a block starts.

enum Step { AWAY, LIFTING, AIMING, SLIDING, WAITING }

const BLOCK := Vector3(0.8, 0.34, 0.34)
const TARGET := 21.2 # Meters down the lane.
const RINGS: Array[float] = [1.2, 0.8, 0.4, 0.14] # Radius, for 1, 2, 3 and 5 points.
const POINTS: Array[int] = [1, 2, 3, 5]
const CANS := 4
const TANK := Vector3(-2.9, 0, 0) # Its middle.
const TANK_SIZE := Vector3(2.0, 1.02, 1.8)
const CAN_APART := 0.47
const BEAM := 2.95
const FREEZES := 28.0 # Seconds.
const SLOWS := 0.5 # Meters a second, each second.
const SOFTEST := 1.4
const HARDEST := 6.4
const DRAWS := 2.9 # Seconds to pull the pole all the way back.
const WIDEST := 0.12 # Radians to either side.
const MELTS := 14.0
const LASTS := 150.0
const REST := Vector3(0, 0.02, 0)

var step := Step.AWAY
## How far each can has frozen, from 0 to 1.
var frozen: Array[float] = [1.0, 1.0, 1.0, 1.0]
var aim := 0.0
var drawn := 0.0
var best := 0
var last := 0
var frost := 1.0

var _blocks: Array[Block] = []
var _set: Array[Block] = []
var _ready_block: Block
var _basement: Basement
var _station: PropStation
var _cans: Array[Node3D] = []
var _water: Array[StandardMaterial3D] = []
var _hook: Node3D
var _chain: MeshInstance3D
var _pole: Node3D
var _rider: MeshInstance3D # On the brass strip, where the last shove was let go.
var _slide: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _pipe: StandardMaterial3D
var _mist: CPUParticles3D
var _board: Array[Label3D] = []
var _view := Transform3D.IDENTITY
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _rested := 0.0
var _shoving := false


func _ready() -> void:
	remember()
	_basement = Basement.of(self)
	frost = 1.0 if _basement.power() else 0.0
	_build_tank()
	_build_hoist()
	_build_lamp()
	_paint_lane()
	_build_pole()
	_build_board()
	_slide = loop("loop_plant_ice", Vector3.ZERO, -10.0, 40.0)
	_motor = loop("loop_plant_hoist", Vector3(-1.5, BEAM, 0), -12.0, 18.0)
	_station = station("Slide a block of ice", "", Vector3(0.5, 1.2, 0.5), Vector3(-1.5, 0.75, 1.0), Vector3(-1.75, 1.95, 0.45), Vector3(1.4, 0.1, 0))
	_view = _station.view.global_transform
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_show_board()


func capture() -> Variant:
	return {"frozen": frozen.duplicate(), "best": best, "last": last}


func restore(state: Variant) -> void:
	var kept: Array = state.get("frozen", frozen)
	for i: int in CANS:
		frozen[i] = float(kept[i]) if i < kept.size() else 1.0
	best = int(state.get("best", 0))
	last = int(state.get("last", 0))
	_show_board()


func _can_x(i: int) -> float:
	return TANK.x + (i - (CANS - 1) / 2.0) * CAN_APART


func _build_tank() -> void:
	var made := BowlingAssembly.new()
	var half := TANK_SIZE / 2.0
	var steel := "#5d8ba0 r0.45"
	var dark := "#3c4a4f r0.5 m0.3"
	made.box(Vector3(TANK_SIZE.x + 0.1, 0.08, TANK_SIZE.z + 0.1), Vector3(TANK.x, 0.04, 0), PlantKit.BLACK)
	made.box(Vector3(TANK_SIZE.x, 0.84, TANK_SIZE.z), Vector3(TANK.x, 0.5, 0), steel)
	for y: float in [0.13, 0.9]:
		made.box(Vector3(TANK_SIZE.x + 0.05, 0.07, TANK_SIZE.z + 0.05), Vector3(TANK.x, y, 0), dark)
	for x: float in [-half.x, -0.34, 0.34, half.x]:
		for z: float in [-half.z, half.z]:
			made.box(Vector3(0.07, 0.8, 0.05), Vector3(TANK.x + x * 0.985, 0.5, z), dark)
			for i: int in 6:
				made.cylinder(0.014, 0.02, Vector3(TANK.x + x * 0.985, 0.18 + i * 0.13, z + signf(z) * 0.028), PlantKit.STEEL, Vector3(90, 0, 0), 6)
	# The deck: oak planks round the four openings.
	var oak := "#6d4c2c r0.65"
	for side: float in [-1.0, 1.0]:
		for k: int in 3:
			made.box(Vector3(TANK_SIZE.x + 0.04, 0.05, 0.2), Vector3(TANK.x, 0.965, side * (0.345 + k * 0.215)), oak)
	for i: int in CANS + 1:
		var x := TANK.x + (i - CANS / 2.0) * CAN_APART
		made.box(Vector3(0.05 if i > 0 and i < CANS else 0.1, 0.05, 0.48), Vector3(x, 0.965, 0), oak)
	made.box(Vector3(TANK_SIZE.x - 0.04, 0.02, 0.5), Vector3(TANK.x, 0.88, 0), "#16282e r0.05") # Brine.
	made.rounded(Vector3(0.6, 0.17, 0.012), 0.004, Vector3(TANK.x, 0.62, half.z + 0.01), PlantKit.BRASS)
	made.text("ICE TANK", 0.07, Vector3(TANK.x, 0.645, half.z + 0.018), "#1a1814 r0.6", "deco")
	made.text("FOUR CANS  100 LB EACH", 0.028, Vector3(TANK.x, 0.575, half.z + 0.018), "#1a1814 r0.6", "sign")
	part(made.build(), Vector3.ZERO)
	Blocks.add_shape(self, "Tank", Vector3(TANK_SIZE.x + 0.05, 1.0, TANK_SIZE.z + 0.05), Vector3(TANK.x, 0.5, 0))
	# The cold pipes to and from the chiller. They are white with frost while it runs.
	_pipe = StandardMaterial3D.new()
	_pipe.vertex_color_use_as_albedo = false
	_pipe.roughness = 0.9
	var cold := BowlingAssembly.new()
	for k: int in 2:
		var x := -2.45 + k * 0.32
		var over := 3.12 + k * 0.17
		var into := Vector3(-0.3 + k * 0.4, 1.75 - k * 0.5, 5.96)
		cold.tube([Vector3(x, 0.98, 0.72), Vector3(x, over, 0.72), Vector3(x, over, 5.55), Vector3(into.x, over, 5.55), Vector3(into.x, into.y, 5.55), Vector3(into.x, into.y, 6.05)], 0.065, "#ffffff r0.9", 12)
		for at: Vector3 in [Vector3(x, 1.03, 0.72), Vector3(x, over - 0.13, 0.72), Vector3(into.x, over - 0.13, 5.55), Vector3(into.x, 2.4, 5.55)]:
			cold.cylinder(0.095, 0.05, at, "#ffffff r0.9", Vector3.ZERO, 14)
		for z: float in [1.9, 3.6]:
			cold.box(Vector3(0.02, 3.75 - over, 0.02), Vector3(x, (3.75 + over) / 2.0, z if z < 0.9 else z), "#ffffff r0.9")
	var pipes := part(cold.build(), Vector3.ZERO)
	pipes.material_override = _pipe
	_mist = PlantKit.steam(self, Vector3(TANK.x, 1.0, 0), Vector3.RIGHT, 16, 0.25)
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_mist.emission_box_extents = Vector3(0.85, 0.02, 0.6)
	_mist.gravity = Vector3(0, -0.12, 0)
	_mist.lifetime = 2.6
	_mist.scale_amount_max = 2.2
	_mist.color = Color(1, 1, 1, 0.35)


func _build_hoist() -> void:
	var made := BowlingAssembly.new()
	var iron := "#2a3032 r0.5"
	for y: float in [0.0, 0.16]:
		made.box(Vector3(4.6, 0.025, 0.12), Vector3(-1.7, BEAM + y, 0), iron)
	made.box(Vector3(4.6, 0.16, 0.02), Vector3(-1.7, BEAM + 0.08, 0), iron)
	for x: float in [-3.8, -1.7, 0.4]:
		made.cylinder(0.018, 3.75 - BEAM - 0.16, Vector3(x, (3.75 + BEAM + 0.16) / 2.0, 0), iron, Vector3.ZERO, 8)
		made.box(Vector3(0.18, 0.02, 0.18), Vector3(x, 3.735, 0), iron)
	part(made.build(), Vector3.ZERO)
	for i: int in CANS:
		var can := pivot(Vector3(_can_x(i), 0.02, 0))
		var tin := BowlingAssembly.new()
		var zinc := "#8f999b r0.4 m0.6"
		tin.add(PlantKit.square([Vector2(0, 0), Vector2(0.185, 0), Vector2(0.202, 0.92), Vector2(0.19, 0.92), Vector2(0.177, 0.03), Vector2(0, 0.03)]), Vector3.ZERO, zinc)
		for x: float in [-0.2, 0.2]:
			tin.box(Vector3(0.02, 0.05, 0.4), Vector3(x, 0.9, 0), "#5e6668 r0.45 m0.5")
		for z: float in [-0.2, 0.2]:
			tin.box(Vector3(0.4, 0.05, 0.02), Vector3(0, 0.9, z), "#5e6668 r0.45 m0.5")
		tin.tube([Vector3(0, 0.9, -0.2), Vector3(0, 1.02, -0.1), Vector3(0, 1.02, 0.1), Vector3(0, 0.9, 0.2)], 0.012, PlantKit.STEEL)
		part(tin.build(), Vector3.ZERO, can)
		var top := box(Vector3(0.36, 0.02, 0.36), Vector3(0, 0.86, 0), "#ffffff r0.2", can)
		var look := StandardMaterial3D.new()
		top.material_override = look
		_water.append(look)
		_cans.append(can)
	_hook = pivot(Vector3(_can_x(CANS - 1), BEAM - 0.5, 0))
	var gear := BowlingAssembly.new()
	gear.box(Vector3(0.1, 0.16, 0.08), Vector3(0, 0.2, 0), "#a87a1e r0.45")
	gear.tube([Vector3(0, 0.12, 0), Vector3(0, 0.05, 0), Vector3(0.045, 0.01, 0), Vector3(0.04, -0.045, 0), Vector3(-0.01, -0.06, 0), Vector3(-0.045, -0.03, 0)], 0.013, PlantKit.STEEL)
	part(gear.build(), Vector3.ZERO, _hook)
	_chain = cylinder(0.01, 1.0, Vector3.ZERO, "#5e6466 r0.4 m0.6")
	_stretch_chain()


## An enamel shade like the others in this hall, over the tank.
func _build_lamp() -> void:
	var at := Vector3(-1.5, 2.98, 0.75)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.275, 0), Vector2(0.29, 0), Vector2(0.24, 0.1), Vector2(0.09, 0.2), Vector2(0.05, 0.3), Vector2(0, 0.3)], at, PlantKit.GREEN, Vector3.ZERO, 24)
	made.cylinder(0.27, 0.005, at + Vector3(0, 0.02, 0), "#d9d5c4 r0.4", Vector3.ZERO, 24)
	made.cylinder(0.014, 0.47, at + Vector3(0, 0.53, 0), PlantKit.BLACK, Vector3.ZERO, 8)
	made.cylinder(0.08, 0.03, at + Vector3(0, 0.755, 0), PlantKit.BLACK)
	part(made.build(), Vector3.ZERO)
	_bulb = cylinder(0.09, 0.02, at + Vector3(0, 0.005, 0), "#f2f4e8 r0.4 g2.5")
	_light = lamp(at + Vector3(0, -0.12, 0), Color("dfe8d8"), 1.1, 6.5)


func _stretch_chain() -> void:
	var foot := _hook.position.y + 0.26
	_chain.scale.y = maxf(BEAM - foot, 0.01)
	_chain.position = Vector3(_hook.position.x, (BEAM + foot) / 2.0, 0)


## Worn paint on the tiles.
func _paint_lane() -> void:
	var made := BowlingAssembly.new()
	var colors: Array[String] = ["#7d3428 r0.75", "#c4b993 r0.75", "#2c5244 r0.75", "#c4b993 r0.75"]
	for i: int in RINGS.size():
		made.cylinder(RINGS[i], 0.003 + 0.0025 * i, Vector3(TARGET, 0.0015 + 0.00125 * i, 0), colors[i], Vector3.ZERO, 48)
	for z: float in [-1.27, 1.27]:
		made.box(Vector3(TARGET + 1.6, 0.003, 0.05), Vector3((TARGET + 1.6) / 2.0 + 0.6, 0.0015, z), colors[1])
	made.box(Vector3(0.05, 0.003, 2.5), Vector3(0.62, 0.0015, 0), colors[1])
	made.box(Vector3(TARGET - 0.65, 0.003, 0.02), Vector3((TARGET + 0.65) / 2.0, 0.0015, 0), colors[1])
	# A brass strip beside the pole shows how far it is drawn back.
	made.box(Vector3(0.7, 0.006, 0.07), Vector3(-0.73, 0.003, -0.3), PlantKit.BRASS)
	for i: int in 9:
		made.box(Vector3(0.01, 0.002, 0.07 if i % 4 == 0 else 0.04), Vector3(-0.43 - i * 0.075, 0.007, -0.3), PlantKit.BLACK)
	var paint := part(made.build(), Vector3.ZERO)
	paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_pole() -> void:
	_pole = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.tube([Vector3(-0.5, 0.17, 0), Vector3(-0.75, 0.24, 0), Vector3(-2.3, 0.95, 0)], 0.019, "#7a5a34 r0.55", 10)
	made.box(Vector3(0.03, 0.12, 0.3), Vector3(-0.43, 0.17, 0), PlantKit.STEEL)
	made.tube([Vector3(-0.44, 0.17, -0.12), Vector3(-0.56, 0.18, 0), Vector3(-0.44, 0.17, 0.12)], 0.011, PlantKit.STEEL)
	made.cylinder(0.026, 0.12, Vector3(-0.58, 0.19, 0), PlantKit.BRASS, Vector3(0, 0, 105), 12)
	part(made.build(), Vector3.ZERO, _pole)
	_rider = box(Vector3(0.018, 0.014, 0.1), Vector3.ZERO, "#b8442c r0.5")
	_rider.hide()
	_stow_pole()


func _stow_pole() -> void:
	_pole.transform = Transform3D(Basis.from_euler(Vector3(0, 0, -0.42)), Vector3(-0.75, -0.17, 1.06))


## A slate on the end of the tank, for the points.
func _build_board() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.03, 0.56, 0.86), Vector3(-1.865, 0.56, 0), "#5b3a22 r0.6")
	made.box(Vector3(0.01, 0.5, 0.8), Vector3(-1.848, 0.56, 0), "#23282a r0.85")
	part(made.build(), Vector3.ZERO)
	for i: int in 3:
		var line := words("", 0.085 if i < 2 else 0.045, Vector3(-1.84, [0.68, 0.55, 0.4][i], 0), Color("d9d8cf"), "hand")
		line.rotation.y = PI / 2.0
		_board.append(line)
	_board[2].text = "Middle 5    Then 3, 2, 1"


func _show_board() -> void:
	_board[0].text = "Last set   %d" % last
	_board[1].text = "Best set   %d" % best


func _on_began() -> void:
	for block: Block in _blocks:
		block.pass_through(_station.player)
	_view = _station.view.global_transform
	_next()


func _on_finished() -> void:
	drawn = 0.0
	if step == Step.SLIDING:
		_count_up(true)
	if step != Step.LIFTING:
		step = Step.AWAY
	_stow_pole()


## Gets the next block ready, or says how long the water still needs.
func _next() -> void:
	if step == Step.LIFTING:
		return
	if _set.size() >= CANS:
		for block: Block in _blocks:
			block.melt()
		_set.clear()
	if _ready_block != null:
		_aim()
		return
	var found := frozen.find_custom(func(value: float) -> bool: return value >= 1.0)
	if found < 0:
		step = Step.WAITING
		return
	_lift(found)


func _lift(i: int) -> void:
	step = Step.LIFTING
	_station.say_hint("[Esc]  Step back")
	var can := _cans[i]
	var home := Vector3(_can_x(i), 0.02, 0)
	var lift := func(at: Vector3) -> void:
		can.position = at
		_hook.position = at + Vector3(0, 1.06, 0)
		_stretch_chain()
	_motor.play()
	var up := create_tween()
	up.tween_method(func(at: Vector3) -> void:
		_hook.position = at
		_stretch_chain(), _hook.position, home + Vector3(0, 1.06, 0), 0.5)
	up.tween_method(lift, home, Vector3(home.x, 1.12, 0), 1.0).set_trans(Tween.TRANS_SINE)
	up.tween_method(lift, Vector3(home.x, 1.12, 0), Vector3(-0.98, 1.12, 0), 1.1).set_trans(Tween.TRANS_SINE)
	up.tween_method(lift, Vector3(-0.98, 1.12, 0), Vector3(-0.98, 0.3, 0), 0.7).set_trans(Tween.TRANS_SINE)
	await up.finished
	# Tipped over, it lets go of its block.
	var over := create_tween()
	over.tween_property(can, "rotation:z", -PI / 2.0, 0.55).set_trans(Tween.TRANS_SINE)
	over.parallel().tween_property(can, "position", Vector3(-0.98, 0.24, 0), 0.55)
	over.parallel().tween_method(func(k: float) -> void:
		_hook.position = Vector3(-0.98 + k * 0.7, 1.36 - k * 0.85, 0)
		_stretch_chain(), 0.0, 1.0, 0.55)
	await over.finished
	frozen[i] = 0.0
	sound("plant_ice_out", Vector3(0, 0.2, 0), 2.0)
	var block := Block.new()
	block.lane = self
	add_child(block)
	_blocks.append(block)
	_ready_block = block
	block.freeze = true
	if _station.in_use():
		block.pass_through(_station.player)
	else:
		block.pass_through(get_tree().get_first_node_in_group(&"player") as Player)
	var out := create_tween()
	out.tween_method(func(x: float) -> void: block.position = Vector3(x, REST.y, 0), -0.5, 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await out.finished
	var back := create_tween()
	back.tween_property(can, "rotation:z", 0.0, 0.4)
	back.parallel().tween_method(lift, Vector3(-0.98, 0.3, 0), Vector3(-0.98, 1.12, 0), 0.6)
	back.tween_method(lift, Vector3(-0.98, 1.12, 0), Vector3(home.x, 1.12, 0), 0.8).set_trans(Tween.TRANS_SINE)
	back.tween_callback(func() -> void: sound("plant_bubble", Vector3(home.x, 0.9, 0), -6.0))
	back.tween_method(lift, Vector3(home.x, 1.12, 0), home, 0.8).set_trans(Tween.TRANS_SINE)
	back.tween_callback(func() -> void:
		_motor.stop()
		if step == Step.LIFTING:
			step = Step.AWAY
			if _station.in_use():
				_aim())


func _aim() -> void:
	step = Step.AIMING
	drawn = 0.0
	_hint()


func _hint() -> void:
	_station.say_hint("[A] [D]  Aim      [Space]  Hold to draw back, let go to shove      [Esc]  Step back")


func shove(strength: float) -> void:
	var block := _ready_block
	_ready_block = null
	_shoving = true
	_rider.position = Vector3(-0.43 - 0.6 * strength, 0.01, -0.3)
	_rider.show()
	var push := create_tween()
	push.tween_property(self, "drawn", -0.12, 0.09)
	await push.finished
	step = Step.SLIDING
	_rested = 0.0
	_set.append(block)
	block.go(lerpf(SOFTEST, HARDEST, strength), aim)
	sound("plant_ice_knock", Vector3(0, 0.2, 0), 0.0, 0.9)
	var home := create_tween()
	home.tween_property(self, "drawn", 0.0, 0.5)
	_shoving = false
	fact("plant_ice")


## Points for a block, by how far its middle is from the target's.
func points(block: Block) -> int:
	var gap := Vector2(block.position.x - TARGET, block.position.z).length()
	var found := 0
	for i: int in RINGS.size():
		if gap <= RINGS[i]:
			found = POINTS[i]
	return found


func set_points() -> int:
	var sum := 0
	for block: Block in _set:
		if is_instance_valid(block):
			sum += points(block)
	return sum


## Says where the last block lies if it missed the target, so the next can do better.
func _miss() -> String:
	var block := _set.back() as Block if not _set.is_empty() and is_instance_valid(_set.back()) else null
	if block == null or points(block) > 0:
		return ""
	var along := block.position.x - TARGET
	var side := block.position.z
	var feet := maxi(roundi(maxf(absf(along), absf(side)) * 3.281), 1)
	var where := ("short of" if along < 0.0 else "past") if absf(along) >= absf(side) else ("to the left of" if side < 0.0 else "to the right of")
	return "The block stopped %d feet %s the middle. " % [feet, where]


func _count_up(quietly := false) -> void:
	var sum := set_points()
	var line := _miss() + "%d of %d blocks. %d points so far." % [_set.size(), CANS, sum]
	if _set.size() >= CANS:
		last = sum
		line = _miss() + "%d points for four blocks." % sum
		if sum > best:
			best = sum
			line += " That is the best set yet."
			if not quietly:
				sound("plant_chess", Vector3(-1.8, 0.6, 0), -4.0)
		_show_board()
	if not quietly:
		Captions.say(self, line)


func _process(delta: float) -> void:
	var near := PlantKit.is_near(self, 34.0)
	var cold := _basement.power()
	for i: int in CANS:
		if cold and frozen[i] < 1.0 and _cans[i].position.y < 0.1:
			frozen[i] = minf(frozen[i] + delta / FREEZES, 1.0)
	frost = move_toward(frost, 1.0 if cold else 0.0, delta / 40.0)
	if not near:
		return
	_pipe.albedo_color = Color("#5d8ba0").lerp(Color("#eef4f6"), smoothstep(0.0, 1.0, frost))
	_mist.emitting = frost > 0.3
	_light.visible = cold
	_bulb.visible = cold
	for i: int in CANS:
		_water[i].albedo_color = Color("#24404a").lerp(Color("#dcebf0"), frozen[i])
		_water[i].roughness = lerpf(0.03, 0.35, frozen[i])
	if _station.in_use():
		_play(delta)
	_listen()


func _play(delta: float) -> void:
	match step:
		Step.AIMING:
			if not _shoving:
				aim = clampf(aim + _station.stick().x * delta * 0.07, -WIDEST, WIDEST)
				_ready_block.rotation.y = -aim
				if _station.is_held():
					drawn = minf(drawn + delta / DRAWS, 1.0)
				elif drawn > 0.04:
					shove(drawn)
				else:
					drawn = 0.0
		Step.SLIDING:
			_rested = _rested + delta if _is_still() else 0.0
			if _rested > 1.0:
				_count_up()
				step = Step.AWAY
				await get_tree().create_timer(1.6, false).timeout
				if _station.in_use() and step == Step.AWAY:
					_next()
		Step.WAITING:
			var most := 0.0
			for value: float in frozen:
				most = maxf(most, value)
			if most >= 1.0:
				_next()
			elif not _basement.power():
				_station.say_hint("The water freezes only while the power is on.      [Esc]  Step back")
			else:
				_station.say_hint("The water is freezing. The next block is ready in %d seconds.      [Esc]  Step back" % ceili((1.0 - most) * FREEZES))
	if step == Step.AIMING or step == Step.SLIDING:
		_pole.transform = Transform3D(Basis(Vector3.UP, -aim), Basis(Vector3.UP, -aim) * Vector3(-0.6 * drawn, 0, 0))
	else:
		_stow_pole()
	# The view follows the block down the lane.
	var goal := _view
	if step == Step.SLIDING and not _set.is_empty() and is_instance_valid(_set.back()):
		var lead := _set.back() as Block
		if lead.position.x > 1.0:
			var eye := to_global(Vector3(clampf(lead.position.x - 3.4, -1.45, TARGET - 3.6), 1.7, 0))
			var focus := to_global(Vector3(minf(lead.position.x + 3.0, TARGET), 0.1, 0))
			goal = Transform3D(Basis.looking_at(focus - eye), eye)
	elif step == Step.AWAY:
		goal = _station.view.global_transform
	_station.aim(_station.view.global_transform.interpolate_with(goal, 1.0 - exp(-4.0 * delta)))


func _is_still() -> bool:
	return _blocks.all(func(block: Block) -> bool: return block.freeze or block.linear_velocity.length() < 0.02)


func _listen() -> void:
	var fastest: Block = null
	for block: Block in _blocks:
		if not block.freeze and block.linear_velocity.length() > 0.08 and (fastest == null or block.linear_velocity.length() > fastest.linear_velocity.length()):
			fastest = block
	if (fastest != null) != _slide.playing:
		_slide.playing = fastest != null
	if fastest != null:
		_slide.position = fastest.position
		_slide.volume_db = lerpf(-26.0, -4.0, minf(fastest.linear_velocity.length() / 4.0, 1.0))
		_slide.pitch_scale = 0.7 + 0.1 * fastest.linear_velocity.length()


func forget(block: Block) -> void:
	_blocks.erase(block)
	_set.erase(block)
	if _ready_block == block:
		_ready_block = null


## A block of ice. It slides a long way, turns when it is hit, can be pushed along by
## walking into it, and melts.
class Block extends RigidBody3D:
	var lane: PlantIceLane

	var _age := 0.0
	var _melting := 0.0
	var _shape: Node3D
	var _puddle: MeshInstance3D
	var _apart: Player # Whoever it doesn't touch, until they are clear of it.
	var _quiet := 0.0

	func _init() -> void:
		name = "Ice"
		mass = 45.0
		axis_lock_angular_x = true
		axis_lock_angular_z = true
		axis_lock_linear_y = true
		gravity_scale = 0.0
		can_sleep = false
		linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		var slick := PhysicsMaterial.new()
		slick.friction = 0.0
		slick.bounce = 0.35
		physics_material_override = slick
		continuous_cd = true
		contact_monitor = true
		max_contacts_reported = 3
		body_entered.connect(_on_hit)
		var solid := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = BLOCK
		solid.shape = bounds
		solid.position.y = BLOCK.y / 2.0
		add_child(solid)
		_shape = Node3D.new()
		add_child(_shape)
		var ice := MeshInstance3D.new()
		ice.mesh = Blocks.rounded_mesh(BLOCK, 0.035, "#c9e4ec r0.06 a0.5")
		ice.position.y = BLOCK.y / 2.0
		_shape.add_child(ice)
		# Trapped air makes the middle white.
		var core := MeshInstance3D.new()
		core.mesh = Shapes.sphere(Vector3(0.66, 0.2, 0.2), Blocks.material("#f4fafb r0.9 a0.45"), 14)
		core.position.y = BLOCK.y / 2.0
		_shape.add_child(core)
		_puddle = MeshInstance3D.new()
		_puddle.mesh = Blocks.cylinder_mesh(Vector3(1.1, 0.003, 0.72), "#3d5157 r0.02 a0.35")
		_puddle.position.y = -0.008
		_puddle.scale = Vector3(0.01, 1, 0.01)
		add_child(_puddle)
		for node: Node in find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	## Walks through this player until they are clear of it.
	func pass_through(player: Player) -> void:
		if player == null or _apart == player:
			return
		_apart = player
		add_collision_exception_with(player)

	func go(speed: float, turned: float) -> void:
		freeze = false
		linear_velocity = lane.global_basis * Vector3(cos(turned), 0, sin(turned)) * speed

	func melt() -> void:
		if _melting == 0.0:
			_melting = 0.001

	func _physics_process(delta: float) -> void:
		_quiet = maxf(_quiet - delta, 0.0)
		_wear(delta)
		_meet_player()
		if freeze:
			return
		linear_velocity = Vector3(linear_velocity.x, 0, linear_velocity.z).move_toward(Vector3.ZERO, SLOWS * delta)
		angular_velocity = Vector3(0, move_toward(angular_velocity.y, 0.0, 0.35 * delta), 0)

	func _wear(delta: float) -> void:
		_age += delta
		if _age > LASTS and self != lane._ready_block:
			melt()
		if _melting == 0.0:
			return
		_melting += delta / MELTS
		var left := clampf(1.0 - _melting, 0.02, 1.0)
		_shape.scale = Vector3(lerpf(0.5, 1.0, left), left, lerpf(0.4, 1.0, left))
		_shape.visible = _melting < 1.0
		var wide := clampf(_melting * 1.3, 0.01, 1.0) * clampf((1.6 - _melting) / 0.4, 0.01, 1.0)
		_puddle.scale = Vector3(wide, 1, wide)
		if _melting > 0.6:
			collision_layer = 0
		if _melting > 1.6:
			lane.forget(self)
			queue_free()

	func _meet_player() -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player == null:
			return
		var gap := global_position - player.global_position
		var off := Vector2(gap.x, gap.z).length()
		if _apart != null:
			if off > 0.95 and not lane._station.in_use():
				remove_collision_exception_with(_apart)
				_apart = null
			return
		if off > 0.85 or absf(gap.y) > 0.5 or player.station != null:
			return
		var way := Vector3(player.velocity.x, 0, player.velocity.z)
		var wish := Input.get_vector(&"left", &"right", &"forward", &"back")
		if way.length() < 0.5 and wish != Vector2.ZERO: # Standing against it and pushing.
			way = Basis(Vector3.UP, player.yaw) * Vector3(wish.x, 0, wish.y) * 1.5
		if way.dot(gap) <= 0.0 or way.length() < 0.5 or linear_velocity.length() > way.length():
			return
		if freeze: # The one that lay ready has been kicked off its place.
			freeze = false
			lane._ready_block = null
		linear_velocity = way * 1.15
		angular_velocity.y += clampf(way.cross(gap).y * -0.4, -0.6, 0.6)

	func _on_hit(_body: Node) -> void:
		if _quiet > 0.0 or linear_velocity.length() < 0.15:
			return
		_quiet = 0.2
		Sounds.play(self, "plant_ice_knock", Vector3.ZERO, lerpf(-16.0, 2.0, minf(linear_velocity.length() / 3.0, 1.0)), randf_range(0.92, 1.08))
