class_name LullAlleySign
extends Prop
## THE LULL and its moon, in bent glass. The last letter has been out for some time: its fuse
## is blown, and under the fuse the tube is cracked. The transformer box beside the step feeds it.

signal changed

const GROUP := &"jazz_alley_sign"
const FILE := "res://data/jazz_club/alley_sign.json"
const GLASS := "res://game/props/bowling/bar_neon.gdshader"
const TINTS: Dictionary[String, Color] = {"coral": Color(1.0, 0.33, 0.2), "blue": Color(0.2, 0.42, 1.0), "cream": Color(1.0, 0.8, 0.52)}
const BAD := 6 # The circuit that fails.
const COUNT := 8

var main := true
var fuse_good := false
var tube_good := false

var _tubes: Array[ShaderMaterial] = []
var _bad_glass: MeshInstance3D
var _light: OmniLight3D
var _buzz: AudioStreamPlayer3D
var _shown := PackedFloat32Array()
var _hiding := false
var _strike: Tween


static func of(node: Node) -> LullAlleySign:
	return node.get_tree().get_first_node_in_group(GROUP) as LullAlleySign if node.is_inside_tree() else null


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_shown.resize(COUNT)
	var circuits: Array = Building.read_json(FILE).circuits
	var posts: Array = []
	for i: int in circuits.size():
		var circuit: Dictionary = circuits[i]
		var glass := ShaderMaterial.new()
		glass.shader = load(GLASS)
		glass.set_shader_parameter(&"tint", TINTS[circuit.color])
		_tubes.append(glass)
		var parts: Array = []
		for line: Array in circuit.tubes:
			var path := PackedVector3Array()
			for at: Array in line:
				path.append(Vector3(at[0], at[1], 0.2))
			parts.append([Shapes.tube(path, 0.0105, glass, 7), Transform3D.IDENTITY])
			for end: Vector3 in [path[0], path[-1]]:
				posts.append([Shapes.tube(PackedVector3Array([end, end - Vector3(0, 0, 0.08)]), 0.009, Blocks.material("#1a1b1e r0.4"), 6), Transform3D.IDENTITY])
		var node := part(LullAlley.joined(parts), Vector3.ZERO)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == BAD:
			_bad_glass = node
	part(LullAlley.joined(posts), Vector3.ZERO)
	_light = lamp(Vector3(0.2, 0.7, 1.1), Color(1.0, 0.45, 0.32), 1.1, 6.0)
	_buzz = loop("loop_jazz_alley_neon", Vector3(0.3, 0.7, 0.2), -22.0, 9.0)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(func(hiding: bool) -> void:
			_hiding = hiding
			refresh(true))
	refresh(true)


## True if there is current at the post of a circuit.
func is_live(circuit: int) -> bool:
	return main and (circuit != BAD or fuse_good)


func is_lit(circuit: int) -> bool:
	return is_live(circuit) and (circuit != BAD or tube_good) and not _hiding


func is_whole() -> bool:
	return is_lit(BAD)


func refresh(instant := false) -> void:
	if _strike != null:
		_strike.kill()
	_bad_glass.visible = true
	var fresh: Array[int] = []
	for i: int in COUNT:
		if is_lit(i) and _shown[i] < 0.5 and not instant:
			fresh.append(i)
		else:
			_glow(i, 1.0 if is_lit(i) else 0.0)
	_show_light()
	if instant:
		changed.emit()
		return
	if not fresh.is_empty():
		sound("jazz_alley_strike", Vector3(0.5, 0.7, 0.2), -7.0)
		_flicker(fresh, true)
	elif is_live(BAD) and not tube_good: # It tries, and the cracked tube gives out.
		sound("jazz_alley_strike", Vector3(1.5, 0.6, 0.2), -9.0)
		_flicker([BAD], false)
	changed.emit()


func _flicker(which: Array[int], stays: bool) -> void:
	_strike = create_tween()
	for level: float in [0.5, 0.05, 0.35, 0.0, 0.8, 0.2, 0.6]:
		_strike.tween_callback(func() -> void:
			for i: int in which:
				_glow(i, level))
		_strike.tween_interval(0.11)
	_strike.tween_callback(func() -> void:
		for i: int in which:
			_glow(i, 1.0 if stays else 0.0)
		if not stays:
			sound("jazz_alley_dies", Vector3(1.5, 0.6, 0.2), -6.0)
		_show_light())


func _glow(circuit: int, amount: float) -> void:
	_shown[circuit] = amount
	_tubes[circuit].set_shader_parameter(&"power", amount)
	if circuit in [3, BAD, 7] and is_inside_tree():
		LullAlleyPuddle.tell(self, &"power", Vector3(_shown[3], _shown[7], _shown[BAD]))


func _show_light() -> void:
	var any := main and not _hiding
	_light.visible = any
	_light.light_energy = 1.25 if is_whole() else 0.95
	if any and not _buzz.playing:
		_buzz.play()
	elif not any:
		_buzz.stop()


func capture() -> Variant:
	return [main, fuse_good, tube_good]


func restore(state: Variant) -> void:
	main = bool(state[0])
	fuse_good = bool(state[1])
	tube_good = bool(state[2])
	refresh(true)
