class_name TrickBench
extends Prop
## Where the puppets are made: spare heads on dowels, spare hands, wire, and a
## jar of eyes. A head taken from here goes on the monster in the street.
##
## The bench and its board come from the prop's boxes.

const TOP := 0.88
const HEAD_PLACES: Array[float] = [-0.62, -0.36, -0.1]
const BRASS := "#b78a48"
const STEEL := "#8d8f8e"

var lit := true

var _heads: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _light: OmniLight3D
var _bulb: StandardMaterial3D
var _switch: Interactable
var _knuckles: Array[Node3D] = []
var _tween: Tween


func _ready() -> void:
	remember()
	var still := TrickModel.new()
	for i: int in HEAD_PLACES.size():
		var at := Vector3(HEAD_PLACES[i], TOP, -0.06 if i % 2 == 0 else 0.02)
		still.rod(0.12, 0.02, at + Vector3.UP * 0.01, "#5a3a24")
		still.rod(0.022, 0.13, at + Vector3.UP * 0.07, "#a98a62")
		var head := TrickMonster.make_head(i)
		head.position = at + Vector3(0, 0.125, -0.01)
		head.rotation.y = [0.3, -0.25, 0.1][i]
		add_child(head)
		_heads.append(head)
		_handles.append(handle("Fit " + TrickMonster.HEADS[i], Vector3(0.23, 0.32, 0.26), at + Vector3.UP * 0.17, _fit.bind(i)))
	_build_board(still)
	_build_table(still)
	_build_hand()
	_build_lamp()
	still.put(self)
	FloorManager.when_complete(_find_stage)
	Blocks.light_from_probes(self)


func capture() -> bool:
	return lit


func restore(state: bool) -> void:
	lit = state
	_show_lamp()


func _find_stage() -> void:
	var stage := TrickSet.of(self)
	if stage != null:
		stage.head_changed.connect(_show_heads)
		_show_heads(int(stage.now[TrickPuppet.HEAD]))


func _fit(_by: Player, kind: int) -> void:
	var stage := TrickSet.of(self)
	if stage == null:
		return
	stage.fit_head(kind)
	sound("splice", _handles[kind].position, -8.0, 0.8)
	Captions.say(self, "The monster is wearing %s." % TrickMonster.HEADS[kind])


func _show_heads(worn: int) -> void:
	for i: int in _heads.size():
		_heads[i].visible = i != worn
		_handles[i].enabled = i != worn


## Spare parts hung on the board behind the bench.
func _build_board(still: TrickModel) -> void:
	const BACK := -0.262
	for i: int in 4: # Hands, in pairs.
		var at := Vector3(-0.66 + i * 0.15, 1.52 - (i % 2) * 0.03, BACK + 0.035)
		var coat: String = [TrickMonster.COAT, TrickMonster.COAT, "#6d5a72", "#dcd0b2"][i]
		still.bar(at + Vector3(0, 0.1, -0.03), at + Vector3(0, 0.1, 0.01), 0.006, STEEL, TrickModel.METAL)
		still.bar(at + Vector3(0, 0.1, 0.004), at + Vector3(0, 0.02, 0), 0.007, STEEL, TrickModel.METAL)
		still.ball(Vector3(0.1, 0.09, 0.06), at, coat)
		for finger: int in 3:
			var spread := (finger - 1) * 0.034
			still.ball(Vector3(0.03, 0.066, 0.032), at + Vector3(spread, -0.05, 0.004), coat, Vector3(0, 0, spread * 6.0))
			still.ball(Vector3(0.019, 0.028, 0.02), at + Vector3(spread * 1.25, -0.082, 0.006), TrickMonster.BONE)
	for i: int in 3: # Coils of wire.
		var at := Vector3(0.03 + i * 0.17, 1.5, BACK + 0.02)
		still.bar(at + Vector3(0, 0.06, -0.02), at + Vector3(0, 0.06, 0.02), 0.007, STEEL, TrickModel.METAL)
		for turn: int in 4:
			var path: Array[Vector3] = []
			for step: int in 21:
				var angle := TAU * step / 20.0
				path.append(at + Vector3(sin(angle) * (0.057 + turn % 2 * 0.004), cos(angle) * 0.06 - turn * 0.002, turn * 0.0055 - 0.006))
			still.tube(path, 0.0026, [BRASS, STEEL, "#8c4a2c"][i], TrickModel.METAL)
	for i: int in 5: # Pliers, files and a small saw.
		var at := Vector3(0.54 + i * 0.065, 1.5, BACK + 0.012)
		still.bar(at + Vector3(0, 0.06, 0), at + Vector3(0, -0.02, 0), 0.008, STEEL, TrickModel.METAL)
		still.bar(at + Vector3(0, -0.02, 0), at + Vector3(0, -0.1 + i % 2 * 0.02, 0), 0.018, ["#7a2226", "#5a3a24", "#5a3a24", "#7a2226", "#a9824f"][i])
	# A drawing of how he goes together.
	still.box(Vector3(0.34, 0.24, 0.002), Vector3(-0.44, 1.24, BACK + 0.004), "#d8caa4", Vector3(0, 0, 0.02))
	const INK := "#4a3f36"
	for line: Array in [[-0.5, 1.2, -0.5, 1.28], [-0.5, 1.28, -0.55, 1.23], [-0.5, 1.28, -0.45, 1.23], [-0.5, 1.2, -0.53, 1.15], [-0.5, 1.2, -0.47, 1.15],
			[-0.4, 1.3, -0.31, 1.3], [-0.4, 1.28, -0.33, 1.28], [-0.4, 1.26, -0.32, 1.26], [-0.4, 1.2, -0.31, 1.2], [-0.4, 1.18, -0.35, 1.18]]:
		still.bar(Vector3(line[0], line[1], BACK + 0.006), Vector3(line[2], line[3], BACK + 0.006), 0.0025, INK)
	still.rod(0.05, 0.002, Vector3(-0.5, 1.305, BACK + 0.0055), INK, Vector3(PI / 2.0, 0, 0))
	still.rod(0.045, 0.003, Vector3(-0.5, 1.305, BACK + 0.0055), "#d8caa4", Vector3(PI / 2.0, 0, 0))


func _build_table(still: TrickModel) -> void:
	# A wire skeleton, waiting for its padding.
	var foot := Vector3(0.18, TOP, -0.12)
	still.rod(0.15, 0.016, foot + Vector3.UP * 0.008, "#5a3a24")
	var hip := foot + Vector3.UP * 0.17
	var chest := foot + Vector3(0, 0.29, 0.01)
	still.bar(hip, chest, 0.009, STEEL, TrickModel.METAL)
	still.bar(chest, chest + Vector3(0, 0.08, 0.015), 0.007, STEEL, TrickModel.METAL)
	for side: float in [-1.0, 1.0]:
		var knee := hip + Vector3(side * 0.05, -0.075, 0.03)
		var ankle := foot + Vector3(side * 0.05, 0.02, 0)
		var shoulder := chest + Vector3(side * 0.06, 0, 0)
		var elbow := shoulder + Vector3(side * 0.07, 0.04 if side > 0 else -0.09, 0.02)
		var wrist := elbow + Vector3(side * 0.02, 0.1 if side > 0 else -0.08, 0.04)
		for piece: Array in [[hip, knee], [knee, ankle], [chest, shoulder], [shoulder, elbow], [elbow, wrist]]:
			still.bar(piece[0], piece[1], 0.007, STEEL, TrickModel.METAL)
		for joint: Vector3 in [knee, ankle, shoulder, elbow, wrist]:
			still.ball(Vector3.ONE * 0.019, joint, BRASS, Vector3.ZERO, TrickModel.METAL)
	still.ball(Vector3.ONE * 0.026, hip, BRASS, Vector3.ZERO, TrickModel.METAL)
	still.ball(Vector3.ONE * 0.026, chest, BRASS, Vector3.ZERO, TrickModel.METAL)
	# A dish of eyes. They all look the same way.
	var dish := Vector3(0.4, TOP, 0.12)
	still.lathe([Vector2(0, 0.004), Vector2(0.05, 0.004), Vector2(0.068, 0.022), Vector2(0.072, 0.022), Vector2(0.055, 0), Vector2(0, 0)], dish, "#6f8a86", Vector3.ZERO, TrickModel.METAL)
	for i: int in 7:
		var at := dish + Vector3(cos(i * TAU / 6.0) * 0.032, 0.02, sin(i * TAU / 6.0) * 0.032) if i < 6 else dish + Vector3(0, 0.036, 0)
		still.ball(Vector3.ONE * 0.027, at, "#efe8d2", Vector3.ZERO, TrickModel.METAL)
		still.ball(Vector3(0.013, 0.013, 0.008), at + Vector3(0, 0.0075, 0.0105), TrickMonster.DARK, Vector3(-0.6, 0, 0))
	# Glue, paint and scraps of his coat.
	for i: int in 3:
		var at := Vector3(0.52 + i * 0.075, TOP, -0.17 + i % 2 * 0.03)
		still.rod(0.058, 0.07 - i * 0.012, at + Vector3.UP * (0.035 - i * 0.006), ["#7a2226", "#c2b48e", "#3a5a4c"][i])
		still.rod(0.06, 0.008, at + Vector3.UP * (0.072 - i * 0.012), "#8d8f8e", Vector3.ZERO, TrickModel.METAL)
	still.rounded(Vector3(0.16, 0.012, 0.12), 0.005, Vector3(0.12, TOP + 0.006, 0.17), TrickMonster.COAT, Vector3(0, 0.4, 0))
	still.rounded(Vector3(0.1, 0.01, 0.1), 0.004, Vector3(0.15, TOP + 0.017, 0.15), "#6d5a72", Vector3(0, -0.3, 0))
	still.bar(Vector3(0.06, TOP + 0.02, 0.2), Vector3(0.2, TOP + 0.026, 0.13), 0.007, STEEL, TrickModel.METAL)


## A jointed hand on a stand, for working out how a wave goes.
func _build_hand() -> void:
	var foot := Vector3(0.6, TOP, 0.12)
	var palm := TrickModel.new()
	palm.rod(0.1, 0.02, foot + Vector3.UP * 0.01, "#5a3a24")
	palm.rod(0.03, 0.08, foot + Vector3.UP * 0.05, "#c9a477")
	palm.rounded(Vector3(0.078, 0.08, 0.028), 0.012, foot + Vector3.UP * 0.12, "#c9a477")
	palm.put(self)
	for i: int in 5:
		var thumb := i == 4
		var root := pivot(foot + (Vector3(0.042, 0.1, 0) if thumb else Vector3(-0.03 + i * 0.02, 0.163, 0)))
		root.rotation.z = -0.9 if thumb else (1.5 - i) * 0.07
		var parent := root
		for bone: int in 2 if thumb else 3:
			var joint := pivot(Vector3.ZERO if bone == 0 else Vector3(0, 0.03, 0), parent)
			var piece := TrickModel.new()
			piece.ball(Vector3.ONE * 0.017, Vector3.ZERO, "#8a6440")
			piece.rounded(Vector3(0.016, 0.026, 0.016), 0.006, Vector3(0, 0.015, 0), "#c9a477")
			piece.put(joint)
			_knuckles.append(joint)
			parent = joint
	handle("Wave the hand", Vector3(0.16, 0.3, 0.16), foot + Vector3.UP * 0.15, func(_by: Player) -> void: _wave())


func _wave() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	for turn: int in 3:
		for curl: float in [1.0, 0.0]:
			_tween.tween_callback(func() -> void: sound("creak", Vector3(0.6, TOP + 0.15, 0.12), -26.0, 2.2))
			for i: int in _knuckles.size():
				var move := _tween.parallel() if i > 0 else _tween
				move.tween_property(_knuckles[i], "rotation:x", curl * 1.15, 0.3).set_delay((i / 3) * 0.06).set_trans(Tween.TRANS_SINE)


func _build_lamp() -> void:
	var foot := Vector3(0.76, TOP, -0.12)
	var stand := TrickModel.new()
	stand.lathe([Vector2(0.075, 0), Vector2(0.075, 0.012), Vector2(0.03, 0.026), Vector2(0.012, 0.04), Vector2(0, 0.04)], foot, BRASS, Vector3.ZERO, TrickModel.METAL)
	stand.tube([foot + Vector3(0, 0.03, 0), foot + Vector3(0, 0.26, -0.01), foot + Vector3(-0.03, 0.36, 0), foot + Vector3(-0.1, 0.41, 0.03), foot + Vector3(-0.17, 0.39, 0.06)], 0.008, BRASS, TrickModel.METAL)
	stand.lathe([Vector2(0.085, 0), Vector2(0.078, 0.03), Vector2(0.045, 0.066), Vector2(0.02, 0.08), Vector2(0, 0.082)], foot + Vector3(-0.19, 0.325, 0.07), "#23312b", Vector3(0.15, 0, -0.2), TrickModel.METAL, 24)
	stand.lathe([Vector2(0, 0.076), Vector2(0.043, 0.06), Vector2(0.075, 0.028), Vector2(0.083, 0)], foot + Vector3(-0.19, 0.325, 0.07), "#d8cdb0", Vector3(0.15, 0, -0.2), TrickModel.MATTE, 24)
	stand.put(self)
	_bulb = StandardMaterial3D.new()
	_bulb.albedo_color = Color(1.0, 0.9, 0.7)
	_bulb.emission = Color(1.0, 0.76, 0.42)
	_bulb.emission_enabled = true
	part(Shapes.sphere(Vector3.ONE * 0.05, _bulb, 14), foot + Vector3(-0.188, 0.345, 0.071))
	_light = lamp(foot + Vector3(-0.2, 0.29, 0.1), Color(1.0, 0.78, 0.5), 0.8, 1.9)
	_switch = handle("Switch the lamp off", Vector3(0.2, 0.42, 0.18), foot + Vector3(-0.06, 0.22, 0.0), func(_by: Player) -> void:
		lit = not lit
		sound("switch", foot, -10.0)
		_show_lamp())
	_show_lamp()


func _show_lamp() -> void:
	_light.visible = lit
	_bulb.emission_energy_multiplier = 4.0 if lit else 0.0
	_switch.prompt = "Switch the lamp off" if lit else "Switch the lamp on"
