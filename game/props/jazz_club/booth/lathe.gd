class_name LullBoothLathe
extends Prop
## The lathe that cuts a record. Put on a blank, choose a tune, cue the band, drop the
## cutter, and it cuts what the band plays: with the mix from the desk, and with whatever
## the player plays, since the lathe goes on by itself while they walk to the stage.

signal finished(disc: Dictionary)

enum Step { EMPTY, READY, ROLLING, CUTTING, DONE, TITLE }

const GROUP := &"lull_booth_lathe"
const MIDDLE := Vector3(0, 0.86, 0.06)
const TURNS := 78.0 / 60.0
const TOP := 0.0035 # Of the platter, over its middle.
const SHORTEST := 4.0 # Seconds. Anything less is a scratch.
const SNARL := Vector2(11.0, 19.0) # Seconds between threads that miss the tube.
const HOSE_STEP := 0.004

var step := Step.EMPTY
var chosen := 0
## The disc being cut, or just cut. See LullBooth.
var disc: Dictionary = {}
## How far the thread has wound itself up, from 0 to 1.
var snarl := 0.0
var typed := ""

var _band: LullBand
var _clock := 0.0 # Seconds cut, where the band has no clock of its own.
var _length := 120.0
var _platter: Node3D
var _spinning := 0.0
var _on: Node3D # The disc on the platter.
var _lacquer: ShaderMaterial
var _head: Node3D
var _cutter: Node3D
var _screw: Node3D
var _curl: Node3D
var _heap: Node3D
var _jar: Node3D
var _hose: MeshInstance3D
var _hose_at := 1.0
var _jar_full := 0.0
var _card: Label3D
var _station: PropStation
var _scope: PropStation
var _grooves: LullBoothGrooves
var _eyepiece: Node3D
var _motor: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _next_snarl := 14.0
var _head_goal := 0.0
var _dropping: Tween


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_build_platter()
	_build_head()
	_build_scope()
	_motor = loop("loop_jazz_booth_motor", MIDDLE, -16.0, 9.0)
	_hiss = loop("loop_jazz_booth_cutting", MIDDLE, -20.0, 7.0)
	_station = station("Cut a record", "", Vector3(0.6, 0.2, 0.34), Vector3(0, 0.98, 0.14), Vector3(0.02, 1.42, 0.52), Vector3(0.0, 0.88, 0.06))
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_describe)
	_station.finished.connect(_leave)
	for i: int in 2:
		LullBoothDrawer.add(self, str(i + 1), Vector3(-0.24 + i * 0.48, 0.39, 0.3), Vector3(0.46, 0.6, 0.42), "#222b47 r0.72 m0.15",
				["blanks", "needles"][i], ["Blanks. Aluminum inside, lacquer outside, and nothing on them at all.", "Cutting needles, sapphire. They are good for ten hours, or one trombone."][i])
	_show()
	FloorManager.when_complete(_connect)


static func near(node: Node) -> LullBoothLathe:
	return node.get_tree().get_first_node_in_group(GROUP) as LullBoothLathe


## The tune on the card.
func tune() -> String:
	var all := _tunes()
	return all[chosen % all.size()] if not all.is_empty() else ""


func _tunes() -> Array[String]:
	return _band.tunes() if _band != null else (["the_lull"] as Array[String])


func _connect() -> void:
	_band = LullBand.of(self)
	if _band != null:
		_band.ended.connect(func(_tune: String) -> void:
			if step == Step.CUTTING:
				lift()
			elif step == Step.ROLLING:
				_go(Step.READY))
	var desk := LullBoothConsole.near(self)
	if desk != null:
		desk.changed.connect(func(part_: StringName, volume_db: float) -> void:
			if step == Step.CUTTING:
				(disc.mix as Array).append([_second(), String(part_), volume_db]))
	_show()


func capture() -> Variant:
	return {"chosen": chosen, "blank": step != Step.EMPTY, "jar": _jar_full}


func restore(state: Variant) -> void:
	chosen = int((state as Dictionary).get("chosen", 0))
	_jar_full = float((state as Dictionary).get("jar", 0.0))
	if bool((state as Dictionary).get("blank", false)) and step == Step.EMPTY:
		_mount({})
		_go(Step.READY)
	_show()


# --- The steps

func put_on_blank() -> void:
	if step != Step.EMPTY:
		return
	if LullBooth.is_full(self):
		Captions.say(self, "The rack is full. One of its discs must go in the barrel first.")
		return
	_mount({})
	sound("jazz_booth_blank", MIDDLE, -8.0)
	_go(Step.READY)


func choose(by: int) -> void:
	chosen = posmod(chosen + by, maxi(_tunes().size(), 1))
	sound("page", Vector3(0, 0.78, 0.3), -16.0, 1.3)
	_show()


## Asks the band for the tune. The platter turns, and the cutter waits over the edge.
func cue() -> void:
	if step != Step.READY:
		return
	_go(Step.ROLLING)
	_motor.play()
	if _band != null:
		_band.count_in(tune())
	if step != Step.ROLLING: # Stopping the last tune took us back a step.
		_go(Step.ROLLING)


## Lowers the cutter into the lacquer. From here on, it is a record.
func drop() -> void:
	if step != Step.ROLLING and step != Step.READY:
		return
	if _band != null and not _band.playing and not _band.counting:
		return
	var name_ := _band.tune if _band != null and _band.playing else tune()
	chosen = maxi(_tunes().find(name_), 0)
	_length = _seconds_of(name_)
	_clock = 0.0
	var from := _second()
	var desk := LullBoothConsole.near(self)
	disc = {"id": 0, "title": "", "tune": name_, "takes": {}, "mix": desk.mix_at(from) if desk != null else [], "from": from, "to": from}
	if desk != null:
		desk.hot = 0.0
	_go(Step.CUTTING)
	if not _motor.playing:
		_motor.play()
	_hiss.play()
	sound("jazz_booth_drop", MIDDLE, -6.0)
	_lower(true)
	_next_snarl = randf_range(SNARL.x, SNARL.y)
	LullBoothSign.light(self, &"cutting", true)
	fact("jazz_booth_cutting")


## Raises the cutter. What has been cut is what there is.
func lift() -> void:
	if step != Step.CUTTING:
		return
	disc.to = _second() if _band != null and (_band.playing or _band.counting) else _length
	_lower(false)
	_hiss.stop()
	_motor.stop()
	snarl = 0.0
	sound("jazz_booth_lift", MIDDLE, -8.0)
	LullBoothSign.light(self, &"cutting", false)
	if float(disc.to) - float(disc.from) < SHORTEST:
		Captions.say(self, "Too short for a record. It goes in the barrel, and a new blank goes on.")
		_mount({})
		_go(Step.READY)
		if _band != null and _band.counting:
			_band.stop()
		return
	_go(Step.DONE)
	if _band != null and _band.playing: # This also ends the player's own take.
		_band.stop()
	disc.takes = _band.takes(String(disc.tune)).duplicate(true) if _band != null else {}
	disc.mine = LullBooth.played(disc).map(func(part_: StringName) -> String: return String(part_))
	var riffs := LullDeskRiffs.of(self)
	if riffs != null and String(disc.tune) == LullDeskRiffs.TUNE:
		riffs.write_into(disc.takes, _band)
	if not _station.in_use():
		Captions.say(self, "The cutter lifts itself. There is a new record in the booth.")
	finished.emit(disc)


## Brushes away a thread that missed the tube.
func brush() -> void:
	if snarl <= 0.0:
		return
	snarl = 0.0
	_jar_full = minf(_jar_full + 0.05, 1.0)
	_next_snarl = randf_range(SNARL.x, SNARL.y)
	sound("jazz_booth_brush", MIDDLE, -8.0)
	_show_thread()


## Writes the label, puts the disc in the rack's list and hands it to the player.
func name_it(title: String, player: Player) -> void:
	if step != Step.DONE and step != Step.TITLE:
		return
	disc.title = title.strip_edges().left(LullBooth.LONGEST_TITLE)
	if String(disc.title).is_empty():
		disc.title = "Take %d" % (int(LullBooth.memory(self).get("last", 0)) + 1)
	LullBooth.keep(self, disc)
	Lull.mark(self, "record")
	fact("jazz_booth_record")
	sound("jazz_booth_label", MIDDLE, -8.0)
	var made := disc
	disc = {}
	typed = ""
	_unmount()
	_go(Step.EMPTY)
	var club := Lull.of(self)
	if club != null:
		club.tell(&"record", made)
	if player != null:
		_station.leave()
		Hands.of(player).take(LullBooth.held(self, made))
	if LullBooth.is_all_theirs(made):
		_all_yours()
	else:
		Captions.say(self, _verdict(made), 5.0)


## Every part on it was played by one person, and the lacquer noticed.
func _all_yours() -> void:
	sound("jazz_booth_gold", MIDDLE, -4.0)
	Captions.say(self, "Eight chairs, and you are in every one. The lacquer has come out gold. There is a frame over the cabinet with a card in it: Reserved.", 9.0)
	fact("jazz_booth_all_yours")


## What an engineer would write in the book about a disc.
func _verdict(made: Dictionary) -> String:
	var desk := LullBoothConsole.near(self)
	var words_ := PackedStringArray()
	if float(made.to) - float(made.from) < _length * 0.6:
		words_.append("Short, but so is the night.")
	elif float(made.from) > 3.0:
		words_.append("Missed the first bars. Nobody will ever know.")
	if desk != null and desk.hot > 8.0:
		words_.append("Hot. The needle spent %d seconds in the red." % roundi(desk.hot))
	var off := PackedStringArray()
	for i: int in LullBand.PARTS.size():
		if desk != null and desk.values[i] < 0.5:
			off.append(String(LullBand.PARTS[i]))
	if off.size() == 1:
		words_.append("No %s. They will say they had a cold." % off[0])
	elif off.size() > 5:
		words_.append("Very intimate.")
	if words_.is_empty():
		words_.append(["That one is a keeper.", "Clean from the first bar to the last.", "They can take the rest of the break off."].pick_random())
	return " ".join(words_)


# --- Keys

func _on_pressed(event: InputEvent) -> void:
	if step == Step.TITLE:
		_type(event)
		return
	if event.is_action_pressed(&"fire"):
		match step:
			Step.EMPTY: put_on_blank()
			Step.READY: cue()
			Step.ROLLING: drop()
			Step.CUTTING: lift()
			Step.DONE: _start_title()
	elif event.is_action_pressed(&"extra"):
		if step == Step.CUTTING:
			brush()
		elif step == Step.READY and _band != null and _band.playing:
			drop()
	elif step == Step.READY and event.is_action_pressed(&"right"):
		choose(1)
	elif step == Step.READY and event.is_action_pressed(&"left"):
		choose(-1)


func _start_title() -> void:
	_go(Step.TITLE)
	typed = ""
	_draw_label(true)


func _type(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.is_action_pressed(&"fire"):
		name_it(typed, _station.player)
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		name_it(typed, _station.player)
		return
	if key.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif key.unicode >= 32 and typed.length() < LullBooth.LONGEST_TITLE:
		typed += char(key.unicode)
		sound("jazz_desk_pencil", MIDDLE, -16.0, randf_range(0.9, 1.15))
	_draw_label(true)


func _leave() -> void:
	if step == Step.TITLE and is_inside_tree() and not is_queued_for_deletion():
		_go(Step.DONE)
		_draw_label(false)


func _go(to: Step) -> void:
	step = to
	_show()


func _describe() -> void:
	if not _station.in_use():
		return
	var line := ""
	match step:
		Step.EMPTY: line = "[Space]  Put on a blank"
		Step.READY:
			line = "[A] [D]  Choose a tune   [Space]  Cue the band"
			if _band != null and _band.playing:
				line += "   [Q]  Cut what they are playing"
		Step.ROLLING: line = "[Space]  Drop the cutter"
		Step.CUTTING:
			line = "[Q]  Brush the thread away!" if snarl > 0.0 else "Cutting. You can walk away: ride the desk, or take a chair on the stage.   [Space]  Lift the cutter"
		Step.DONE: line = "[Space]  Write the label"
		Step.TITLE: line = "Type a title.   [Enter]  Paste it on"
	_station.say_hint(line)


func _show() -> void:
	var text := ""
	match step:
		Step.EMPTY: text = "NO DISC"
		Step.DONE, Step.TITLE: text = "CUT: " + LullBooth.tune_title(self, String(disc.get("tune", "")))
		_: text = LullBooth.tune_title(self, tune())
	_card.text = text
	_card.pixel_size = 0.03 / 64.0 * minf(1.0, 26.0 / maxf(text.length(), 1.0))
	_station.prompt = ["Cut a record", "Cut a record", "Drop the cutter", "Watch it cut", "Label the record", "Label the record"][step]
	_scope.enabled = _on != null
	_scope.collision_layer = Interactable.LAYER if _on != null else 0
	_show_thread()
	_describe()


# --- While it turns

## Seconds into the tune.
func _second() -> float:
	if _band == null:
		return _clock
	return _band.clock if _band.playing else 0.0


func _seconds_of(name_: String) -> float:
	if _band == null:
		return 120.0
	var facts := _band.about(name_)
	if facts.has("seconds"):
		return maxf(float(facts.seconds), 10.0)
	return maxf(float(facts.get("bars", 60)) * 240.0 / maxf(float(facts.get("tempo", 120)), 30.0), 10.0)


func _process(delta: float) -> void:
	var turning := step in [Step.ROLLING, Step.CUTTING]
	_spinning = move_toward(_spinning, 1.0 if turning else 0.0, delta * (1.2 if turning else 0.7))
	if _spinning <= 0.0:
		return
	_platter.rotation.y = wrapf(_platter.rotation.y - TAU * TURNS * _spinning * delta, 0.0, TAU)
	_screw.rotation.x = wrapf(_screw.rotation.x + TAU * 0.9 * _spinning * delta, 0.0, TAU)
	if step != Step.CUTTING:
		return
	_clock += delta
	if _band == null and _clock > _length:
		lift()
		return
	var radius := lerpf(LullBooth.CUT.x, LullBooth.CUT.y, clampf((_second() - float(disc.from)) / maxf(_length - float(disc.from), 1.0), 0.0, 1.0))
	_lacquer.set_shader_parameter(&"cut_to", radius)
	_slide_head(radius)
	_curl.rotate_object_local(Vector3.UP, -delta * 17.0)
	_jar_full = minf(_jar_full + delta * 0.0022, 1.0)
	_tend_thread(delta)
	if _scope.in_use():
		var desk := LullBoothConsole.near(self)
		_grooves.push(desk.needle if desk != null else 0.5, delta)


func _tend_thread(delta: float) -> void:
	if not _station.in_use():
		return
	if snarl > 0.0:
		snarl = minf(snarl + delta * 0.12, 1.0)
		_show_thread()
		return
	_next_snarl -= delta
	if _next_snarl <= 0.0:
		snarl = 0.06
		sound("jazz_booth_snarl", MIDDLE, -14.0)
		_show()


func _show_thread() -> void:
	var cutting := step == Step.CUTTING
	_curl.visible = cutting and snarl <= 0.0
	_heap.visible = cutting and snarl > 0.0
	_heap.scale = Vector3.ONE * (0.25 + snarl * 0.9)
	_jar.scale = Vector3(1.0, 0.1 + _jar_full * 0.9, 1.0)
	_jar.visible = _jar_full > 0.01


# --- Building

func _mount(made: Dictionary) -> void:
	_unmount()
	_on = LullBooth.model(self, made)
	_on.position.y = TOP
	_platter.add_child(_on)
	var face := _on.get_node(^"Lacquer") as MeshInstance3D
	_lacquer = LullBooth.lacquer_of({})
	_lacquer.set_shader_parameter(&"cut_from", LullBooth.CUT.x)
	_lacquer.set_shader_parameter(&"cut_to", LullBooth.CUT.x)
	face.set_surface_override_material(0, _lacquer)
	_slide_head(0.0)


func _unmount() -> void:
	if _on != null:
		_on.queue_free()
		_on = null


## Shows the label as it is written, on the disc that lies here.
func _draw_label(writing: bool) -> void:
	if _on == null:
		return
	var shown := disc.duplicate()
	shown.title = typed
	shown.id = int(LullBooth.memory(self).get("last", 0)) + 1
	var page := _on.get_node_or_null(^"Sheet") as SubViewport
	if page == null:
		LullBooth.put_label(self, _on, shown)
		page = _on.get_node(^"Sheet") as SubViewport
		_platter.rotation.y = 0.0
		if LullBooth.is_all_theirs(disc):
			_lacquer.set_shader_parameter(&"tint", Color("6b4a16"))
	var label := page.get_child(0) as LullBoothLabel
	label.title = typed
	label.caret = writing
	label.queue_redraw()
	page.render_target_update_mode = SubViewport.UPDATE_ONCE


func _build_platter() -> void:
	_platter = pivot(MIDDLE)
	lathe([Vector2(0, -0.044), Vector2(0.198, -0.044), Vector2(0.2, -0.04), Vector2(0.2, -0.006), Vector2(0.196, 0), Vector2(0, 0)], Vector3.ZERO, "#8f959a r0.32 m0.9", _platter)
	cylinder(0.153, 0.003, Vector3(0, 0.0015, 0), "#1b2745 r0.95", _platter)
	cylinder(0.0036, 0.022, Vector3(0, 0.011, 0), "#c9c8c4 r0.25 m1", _platter)
	var dots := MultiMesh.new() # The bars round the rim that stand still at 78 under a lamp.
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = Blocks.box_mesh(Vector3(0.007, 0.012, 0.001), "#17130f r0.6")
	dots.instance_count = 92
	for i: int in dots.instance_count:
		var turn := Basis(Vector3.UP, TAU * i / dots.instance_count)
		dots.set_instance_transform(i, Transform3D(turn, turn * Vector3(0, -0.024, 0.2)))
	var ring := MultiMeshInstance3D.new()
	ring.multimesh = dots
	_platter.add_child(ring)


func _build_head() -> void:
	# The feed screw, with its thread showing.
	_screw = pivot(Vector3(0, 1.075, 0.02))
	cylinder(0.011, 0.74, Vector3.ZERO, "#c77a55 r0.3 m0.9", _screw).rotation.z = PI / 2.0
	var thread: Array[Vector3] = []
	for i: int in 221:
		var turn := TAU * i / 10.0
		thread.append(Vector3(-0.34 + 0.68 * i / 220.0, cos(turn) * 0.011, sin(turn) * 0.011))
	part(Shapes.tube(PackedVector3Array(thread), 0.0025, Blocks.material("#8f5236 r0.35 m0.9"), 4), Vector3.ZERO, _screw)
	var crank := pivot(Vector3(0.4, 0, 0), _screw)
	cylinder(0.034, 0.01, Vector3.ZERO, "#3b4348 r0.5 m0.45", crank).rotation.z = PI / 2.0
	cylinder(0.006, 0.03, Vector3(0.02, 0.024, 0), "#17130f r0.24", crank).rotation.z = PI / 2.0
	# The carriage, which the screw carries along.
	_head = pivot(Vector3.ZERO)
	rounded(Vector3(0.075, 0.085, 0.15), 0.008, Vector3(0, 1.045, 0.02), "#3b4348 r0.5 m0.45", _head)
	rounded(Vector3(0.05, 0.012, 0.09), 0.004, Vector3(0, 1.094, 0.02), "#c77a55 r0.3 m0.9", _head)
	cylinder(0.016, 0.018, Vector3(0.0, 1.108, 0.05), "#17130f r0.24", _head)
	words("ARDMORE", 0.011, Vector3(0, 1.05, 0.0962), Color("d9c49a"), "deco", _head)
	_cutter = pivot(Vector3(0, 1.0, 0.0), _head)
	rounded(Vector3(0.022, 0.018, 0.1), 0.004, Vector3(0, -0.018, 0.03), "#c9c8c4 r0.25 m1", _cutter)
	rounded(Vector3(0.05, 0.046, 0.05), 0.007, Vector3(0, -0.062, 0.06), "#17130f r0.24", _cutter)
	cylinder(0.018, 0.012, Vector3(0, -0.034, 0.06), "#c77a55 r0.3 m0.9", _cutter)
	for side: float in [-1.0, 1.0]: # The wires to its coil.
		tube([Vector3(side * 0.008, -0.045, 0.036), Vector3(side * 0.02, -0.02, 0.0), Vector3(side * 0.014, 0.02, -0.03)], 0.0016, "#a8442e r0.6" if side > 0.0 else "#1a1714 r0.6", _cutter)
	lathe([Vector2(0, -0.13), Vector2(0.0024, -0.116), Vector2(0.0024, -0.084)], Vector3(0, 0, 0.06), "#c9c8c4 r0.2 m1", _cutter)
	tube([Vector3(0.026, -0.05, 0.06), Vector3(0.05, -0.036, 0.09), Vector3(0.05, -0.03, 0.13)], 0.004, "#c9c8c4 r0.25 m1", _cutter) # The lever that lowers it.
	ball(0.009, Vector3(0.05, -0.03, 0.135), "#d9694f r0.4", _cutter)
	# The tube that sucks the thread away, with its mouth behind the needle.
	tube([Vector3(-0.012, -0.112, 0.045), Vector3(-0.03, -0.085, 0.025), Vector3(-0.045, 0.0, -0.03), Vector3(-0.045, 0.09, -0.07)], 0.007, "#c77a55 r0.3 m0.9", _cutter)
	_curl = pivot(Vector3(0.0, -0.128, 0.058), _cutter)
	var curl: Array[Vector3] = []
	for i: int in 29:
		var turn := TAU * i / 7.0
		curl.append(Vector3(cos(turn) * 0.004, i * 0.0009, sin(turn) * 0.004))
	part(Shapes.tube(PackedVector3Array(curl), 0.0008, Blocks.material("#08080a r0.3"), 4), Vector3.ZERO, _curl)
	_curl.rotation = Vector3(-0.5, 0, 0.75)
	_heap = pivot(Vector3(0.0, -0.13, 0.06), _cutter)
	_tangle(_heap, 0.04, 90)
	# The jar, with what has been cut away in it.
	lathe([Vector2(0.05, 0), Vector2(0.052, 0.006), Vector2(0.052, 0.15), Vector2(0.05, 0.155)], Vector3(0.4, 0.812, -0.2), "#b9c8c4 r0.05 a0.22")
	_jar = pivot(Vector3(0.4, 0.816, -0.2))
	_tangle(_jar, 0.045, 150, 0.13)
	_hose = MeshInstance3D.new()
	_hose.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_hose)
	_lower(false, true)
	_slide_head(0.0)
	box(Vector3(0.44, 0.042, 0.004), Vector3(0.05, 0.775, 0.301), "#e8dcbc r0.85")
	_card = words("", 0.03, Vector3(0.05, 0.775, 0.3045), Color("241b18"), "typed")


## Black thread wound into itself.
func _tangle(parent: Node3D, wide: float, count: int, tall := 0.0) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = count
	var path := PackedVector3Array()
	var turn := 0.0
	for i: int in count:
		turn += dice.randf_range(0.6, 1.4)
		var out := wide * sqrt(dice.randf_range(0.15, 1.0))
		var up := tall * i / count if tall > 0.0 else dice.randf_range(0.002, wide * 0.7)
		path.append(Vector3(cos(turn) * out, up, sin(turn) * out))
	part(Shapes.tube(path, 0.0012, Blocks.material("#08080a r0.3"), 3), Vector3.ZERO, parent)


## Moves the carriage over this radius of the disc, or to its rest beyond the edge if 0.
func _slide_head(radius: float) -> void:
	var x := radius if radius > 0.0 else 0.215
	if is_equal_approx(_head.position.x, x):
		return
	if absf(_head.position.x - x) > 0.01 and is_inside_tree() and step != Step.EMPTY:
		create_tween().tween_method(_put_head, _head.position.x, x, 0.35).set_trans(Tween.TRANS_SINE)
	else:
		_put_head(x)


func _put_head(x: float) -> void:
	_head.position.x = x
	if absf(x - _hose_at) < HOSE_STEP:
		return
	_hose_at = x
	var from := Vector3(x - 0.045, 1.09, -0.07)
	var to := Vector3(0.4, 1.01, -0.2)
	var path := PackedVector3Array()
	for i: int in 13:
		path.append(from.bezier_interpolate(from + Vector3(0, 0.12, -0.06), to + Vector3(0, 0.16, 0), to, i / 12.0))
	_hose.mesh = Shapes.tube(path, 0.0085, Blocks.material("#8a4330 r0.75"), 8)


func _lower(down: bool, instant := false) -> void:
	var goal := 0.0 if down else -0.22
	if _dropping != null:
		_dropping.kill()
	if instant:
		_cutter.rotation.x = goal
		return
	_dropping = create_tween()
	_dropping.tween_property(_cutter, "rotation:x", goal, 0.35).set_trans(Tween.TRANS_SINE)


# --- The microscope

func _build_scope() -> void:
	_eyepiece = pivot(Vector3(0.3, 0.955, 0.24))
	tube([Vector3.ZERO, Vector3(-0.05, 0.012, -0.02), Vector3(-0.1, 0.012, -0.045)], 0.007, "#b8924e r0.32 m0.9", _eyepiece)
	lathe([Vector2(0, -0.075), Vector2(0.006, -0.073), Vector2(0.007, -0.05), Vector2(0.0135, -0.044), Vector2(0.0135, 0.05), Vector2(0.017, 0.052), Vector2(0.017, 0.066), Vector2(0, 0.067)], Vector3(-0.112, 0.012, -0.05), "#b8924e r0.32 m0.9", _eyepiece)
	cylinder(0.018, 0.012, Vector3(-0.112, 0.02, -0.05), "#17130f r0.3", _eyepiece)
	_scope = PropStation.new()
	_scope.name = "Microscope"
	_scope.prompt = "Look at the groove"
	_scope.hint = "[Esc]  Look up"
	_scope.position = _eyepiece.position + Vector3(-0.1, 0.03, -0.045)
	add_child(_scope)
	Blocks.add_shape(_scope, "Shape", Vector3(0.12, 0.19, 0.12), Vector3.ZERO)
	_scope.view = Marker3D.new()
	_scope.add_child(_scope.view)
	_scope.view.rotation.x = -PI / 2.0
	_scope.view.position = Vector3(-0.01, 0.13, 0)
	_scope.field_of_view = 26.0
	var sheet := SubViewport.new()
	sheet.size = Vector2i(720, 450)
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_scope.add_child(sheet)
	_grooves = LullBoothGrooves.new()
	sheet.add_child(_grooves)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = sheet.get_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.1)
	quad.material = glass
	var seen := part(quad, Vector3(-0.01, -0.02, 0), _scope)
	seen.rotation.x = -PI / 2.0
	seen.visible = false
	_scope.began.connect(func() -> void:
		seen.visible = true
		_grooves.show_disc(_groove_parts())
		sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS)
	_scope.finished.connect(func() -> void:
		seen.visible = false
		sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED)


## How much of the picture has grooves: none on a blank, half where it is being cut.
func _groove_parts() -> float:
	return 0.0 if step in [Step.EMPTY, Step.READY, Step.ROLLING] else (0.5 if step == Step.CUTTING else 1.0)
