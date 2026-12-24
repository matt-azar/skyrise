class_name LullAlleyWindow
extends Prop
## The lit window across the way. Somebody up there has a clarinet and good manners: they never
## start, and they always answer. The blind moves only when nobody is looking at it.

const GROUP := &"jazz_alley_window"
const LOWEST := 55
const STEP := 4
const BLIND := Vector3(0, 1.38, 0.075)

var _blind: MeshInstance3D
var _pull: MeshInstance3D
var _drawn := 0.45
var _players: Array[AudioStreamPlayer3D] = []
var _turn := 0


static func of(node: Node) -> LullAlleyWindow:
	return node.get_tree().get_first_node_in_group(GROUP) as LullAlleyWindow if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	_blind = box(Vector3(0.98, 1.0, 0.004), BLIND, "#d9a860 g0.42 r0.9")
	_pull = ball(0.012, BLIND, "#6a4a2a r0.6")
	var leaves := pivot(Vector3(0.42, 0.12, 0.14))
	for i: int in 9: # A plant that somebody waters.
		var a := i * 2.4
		var leaf := part(Shapes.prism(PackedVector2Array([Vector2(-0.016, 0), Vector2(0.016, 0), Vector2(0.02, 0.08), Vector2(0, 0.15), Vector2(-0.02, 0.08)]), 0.003, Blocks.material("#2f4a30 r0.6")), Vector3.ZERO, leaves)
		leaf.rotation = Vector3(0.35 + 0.1 * (i % 3), a, 0)
	for i: int in 6:
		var speaker := AudioStreamPlayer3D.new()
		speaker.bus = Sounds.ROOM_BUS
		speaker.unit_size = 5.0
		speaker.max_distance = 26.0
		speaker.volume_db = -3.0
		speaker.position = Vector3(0, 0.7, 0.1)
		add_child(speaker)
		_players.append(speaker)
	_draw(_drawn)


func _draw(down: float) -> void:
	_drawn = down
	_blind.scale.y = maxf(down * 1.28, 0.05)
	_blind.position.y = BLIND.y - down * 1.28 / 2.0
	_pull.position = Vector3(0, BLIND.y - down * 1.28 - 0.03, BLIND.z + 0.004)


## Plays [note, start, seconds] triples, in alley time.
func answer(phrase: Array) -> void:
	for sung: Array in phrase:
		var note := int(sung[0])
		create_tween().tween_callback(_blow.bind(note, float(sung[2]))).set_delay(maxf(float(sung[1]), 0.001))


func _blow(note: int, seconds: float) -> void:
	var speaker := _players[_turn]
	_turn = (_turn + 1) % _players.size()
	var from := clampi(roundi((note - LOWEST) / float(STEP)), 0, 6) * STEP + LOWEST
	speaker.stream = Sounds.stream("jazz_alley_window_%d" % from)
	speaker.pitch_scale = 2.0 ** ((note - from) / 12.0)
	speaker.volume_db = -3.0
	speaker.play()
	var off := create_tween()
	off.tween_property(speaker, ^"volume_db", -40.0, 0.22).set_delay(maxf(seconds, 0.12))
	off.tween_callback(func() -> void:
		if speaker.volume_db < -30.0:
			speaker.stop())


func applaud() -> void:
	sound("jazz_alley_applause", Vector3(0, 0.1, 0.15), -3.0)


## Moves the blind, once nobody could see it move.
func stir() -> void:
	var club := Lull.of(self)
	if club != null:
		club.when_unseen(self, Vector3(0, 0.7, 0.1), func() -> void: _draw(randf_range(0.12, 0.8)))
