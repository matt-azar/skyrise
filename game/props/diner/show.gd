class_name DinerShow
extends Prop
## The drive-in's screen and everything that is on it. Two projectors in the booth
## take turns, one reel each, and the evening runs by itself: nobody is at the
## machines, and the reels change over all the same. The player may do any of it by hand.
##
## `DinerShow.of(node)` gives others `is_playing()`, `film` and `light()`. The diner's
## news `show` tells when the film changes or stops. The origin is on the ground under
## the middle of the screen, which faces +Z.

## The film, a projector or the place in the program changed.
signal changed

const GROUP := &"diner_show"
const FILMS := "res://data/diner/films.json"
const WIDE := 8.0
const TALL := 6.0
const MIDDLE := 4.35
const FACE := 0.03 # z of the picture
const LENSES: Array[Vector3] = [Vector3(-13.8, 1.95, 11.62), Vector3(-12.6, 1.95, 11.62)] # From the floor's origin
const BOOTH := Rect2(-15.5, 11.4, 4.1, 3.6)
const LOT := Rect2(-20.0, -15.0, 17.4, 26.4)
const CUE := 8.0 # Seconds before a reel's end that the first dot shows in the corner
const LAST_CUE := 1.0
const PATIENCE := 14.0 # Seconds of bare white screen before somebody steps in
const INTERMISSION := "intermission"
const SNACK_BAR := "snack_bar"
## What is drawn and not filmed: title, seconds and kind.
const DRAWN: Dictionary[String, Dictionary] = {
	"snack_bar": {"title": "At the Snack Bar", "seconds": 42.0, "kind": "card", "year": 1957, "light": "6"},
	"intermission": {"title": "Intermission", "seconds": 100.0, "kind": "card", "year": 1957, "light": "5"},
	"good_night": {"title": "Good Night", "seconds": 14.0, "kind": "card", "year": 1957, "light": "3"},
}
## The evening, in order. The feature that the theater can order plays last, once it has been.
const EVENING: Array[String] = [
	"phantom", "destination", "sputnik", "duck", "snack_bar", "intermission", "balloon", "design", "killers", "good_night",
]
const BORROWED := "bat_whispers"
const FIRST: Array[String] = ["destination", "sputnik"]
const FIRST_AT := 262.0 # The saucer over the trees
const DARK := 0.004
const BRIGHT := 2.6 # Energy of the lamp for a white picture
## Files get a little quieter or louder here, as the bus is one for all.
const BUS := &"Drive-in"

static var _films: Dictionary = {}
static var _low: AudioEffectLowPassFilter
static var _side: AudioEffectPanner

## What is on the screen, or "" when it is dark.
var film := ""
## For each projector: what is on it, whether it is threaded, running and lit, how far
## the reel has run in seconds, and how well its carbons are trimmed.
var reels: Array[String] = ["", ""]
var threaded: Array[bool] = [false, false]
var motors: Array[bool] = [false, false]
var arcs: Array[bool] = [false, false]
var gone: Array[float] = [0.0, 0.0]
var trim: Array[float] = [1.0, 1.0]
## The projector whose shutter is open.
var active := 0
## 0.5 is sharp.
var focus := 0.5
## The slide that is on the screen instead of the film, or -1.
var slide := -1
## True while the player is doing the work in the booth.
var by_hand := false
## Louder or softer for the whole lot, from the booth's amplifier.
var lot_gain := 1.0

var _light := 0.0
var _tone := Color.WHITE
var _white := 0.0 # Seconds that the light has shone through no film
var _loaded := ""
var _ready_now := false
var _told := ""
var _speaking := 0.0
var _picture: ShaderMaterial
var _screen: MeshInstance3D
var _glow: OmniLight3D
var _reel: VideoStreamPlayer
var _cards: SubViewport
var _card: DinerShowCard
var _shown_card := ""
var _beam: ShaderMaterial
var _beams: Array[MeshInstance3D] = []
var _foot: StandardMaterial3D
var _music: AudioStreamPlayer
var _look := 0.0
var _gain := 0.0
var _cutoff := 3800.0
var _pan := 0.0


static func of(node: Node) -> DinerShow:
	return node.get_tree().get_first_node_in_group(GROUP) as DinerShow if node.is_inside_tree() else null


## Everything there is to know about a film. See data/diner/films.json.
static func about(id: String) -> Dictionary:
	if _films.is_empty():
		_films = (Building.read_json(FILMS).films as Dictionary).duplicate()
		_films.merge(DRAWN)
		_films[BORROWED] = Feature.entry(BORROWED).duplicate()
		_films[BORROWED]["kind"] = "feature"
	return _films.get(id, {})


static func title_of(id: String) -> String:
	return String(about(id).get("title", ""))


static func length_of(id: String) -> float:
	return float(about(id).get("seconds", 0.0))


## Tonight's program.
static func evening() -> Array[String]:
	var result := EVENING.duplicate()
	if Feature.is_here(BORROWED):
		result.insert(result.size() - 1, BORROWED)
	return result


func is_playing() -> bool:
	return arcs[active] and motors[active] and threaded[active] and not is_out(active)


## How much light the picture throws on the lot now, from 0 to 1.
func light() -> float:
	return _light


## The color of that light.
func tone() -> Color:
	return _tone


## True if a reel has run all the way through.
func is_out(side: int) -> bool:
	return gone[side] >= length_of(reels[side])


func left(side: int) -> float:
	return length_of(reels[side]) - gone[side]


func next_after(id: String) -> String:
	var list := evening()
	return list[(list.find(id) + 1) % list.size()]


# Making it ---------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group(GROUP)
	remember()
	reels = FIRST.duplicate()
	threaded = [true, true]
	motors = [true, false]
	arcs = [true, false]
	gone = [FIRST_AT, 0.0]
	_build_screen()
	_reel = VideoStreamPlayer.new()
	_reel.name = "Reel"
	_reel.visible = false # Only its picture is wanted.
	_set_up_bus()
	_reel.bus = BUS
	add_child(_reel)
	_music = AudioStreamPlayer.new()
	_music.stream = Sounds.stream("loop_diner_show_interval")
	_music.bus = BUS
	_music.volume_db = -5.0
	add_child(_music)
	var clock := Timer.new()
	clock.wait_time = 0.25
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)
	FloorManager.when_complete(_begin)


func _build_screen() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL)
	_picture = ShaderMaterial.new()
	_picture.shader = load("res://game/props/diner/show_picture.gdshader")
	quad.material = _picture
	_screen = part(quad, Vector3(0, MIDDLE, FACE))
	_screen.name = "Picture"
	_screen.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow = lamp(Vector3(0, MIDDLE + 0.6, 3.4), Color.WHITE, 0.0, 24.0)
	_glow.omni_attenuation = 0.75
	_glow.light_specular = 0.35
	_glow.distance_fade_begin = 36.0
	_glow.distance_fade_length = 8.0
	_cards = SubViewport.new()
	_cards.size = DinerShowCard.SIZE
	_cards.disable_3d = true
	_cards.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_cards)
	add_child(_cards)
	_card = DinerShowCard.new()
	_cards.add_child(_card)
	_foot = Blocks.paint("#ffe2a6 r0.4").duplicate() as StandardMaterial3D
	_foot.emission_enabled = true
	_foot.emission = Color("ffd98a")
	_foot.emission_energy_multiplier = 0.0
	var bulbs := SurfaceTool.new()
	bulbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 12: # Footlights, one in each reflector of the trough
		bulbs.append_from(Shapes.loose(Shapes.sphere(Vector3(0.13, 0.13, 0.1), _foot, 12)), 0, Transform3D(Basis.IDENTITY, Vector3(-3.85 + i * 0.7, 0.36, 0.6)))
	bulbs.set_material(_foot)
	part(bulbs.commit(), Vector3.ZERO).name = "Footlights"


func _begin() -> void:
	_build_beams()
	_ready_now = true
	_open(true)
	_apply(1.0)
	_tell()


## Light in the air, from each port to the edges of the screen.
func _build_beams() -> void:
	_beam = ShaderMaterial.new()
	_beam.shader = load("res://game/props/diner/show_beam.gdshader")
	var ground := (get_parent() as Node3D).global_transform if get_parent() is Node3D else Transform3D.IDENTITY
	for lens: Vector3 in LENSES:
		var tip := to_local(ground * lens)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for layer: float in [1.0, 0.55]: # One in the other, so the middle is brightest.
			for i: int in 4:
				for corner: Array in [[tip, 0.0], [_corner(i, layer), 1.0], [_corner(i + 1, layer), 1.0]]:
					tool.set_uv(Vector2(corner[1], 0))
					tool.add_vertex(corner[0])
		tool.set_material(_beam)
		var made := part(tool.commit(), Vector3.ZERO)
		made.name = "Beam"
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		made.visible = false
		_beams.append(made)
	_beam.set_shader_parameter(&"along", global_basis * Vector3(0, 0.05, -1).normalized())


func _corner(i: int, layer: float) -> Vector3:
	return Vector3((-0.5 if i % 4 in [0, 3] else 0.5) * WIDE * layer, MIDDLE + (-0.5 if i % 4 < 2 else 0.5) * TALL * layer, FACE + 0.05)


# Working the projectors --------------------------------------------------------------------

func hang(side: int, id: String) -> void:
	reels[side] = id
	threaded[side] = false
	gone[side] = 0.0
	motors[side] = false
	_after_work()


func take_off(side: int) -> String:
	var was := reels[side]
	hang(side, "")
	return was


func thread(side: int) -> void:
	threaded[side] = not reels[side].is_empty()
	_after_work()


func set_motor(side: int, on: bool) -> void:
	motors[side] = on
	if on and is_out(side): # Rewound in a blink, by somebody.
		gone[side] = 0.0
	_after_work()


func set_arc(side: int, on: bool) -> void:
	arcs[side] = on
	if on:
		trim[side] = 1.0
	_after_work()


## Opens this projector's shutter and shuts the other's.
func change_over(side: int) -> void:
	if side == active:
		return
	var before := left(active) if is_playing() else -1.0
	active = side
	motors[1 - side] = false
	arcs[1 - side] = false
	_white = 0.0
	sound("diner_show_change", to_local(_lens(side)), -6.0)
	if by_hand and before >= 0.0 and before < 2.2 and is_playing():
		var diner := Diner.of(self)
		if diner != null:
			diner.memory["clean_changes"] = int(diner.memory.get("clean_changes", 0)) + 1
		Captions.say(self, "A clean changeover.")
		fact("diner_clean_change")
	_after_work()


## Puts a film on the screen at once: the other projector gets it and takes over.
func choose(id: String) -> void:
	if about(id).is_empty():
		return
	var side := 1 - active
	_prepare(side, id)
	motors[side] = true
	change_over(side)
	by_hand = false
	_after_work()


## Stops the show, or starts it where it stopped.
func set_running(on: bool) -> void:
	if on:
		if reels[active].is_empty() or is_out(active):
			_prepare(active, next_after(reels[active]))
		threaded[active] = true
		arcs[active] = true
		trim[active] = 1.0
	motors[active] = on
	arcs[active] = on
	if not on: # Or the other one would start by itself.
		motors[1 - active] = false
		arcs[1 - active] = false
	_after_work()


func set_slide(which: int) -> void:
	slide = which
	_after_work()


## The player's hand was on something in the booth.
func hands_on() -> void:
	by_hand = true


func _prepare(side: int, id: String) -> void:
	reels[side] = id
	threaded[side] = true
	gone[side] = 0.0
	trim[side] = 1.0
	arcs[side] = true
	motors[side] = false


func _after_work() -> void:
	if _ready_now:
		_open()
		_tell()
	changed.emit()


# Running -----------------------------------------------------------------------------------

## Puts the reel behind the open shutter on the player, at the right place.
func _open(again := false) -> void:
	var id := reels[active] if threaded[active] else ""
	if DRAWN.has(id):
		id = ""
	if id != _loaded or again:
		_loaded = id
		_reel.stop()
		_reel.stream = _stream(id)
	if _reel.stream != null and motors[active] and not is_out(active):
		if not _reel.is_playing():
			_reel.play()
			if gone[active] > 0.3:
				_reel.stream_position = gone[active]
		_reel.paused = false
	elif _reel.is_playing():
		_reel.paused = true
	var interval := is_playing() and DRAWN.has(reels[active])
	if interval != _music.playing:
		if interval:
			_music.play()
		else:
			_music.stop()


func _stream(id: String) -> VideoStream:
	if id.is_empty():
		return null
	if id != BORROWED:
		return load("res://art/films/diner_%s.ogv" % id) as VideoStream
	if not Feature.is_here(id):
		return null
	var reel := VideoStreamTheora.new()
	reel.file = Feature.path(id)
	return reel


func _process(delta: float) -> void:
	if not _ready_now:
		return
	for side: int in 2:
		if not motors[side] or not threaded[side]:
			continue
		if side == active and _reel.is_playing() and _reel.stream_position > gone[side]:
			gone[side] = _reel.stream_position # The sound keeps the time.
		else:
			gone[side] += delta
	_run_program(delta)
	_apply(1.0 - exp(-10.0 * delta))


## Nobody stands at the projectors, and still the next reel is always ready.
func _run_program(delta: float) -> void:
	var other := 1 - active
	if motors[active] and threaded[active] and not is_out(active):
		_white = 0.0
		if not by_hand and left(active) < CUE:
			if reels[other].is_empty() or is_out(other) or not threaded[other] or reels[other] == reels[active] or not arcs[other]:
				if reels[other].is_empty() or is_out(other) or gone[other] > 0.0 or reels[other] == reels[active]:
					_prepare(other, next_after(reels[active]))
				threaded[other] = true
				arcs[other] = true
				changed.emit()
		return
	if not motors[active] or not arcs[active]:
		return
	_white += delta
	if by_hand and _white < PATIENCE:
		return
	if by_hand:
		by_hand = false
		Captions.say(self, "The other projector has taken over.")
	if reels[other].is_empty() or is_out(other) or gone[other] > 0.0:
		_prepare(other, next_after(reels[active]))
	threaded[other] = true
	arcs[other] = true
	motors[other] = true
	change_over(other)


## Light, picture and sound for this moment. `amount` is how quickly to follow.
func _apply(amount: float) -> void:
	var id := reels[active]
	var playing := is_playing()
	var want := 0.0
	var tint := Color.WHITE
	var card := ""
	if slide >= 0:
		want = 0.55
		card = "slide_%d" % slide
		tint = DinerShowCard.tone(card)
	elif playing:
		want = _brightness(id, gone[active])
		tint = _tint(id, gone[active])
		if DRAWN.has(id):
			card = id if id != SNACK_BAR else "slide_%d" % (int(gone[active] / 6.0) % (DinerShowCard.SLIDES.size() - 1))
			tint = DinerShowCard.tone(card)
	elif arcs[active] and motors[active]: # White light through an empty gate
		want = 1.0
	var level := trim[active] if slide < 0 else 1.0
	_light = lerpf(_light, want * level, amount)
	_tone = _tone.lerp(tint, amount)
	_glow.visible = _light > DARK
	_glow.light_energy = _light * BRIGHT
	_glow.light_color = _tone
	var lit := playing or slide >= 0 or want > 0.0
	_picture.set_shader_parameter(&"lamp", level if lit else 0.0)
	_picture.set_shader_parameter(&"blur", absf(focus - 0.5) * 2.0 if slide < 0 else 0.0)
	_picture.set_shader_parameter(&"flicker", 1.0 if playing and slide < 0 else 0.0)
	var to_end := left(active)
	var dot := playing and slide < 0 and not DRAWN.has(id) and ((to_end < CUE and to_end > CUE - 0.22) or (to_end < LAST_CUE and to_end > LAST_CUE - 0.22))
	_picture.set_shader_parameter(&"cue", 1.0 if dot else 0.0)
	_show_card(card)
	if not card.is_empty():
		_picture.set_shader_parameter(&"film", _cards.get_texture())
	elif playing:
		_picture.set_shader_parameter(&"film", _reel.get_video_texture())
	_picture.set_shader_parameter(&"has_film", 1.0 if playing or slide >= 0 else 0.0)
	_foot.emission_energy_multiplier = lerpf(_foot.emission_energy_multiplier, 2.6 if DRAWN.has(id) and slide < 0 or not lit else 0.0, amount * 0.3)
	for side: int in _beams.size():
		_beams[side].visible = side == active and _light > DARK and slide < 0
	_beam.set_shader_parameter(&"strength", _light)
	_beam.set_shader_parameter(&"tint", _tone)
	_hear(amount)


func _show_card(card: String) -> void:
	if card.is_empty():
		_shown_card = ""
		return
	var words := card + ("" if card != INTERMISSION else ":%d" % ceili(left(active)))
	if words != _shown_card:
		_shown_card = words
		_card.show_card(card, ceili(left(active)))
		_cards.render_target_update_mode = SubViewport.UPDATE_ONCE


func _brightness(id: String, at: float) -> float:
	var glow := String(about(id).get("light", "5"))
	return lerpf(0.12, 1.0, float(int(glow[clampi(int(at * 2.0), 0, glow.length() - 1)])) / 9.0)


func _tint(id: String, at: float) -> Color:
	var tones := String(about(id).get("tones", ""))
	if tones.is_empty():
		return Color(0.92, 0.96, 1.0)
	return Color.from_string("#" + tones.substr(clampi(int(at), 0, tones.length() / 3 - 1) * 3, 3), Color.WHITE)


func _tick() -> void:
	if not _ready_now:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := (get_parent() as Node3D).to_local(player.global_position)
	var in_booth := BOOTH.grow(1.5).has_point(Vector2(at.x, at.z))
	if by_hand and not in_booth:
		by_hand = false
	for side: int in 2:
		if not arcs[side]:
			continue
		# Carbons burn down while the player minds them. Walter kept them sharp.
		trim[side] = maxf(trim[side] - 0.25 / 260.0, 0.5) if by_hand else minf(trim[side] + 0.02, 1.0)
	_shade(player)
	_listen()


## Anyone who stands in the beam throws a shadow on the picture.
func _shade(player: Player) -> void:
	var from := to_local(_lens(active))
	var feet := to_local(player.global_position)
	var head := to_local(player.camera.global_position) + Vector3.UP * 0.12
	var near := from.z - head.z
	var shaded := 0.0
	if near > 0.3 and head.z > 0.5 and _light > DARK:
		var grown := (from.z - FACE) / near
		var top := from + (head - from) * grown
		var low := from + (feet - from) * grown
		if absf(top.x) < WIDE * 0.6 and top.y > MIDDLE - TALL / 2.0:
			_picture.set_shader_parameter(&"shade", Vector4(top.x / WIDE + 0.5, 0.5 - (top.y - MIDDLE) / TALL, 0.5 - (low.y - MIDDLE) / TALL, 0.2 * grown / TALL))
			shaded = 1.0
	_picture.set_shader_parameter(&"shaded", shaded)


func _lens(side: int) -> Vector3:
	return (get_parent() as Node3D).to_global(LENSES[side])


# Sound -------------------------------------------------------------------------------------

func _set_up_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	Sounds.set_up()
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_send(bus, Sounds.ROOM_BUS)
	var thin := AudioEffectHighPassFilter.new() # A four-inch cone in a cast-metal box
	thin.cutoff_hz = 320.0
	_low = AudioEffectLowPassFilter.new()
	_low.cutoff_hz = 3800.0
	_low.resonance = 0.6
	_side = AudioEffectPanner.new()
	for effect: AudioEffect in [thin, _low, _side]:
		AudioServer.add_bus_effect(bus, effect)


## Which speaker the player hears best. Godot plays a film's sound flat, so the bus that
## it goes through is made louder, duller and more to one side.
func _listen() -> void:
	var ear := get_viewport().get_camera_3d()
	if ear == null:
		return
	var at := (get_parent() as Node3D).to_local(ear.global_position)
	var best := 0.0
	var toward := to_global(Vector3(0, MIDDLE, 0))
	for speaker: Node in get_tree().get_nodes_in_group(DinerShowSpeaker.GROUP):
		var mine := speaker as DinerShowSpeaker
		var away := mine.global_position.distance_to(ear.global_position)
		var heard := mine.loudness() * clampf(pow(0.75 / maxf(away, 0.75), 1.25), 0.0, 1.0)
		if heard > best:
			best = heard
			toward = mine.global_position
	# Every other speaker on the lot, all together and far away.
	var flat := Vector2(at.x, at.z)
	var outside := flat.distance_to(flat.clamp(LOT.position, LOT.end))
	var lot := 0.05 * exp(-outside / 5.0) * lot_gain
	var dull := 3800.0
	if at.x > 5.0 or (at.z > 11.4 and at.x > BOOTH.position.x and at.x < -7.5): # Behind walls
		lot *= 0.35
		dull = 1100.0 if best < lot else 3800.0
	_speaking = maxf(best, lot)
	_cutoff = dull
	var to := ear.to_local(toward)
	_pan = clampf(to.x / maxf(to.length(), 0.2), -1.0, 1.0) * (0.5 if best > lot else 0.15)


func _hear(amount: float) -> void:
	if not _reel.is_playing() and not _music.playing:
		return
	_gain = lerpf(_gain, _speaking, amount)
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(_gain, 0.0001)) - 3.0)
	_low.cutoff_hz = lerpf(_low.cutoff_hz, _cutoff, amount)
	_side.pan = lerpf(_side.pan, _pan, amount)


## How loud the film is where the player stands, from 0 to 1.
func heard() -> float:
	return _speaking if is_playing() else 0.0


# News and memory ---------------------------------------------------------------------------

func _tell() -> void:
	film = reels[active] if is_playing() else ""
	if film == _told and _look > 0.0:
		return
	_look = 1.0
	_told = film
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"show", {"playing": not film.is_empty(), "film": film, "title": title_of(film)})


func capture() -> Variant:
	return {"reels": reels, "threaded": threaded, "motors": motors, "arcs": arcs, "gone": gone, "active": active, "focus": focus, "slide": slide, "lot": lot_gain}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	for side: int in 2:
		reels[side] = String((saved.get("reels", FIRST) as Array)[side])
		if about(reels[side]).is_empty() or (reels[side] == BORROWED and not Feature.is_here(BORROWED)):
			reels[side] = EVENING[side] # Its file is gone.
		threaded[side] = bool((saved.get("threaded", [true, true]) as Array)[side]) and not reels[side].is_empty()
		motors[side] = bool((saved.get("motors", [true, false]) as Array)[side])
		arcs[side] = bool((saved.get("arcs", [true, false]) as Array)[side])
		gone[side] = float((saved.get("gone", [0.0, 0.0]) as Array)[side])
	active = int(saved.get("active", 0))
	focus = float(saved.get("focus", 0.5))
	slide = int(saved.get("slide", -1))
	lot_gain = float(saved.get("lot", 1.0))
	by_hand = false
	if _ready_now:
		_open(true)
		_tell()
	changed.emit()
