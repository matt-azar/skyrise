class_name MobyCraftSqueeze
extends Prop
## A Squeeze of the Hand, chapter 94. The sperm has cooled into lumps, and the player
## presses them back into fluid, one in each hand. The book's words come up out of the
## bath and go. Now and then another pair of hands seems to be at work in it.

const LUMPS := 24
const TOP := 0.45 ## The surface.
const WIDE := 0.7
const SOFTENS := 2.5 ## Seconds of pressing for one lump.
const WORDS: Array[String] = [
	"A sweet and unctuous duty!", "my fingers felt like eels", "like the smell of spring violets", "I forgot all about our horrible oath", "I washed my hands and my heart of it",
	"divinely free from all ill-will", "Oh! my dear fellow beings", "Come; let us squeeze hands all round", "into the very milk and sperm of kindness",
	"I saw long rows of angels in paradise,\neach with his hands in a jar of spermaceti",
	"as I bathed my hands among those\nsoft, gentle globules", "for the time I lived as in a musky meadow", "Squeeze! squeeze! squeeze!\nall the morning long",
	"Such an abounding, affectionate, friendly,\nloving feeling", "the wife, the heart, the bed, the table,\nthe saddle, the fireside, the country", "Would that I could keep squeezing\nthat sperm for ever!",
]

var melted := 0

var _station: PropStation
var _paint: ShaderMaterial
var _cloud: MultiMeshInstance3D
var _places: Array[Vector2] = []
var _sizes: Array[float] = []
var _soft: Array[float] = []
var _turns: Array[float] = []
var _arms: Array[Node3D] = []
var _hands: Array[Vector2] = [Vector2(-0.24, 0.16), Vector2(0.24, 0.16)]
var _held: Array[int] = [-1, -1]
var _grip: Array[float] = [0.0, 0.0]
var _squelch: Array[float] = [0.0, 0.0]
var _word: Label3D
var _said := 0
var _fade: Tween
var _pad: AudioStreamPlayer3D
var _ease := 0.0
var _rested := 0.0
var _other := -1 # The lump the other hands have.
var _drift := 0.0


func _ready() -> void:
	remember()
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/moby/craft_sperm.gdshader")
	var bath := part(Shapes.lathe(PackedVector2Array([Vector2(0.74, 0.0), Vector2(0.0, 0.0001)]), _paint, 40), Vector3(0, TOP, 0))
	bath.name = "Sperm"
	var lump := BowlingAssembly.new()
	for bump: Array in [[Vector3(0, 0, 0), 1.0], [Vector3(0.24, 0.08, 0.1), 0.72], [Vector3(-0.2, 0.06, 0.18), 0.66], [Vector3(0.02, 0.1, -0.24), 0.7]]:
		lump.ball(Vector3(1, 0.8, 1) * float(bump[1]), bump[0] as Vector3, "#f1ead9 r0.38", Vector3.ZERO, 12)
	_cloud = PierFood.many(lump.build(), LUMPS, self)
	for i: int in LUMPS:
		_cloud.multimesh.set_instance_color(i, Color.WHITE)
	_cloud.multimesh.custom_aabb = AABB(Vector3(-0.8, 0.3, -0.8), Vector3(1.6, 0.4, 1.6))
	_lay()
	for side: int in 2:
		var arm := pivot(Vector3.ZERO)
		var sleeve := BowlingAssembly.new() # Rolled linen, down to where the milk covers the hands
		sleeve.lathe([Vector2(0.034, -0.03), Vector2(0.036, 0.0), Vector2(0.045, 0.012), Vector2(0.047, 0.05), Vector2(0.044, 0.058), Vector2(0.05, 0.2), Vector2(0.06, 0.45), Vector2(0.075, 0.9)], Vector3.ZERO, "#b9b09e r0.95", Vector3.ZERO, 14)
		for i: int in 7:
			sleeve.add(Shapes.tube(_fold(0.047 + 0.0025 * i, i), 0.0035, null, 5), Vector3(0, 0.08 + 0.05 * i, 0), "#b9b09e r0.95")
		part(sleeve.build(), Vector3.ZERO, arm)
		arm.hide()
		_arms.append(arm)
	_word = words("", 0.052, Vector3(0, TOP + 0.05, -0.3), Color("2c1f12"), "serif")
	_word.line_spacing = -6.0
	_word.modulate.a = 0.0
	_word.no_depth_test = true
	_word.rotation.x = -0.72
	_pad = loop("loop_moby_craft_kindness", Vector3(0, 0.6, 0), -60.0, 12.0)
	_station = station("Sit down to the sperm", "Hold [A] and [D]  Press with each hand      [Esc]  Get up", Vector3(1.2, 0.2, 1.2), Vector3(0, TOP + 0.06, 0), Vector3(0, 1.28, 0.86), Vector3(0, 0.44, -0.08))
	_station.field_of_view = 64.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	MobyCraft.only_near(self, 14.0)


static func _fold(radius: float, turn: int) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 13:
		var angle := TAU * i / 12.0
		path.append(Vector3(cos(angle) * radius, sin(angle * 2.0 + turn) * 0.008, sin(angle) * radius))
	return path


## Lumps all over the bath, never quite the same twice.
func _lay() -> void:
	_places.clear()
	_sizes.clear()
	_soft.clear()
	_turns.clear()
	for i: int in LUMPS:
		var angle := i * 2.39996 + randf() * 0.3
		_places.append(Vector2.from_angle(angle) * WIDE * 0.86 * sqrt((i + 0.6) / LUMPS))
		_sizes.append(randf_range(0.075, 0.125))
		_soft.append(0.0)
		_turns.append(randf() * TAU)
	_draw_lumps()


func capture() -> Dictionary:
	return {"melted": melted, "words": _said}


func restore(state: Dictionary) -> void:
	melted = clampi(int(state.get("melted", 0)), 0, LUMPS)
	_said = int(state.get("words", 0))
	for i: int in LUMPS:
		_soft[i] = 1.0 if i < melted else 0.0
	_draw_lumps()


func _begin() -> void:
	_held = [-1, -1]
	for arm: Node3D in _arms:
		arm.show()
	sound("moby_craft_dip", Vector3(0, TOP, 0.2), -10.0, 0.75)
	_pad.play()


func _end() -> void:
	for arm: Node3D in _arms:
		arm.hide()
	_grip = [0.0, 0.0]
	_rested = 0.0
	if _fade != null:
		_fade.kill()
	_word.modulate.a = 0.0
	sound("moby_craft_drip", Vector3(0, TOP, 0.3), -8.0)
	if melted > 5:
		Captions.say(self, "Your hands feel better than they have in years.", 3.5)


func _process(delta: float) -> void:
	_drift += delta
	if not _station.in_use():
		_ease = move_toward(_ease, 0.0, delta / 4.0)
		_pad.volume_db = linear_to_db(maxf(_ease * 0.5, 0.0001))
		if _ease <= 0.0 and _pad.playing:
			_pad.stop()
		_cool(delta)
		return
	var pressing := false
	for side: int in 2:
		var down := Input.is_action_pressed(&"left" if side == 0 else &"right")
		_grip[side] = move_toward(_grip[side], 1.0 if down else 0.0, delta * 2.2)
		_reach(side, delta)
		if down and _held[side] >= 0:
			pressing = true
			_press(side, delta)
		_pose_arm(side)
	_help(delta)
	_ease = move_toward(_ease, 1.0 if pressing else 0.35, delta / 6.0)
	_pad.volume_db = linear_to_db(maxf(_ease * 0.5, 0.0001))
	_paint.set_shader_parameter(&"hands", PackedVector2Array(_hands))
	_paint.set_shader_parameter(&"grip", Vector2(_grip[0], _grip[1]))
	_draw_lumps()


## A hand goes to the nearest lump on its own side, or any that is left.
func _reach(side: int, delta: float) -> void:
	if _held[side] < 0:
		var best := INF
		for i: int in LUMPS:
			if _soft[i] >= 1.0 or i == _held[1 - side] or i == _other:
				continue
			var away := _places[i].distance_to(Vector2(-0.22 if side == 0 else 0.22, 0.18))
			if away < best:
				best = away
				_held[side] = i
	var home := Vector2(-0.24 if side == 0 else 0.24, 0.16)
	if _held[side] >= 0: # The hand draws the lump toward itself.
		var lump := _held[side]
		_places[lump] = _places[lump].lerp(home, 1.0 - exp(-0.8 * delta))
		home = _places[lump]
	_hands[side] = _hands[side].lerp(home, 1.0 - exp(-3.5 * delta))


func _press(side: int, delta: float) -> void:
	var lump := _held[side]
	if _hands[side].distance_to(_places[lump]) > 0.05:
		return
	_soft[lump] = minf(_soft[lump] + delta / SOFTENS, 1.0)
	_squelch[side] -= delta
	if _squelch[side] <= 0.0:
		_squelch[side] = randf_range(0.7, 0.95)
		sound("moby_craft_squeeze_%d" % (randi() % 3), Vector3(_hands[side].x, TOP, _hands[side].y), -10.0, randf_range(0.85, 1.05))
	if _soft[lump] >= 1.0:
		_held[side] = -1
		_gone()


func _gone() -> void:
	melted += 1
	if melted % 3 != 0 and melted > 2 and melted < LUMPS:
		return
	_come_up(WORDS[_said % WORDS.size()])
	_said += 1
	if melted == LUMPS:
		create_tween().tween_method(func(now: float) -> void: _paint.set_shader_parameter(&"clear", now), 0.0, 1.0, 6.0)


func _come_up(line: String) -> void:
	_word.text = line
	_word.position = Vector3(0, TOP + 0.05, -0.27)
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_word, "modulate:a", 0.85, 1.0)
	_fade.parallel().tween_property(_word, "position:z", -0.32, 3.6)
	_fade.tween_property(_word, "modulate:a", 0.0, 1.2)


## On the far side of the bath a lump gives way by itself, as if somebody sat there.
func _help(delta: float) -> void:
	if _other < 0:
		if melted in [7, 15]:
			for i: int in LUMPS:
				if _soft[i] < 1.0 and i not in _held and _places[i].y < -0.2:
					_other = i
					return
		return
	_soft[_other] = minf(_soft[_other] + delta / (SOFTENS * 1.5), 1.0)
	if _soft[_other] >= 1.0:
		sound("moby_craft_squeeze_1", Vector3(_places[_other].x, TOP, _places[_other].y), -15.0, 0.8)
		_other = -1
		_gone()


func _pose_arm(side: int) -> void:
	var arm := _arms[side]
	var foot := Vector3(_hands[side].x, TOP - 0.02 - 0.02 * _grip[side], _hands[side].y)
	var elbow := Vector3(-0.42 if side == 0 else 0.42, 1.0, 1.05)
	var up := (elbow - foot).normalized()
	arm.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), foot)


func _draw_lumps() -> void:
	for i: int in LUMPS:
		var soft := _soft[i]
		var size := _sizes[i] * (1.0 - smoothstep(0.55, 1.0, soft))
		var squash := 1.0 + 0.55 * soft + (0.12 * _grip[_held.find(i)] if i in _held else 0.0)
		var bob := sin(_drift * 0.8 + i * 1.7) * 0.004
		var basis := Basis(Vector3.UP, _turns[i] + _drift * 0.02).scaled_local(Vector3(size * squash, maxf(size * (1.0 - 0.6 * soft), 0.0001), size * squash).max(Vector3.ONE * 0.0001))
		_cloud.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(_places[i].x, TOP + 0.004 + bob - soft * 0.012, _places[i].y)))


## Left alone, it sets again. Nobody sees it happen.
func _cool(delta: float) -> void:
	if melted == 0:
		return
	_rested += delta
	if _rested < 90.0:
		return
	var ship := Pequod.of(self)
	if ship != null and ship.is_watched(to_global(Vector3(0, TOP, 0))):
		return
	melted = 0
	_paint.set_shader_parameter(&"clear", 0.0)
	_lay()
