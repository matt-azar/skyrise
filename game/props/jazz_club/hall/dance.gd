class_name LullHallDance
extends Prop
## The sign that teaches dancing. Choose a dance, and somebody leads you onto the floor:
## prints light at your feet, and you step on the beat with the walking keys. Nobody is
## there but a scent of orange blossom and another pair of shoes.
##
## It keeps the band's time when the band is playing, or asks it for a tune, or uses its own
## rhythm section if the band won't come. In a raid the same steps are calisthenics.

## Each dance: name, beats a minute, beats in one figure, figures, how far the couple turns in
## each, its own music, a tune to ask the band for, and [beat, key, move [x, z]].
const DANCES: Array[Dictionary] = [
	{
		"id": "foxtrot", "name": "The foxtrot", "health": "The brisk walk", "tempo": 112.0, "length": 6, "figures": 8, "turn": 90.0, "turning": [3.5, 6.0], "bounce": 0.012, "sway": 0.022,
		"loop": "loop_jazz_hall_foxtrot", "tune": "st_louis_blues",
		"steps": [[0, 0, [0, -0.62]], [2, 0, [0, -0.62]], [4, 1, [-0.32, 0]], [5, 2, [0.32, 0]]],
		"say": "Slow, slow, quick quick. Forward, forward, left, right.",
	},
	{
		"id": "lindy", "name": "The Lindy hop", "health": "Vigorous turning", "tempo": 168.0, "length": 8, "figures": 9, "turn": 180.0, "turning": [4.0, 6.5], "bounce": 0.045, "sway": 0.04,
		"loop": "loop_jazz_hall_lindy", "tune": "after_youve_gone",
		"steps": [[0, 3, [0, 0.34]], [1, 0, [0, -0.34]], [2, 1, [-0.26, 0]], [3, 1, [-0.26, 0]], [4, 0, [0, -0.4]], [5, 3, [0, 0.4]], [6, 2, [0.26, 0]], [7, 2, [0.26, 0]]],
		"say": "Rock back, step up. Left, left. In, out, and around. Right, right.",
	},
]
const KEYS: Array[StringName] = [&"forward", &"left", &"right", &"back"]
const LETTERS: Array[String] = ["W", "A", "D", "S"]
const PLACES: Array[Vector2] = [Vector2(0, -0.5), Vector2(-0.52, 0), Vector2(0.52, 0), Vector2(0, 0.46)]
const HINT := "[1]  The foxtrot      [2]  The Lindy hop      [Esc]  Sit this one out"
const DANCING := "[W] [A] [S] [D]  Step as the prints light up      [Esc]  Thank them and leave"
const EYE := 1.62
const COUNT_IN := 4
const EARLY := 0.2 # Seconds either side of the beat that count as on it.
const PRINT_OFF := "#d8a878 r0.5 g0.35"

## The middle of the dance floor, from the sign, on the plan.
@export var middle: Array = [3.45, 2.7]

var dance := -1 # Which of DANCES, or -1.
var best: Dictionary = {}
var hits := 0
var steps_done := 0 # Steps of the dance that are behind the pupil.

var _station: PropStation
var _signs: Array[MeshInstance3D] = []
var _pad: Node3D
var _soles: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _beat := 0.0 # From the first step. The count comes before 0.
var _last_whole := 0
var _band_from := -INF # The band's beat when this dance starts, if it keeps the time.
var _hit := false
var _wobble := 0.0
var _pose := Vector3.ZERO # x, z and yaw, where the pupil is now.
var _from_view := Transform3D.IDENTITY
var _onto := 0.0 # 0 at the sign, 1 on the floor.
var _music: AudioStreamPlayer3D
var _hiding := false


func _ready() -> void:
	remember()
	for id: String in ["dancing", "calisthenics"]:
		_signs.append(part(LullHallPrint.sheet(id, Vector2(0.44, 0.66)), Vector3(0, 1.17, 0.0165)))
	_station = station("Learn to dance", HINT, Vector3(0.46, 0.9, 0.14), Vector3(0, 1.1, 0.06), Vector3(0, 1.45, 0.95), Vector3(0, 1.15, 0))
	_station.began.connect(_offer)
	_station.finished.connect(_leave)
	_station.pressed.connect(_on_pressed)
	_pad = Node3D.new()
	_pad.top_level = true
	_pad.visible = false
	add_child(_pad)
	for i: int in 4:
		var foot := pivot(Vector3(PLACES[i].x, 0, PLACES[i].y), _pad)
		var pair := part(BarMesh.shared("jazz_hall_soles", _make_soles), Vector3.ZERO, foot)
		pair.visibility_range_end = 0.0
		pair.scale = Vector3(1.5, 1, 1.5)
		_soles.append(pair)
		var letter := words(LETTERS[i], 0.17, Vector3(PLACES[i].x + (0.26 if i in [0, 3] else signf(PLACES[i].x) * 0.26), 0.004, PLACES[i].y), Color("ffe2b0"), "deco", _pad)
		letter.rotation.x = -PI / 2.0
		_labels.append(letter)
	_on_raided(false)
	set_process(false)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_on_raided)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	for id: String in state as Dictionary:
		best[id] = int((state as Dictionary)[id])


## Starts one of DANCES. The station must be in use.
func begin(which: int) -> void:
	dance = which
	hits = 0
	steps_done = 0
	_hit = false
	_wobble = 0.0
	_onto = 0.0
	_from_view = _station.view.global_transform
	var about := DANCES[which]
	_beat = -float(COUNT_IN) - 2.0 # Two beats to walk onto the floor.
	_last_whole = floori(_beat)
	_find_time(about)
	_pose = _pose_after(0)
	_pad.visible = true
	_station.say_hint(DANCING)
	Captions.say(self, String(about.say) if not _hiding else "Calisthenics. " + String(about.say), 5.0)
	sound("jazz_hall_swish", Vector3.ZERO, -14.0)
	set_process(true)


## Follows the band if it is playing. If it is resting, asks it for a tune, and if none comes
## (it may be on a break), the lesson has its own three players.
func _find_time(about: Dictionary) -> void:
	_band_from = -INF
	var band := LullBand.of(self)
	if band != null and not band.playing and not _hiding:
		band.play(about.tune)
	if band != null and band.playing and band.beat_now() > 0.0:
		_join(band)
		return
	if _music != null:
		_music.queue_free()
	_music = loop(about.loop, Vector3(float(middle[0]), 1.0, float(middle[1])).rotated(Vector3.UP, -rotation.y), -8.0, 30.0)


func _join(band: LullBand) -> void:
	_band_from = ceilf((band.beat_now() - _beat) / 4.0) * 4.0 # So that the first step falls on a bar.
	_beat = band.beat_now() - _band_from
	_last_whole = floori(_beat)
	if _music != null:
		_music.stop()


func _process(delta: float) -> void:
	if dance < 0:
		return
	var about := DANCES[dance]
	var band := LullBand.of(self)
	if _band_from > -INF:
		if band != null and band.playing:
			_beat = band.beat_now() - _band_from
		else:
			_band_from = -INF # The tune ended. Go on without it.
	if _band_from == -INF:
		_beat += delta * float(about.tempo) / 60.0
		if _beat < -1.0 and band != null and band.playing and band.beat_now() > 0.0:
			_join(band) # It took a moment to start.
	while _last_whole < floori(_beat):
		_last_whole += 1
		_on_beat(_last_whole)
	if dance < 0:
		return
	var total := (about.steps as Array).size() * int(about.figures)
	if steps_done < total:
		var late := (_beat - _step_beat(steps_done)) * _beat_seconds()
		if late > (EARLY if not _hit else 0.0):
			_finish_step()
	elif _beat > _step_beat(total) + 0.5:
		_end()
		return
	_light_prints()
	_move(delta)


## Seconds in a beat, by whoever is keeping time.
func _beat_seconds() -> float:
	var tempo: float = DANCES[dance].tempo
	var band := LullBand.of(self)
	if _band_from > -INF and band != null:
		tempo = float(band.about(band.tune).get("tempo", tempo))
	return 60.0 / tempo


func _step_beat(index: int) -> float:
	var steps: Array = DANCES[dance].steps
	@warning_ignore("integer_division")
	return float(index / steps.size() * int(DANCES[dance].length)) + (float(steps[index % steps.size()][0]) if index % steps.size() < steps.size() else 0.0)


## Where the pupil stands, and which way they face, once this many steps are done.
func _pose_after(count: int) -> Vector3:
	var about := DANCES[dance]
	var steps: Array = about.steps
	var at := Vector2(0.62, 0.62) if dance == 0 else Vector2(0.52, 0.0)
	var yaw := 0.0
	for i: int in count:
		var step: Array = steps[i % steps.size()]
		var way := Vector2(step[2][0], step[2][1]).rotated(-yaw)
		at += way
		if i % steps.size() == steps.size() - 1:
			yaw += deg_to_rad(float(about.turn))
	# The turn is spread over the end of the figure.
	return Vector3(at.x, at.y, yaw)


func _finish_step() -> void:
	if not _hit:
		_wobble = 1.0
	_hit = false
	steps_done += 1
	# The partner answers every step, from just ahead.
	var ahead := Vector3(0, 0, -0.7).rotated(Vector3.UP, _pose.z)
	Sounds.play(_pad, "step_hard_%d" % randi_range(0, 7), Vector3(0, 0, -0.7), -19.0, 1.3)
	if dance == 1 and steps_done % 8 == 6 or dance == 0 and steps_done % 4 == 3:
		Sounds.play(_pad, "jazz_hall_swish", ahead.normalized() * 0.5, -15.0 if dance == 1 else -20.0, randf_range(0.95, 1.1))


func _on_beat(number: int) -> void:
	if number < 0 and number >= -COUNT_IN:
		Captions.say(self, ["One.", "Two.", "One, two, three...", "Four."][COUNT_IN + number] if dance == 0 else ["Five.", "Six.", "Five, six, seven...", "Eight!"][COUNT_IN + number], 0.8)
		sound("bowling_music_rim", Vector3.ZERO, -16.0)
	if number == 0 and _music != null and _band_from == -INF:
		_music.play()


## Lights the print for the next step, more and more as its beat comes.
func _light_prints() -> void:
	var steps: Array = DANCES[dance].steps
	var next: int = steps[steps_done % steps.size()][1] if steps_done < steps.size() * int(DANCES[dance].figures) else -1
	var near := clampf(1.0 - (_step_beat(steps_done) - _beat) / 1.2, 0.0, 1.0)
	for i: int in 4:
		var stage := roundi(near * 4.0) if i == next and not _hit else 0
		_soles[i].material_override = Blocks.material(PRINT_OFF if stage == 0 else "#ff9a50 g%.1f" % (0.8 + stage * 0.8))
		_labels[i].modulate = Color("ffe2b0") if stage > 0 else Color(0.75, 0.6, 0.45, 0.7)


func _move(delta: float) -> void:
	var about := DANCES[dance]
	var goal := _pose_after(steps_done + (1 if _hit else 0))
	_pose.x = lerpf(_pose.x, goal.x, 1.0 - exp(-7.0 * delta))
	_pose.y = lerpf(_pose.y, goal.y, 1.0 - exp(-7.0 * delta))
	var length := float(about.length)
	var figure := maxf(floorf(_beat / length), 0.0)
	var into := _beat - figure * length
	_pose.z = deg_to_rad(float(about.turn)) * (figure + smoothstep(float(about.turning[0]), float(about.turning[1]), into)) if _beat < length * int(about.figures) else goal.z
	_wobble = move_toward(_wobble, 0.0, delta * 2.0)
	var home := (get_parent() as Node3D).global_transform * Transform3D(Basis.IDENTITY, Vector3(position.x + float(middle[0]), 0, position.z + float(middle[1])))
	var ground := home * Transform3D(Basis(Vector3.UP, _pose.z), Vector3(_pose.x, 0.02, _pose.y))
	_pad.global_transform = ground * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.8))
	var bounce := absf(sin(_beat * PI)) * float(about.bounce)
	var roll := sin(_beat * PI * 0.5) * float(about.sway) + sin(_wobble * PI * 3.0) * 0.05 * _wobble
	var floor_view := ground * Transform3D(Basis.from_euler(Vector3(-0.62, 0, roll)), Vector3(sin(_beat * PI * 0.5) * 0.03, EYE - bounce, 0))
	_onto = move_toward(_onto, 1.0, delta / 1.1)
	_station.aim(_from_view.interpolate_with(floor_view, smoothstep(0.0, 1.0, _onto)))


func _on_pressed(event: InputEvent) -> void:
	if dance < 0:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < DANCES.size():
			Captions.offer(self, [])
			begin(picked)
		return
	for i: int in 4:
		if event.is_action_pressed(KEYS[i]) and not event.is_echo():
			step(i)


## The pupil steps: 0 forward, 1 left, 2 right, 3 back. Returns true if it was the right one, in time.
func step(way: int) -> bool:
	var steps: Array = DANCES[dance].steps
	if _hit or steps_done >= steps.size() * int(DANCES[dance].figures):
		return false
	var off := absf(_step_beat(steps_done) - _beat) * _beat_seconds()
	if way != int(steps[steps_done % steps.size()][1]) or off > EARLY:
		_wobble = maxf(_wobble, 0.5)
		return false
	_hit = true
	hits += 1
	Sounds.play(_pad, "jazz_hall_slide" if way in [1, 2] else "step_hard_%d" % randi_range(0, 7), Vector3(0, 0, 0.9), -13.0, randf_range(0.95, 1.05))
	return true


func _end() -> void:
	var about := DANCES[dance]
	var total := (about.steps as Array).size() * int(about.figures)
	var share := float(hits) / total
	var line := "They squeeze your hand and go to find some liniment."
	if share > 0.9:
		line = "Somebody laughs, out of breath. “Again?”" if dance == 1 else "A cheek against yours, for one bar. Then only the scent."
	elif share > 0.7:
		line = "“You've done this before.” It isn't quite a voice."
	elif share > 0.4:
		line = "A light pat on the arm. Your toes and theirs will recover."
	if _hiding:
		line = "Very healthful."
	best[about.id] = maxi(int(best.get(about.id, 0)), hits)
	Captions.say(self, "%s  %d of %d in time." % [line, hits, total], 7.0)
	fact("jazz_hall_" + String(about.id))
	var club := Lull.of(self)
	if club != null:
		club.tell(&"danced", {"dance": about.id, "share": share})
	_station.leave()


func _offer() -> void:
	dance = -1
	var names: Array[String] = []
	for about: Dictionary in DANCES:
		names.append(String(about.health if _hiding else about.name) + ("" if not best.has(about.id) else "   (best: %d)" % int(best[about.id])))
	Captions.offer(self, names)


func _leave() -> void:
	dance = -1
	set_process(false)
	_pad.visible = false
	if _music != null:
		_music.queue_free()
		_music = null
	if is_inside_tree() and get_tree().get_first_node_in_group(&"player") != null: # Not while the game is closing.
		Captions.offer(self, [])
		_station.view.transform = _station.transform.affine_inverse() * Transform3D(Basis.looking_at(Vector3(0, -0.3, -0.95)), Vector3(0, 1.45, 0.95))
	_station.hint = HINT


func _on_raided(hiding: bool) -> void:
	_hiding = hiding
	_signs[0].visible = not hiding
	_signs[1].visible = hiding
	_station.prompt = "Improve your posture" if hiding else "Learn to dance"


func _make_soles() -> Mesh:
	var home := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var outline := PackedVector2Array()
		for point: Vector2 in [Vector2(-0.03, -0.13), Vector2(0.026, -0.13), Vector2(0.032, -0.08), Vector2(0.026, -0.02), Vector2(0.044, 0.05), Vector2(0.04, 0.1), Vector2(0.014, 0.135), Vector2(-0.018, 0.13), Vector2(-0.04, 0.085), Vector2(-0.038, 0.02), Vector2(-0.032, -0.06)]:
			outline.append(Vector2(point.x * -side, point.y))
		part(Shapes.prism(outline, 0.004, Blocks.material(PRINT_OFF)), Vector3(side * 0.062, 0.002, 0), home).rotation.x = -PI / 2.0
	var made := BarMesh.merge(home).mesh
	home.free()
	return made
