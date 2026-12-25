class_name P92Speech
extends FinaleAct
## The speech of Jupiter. At the well of ink in the middle of the page the player writes a word on the
## line that was left empty. The birds form it in the sky, its last letter becomes an M and the M an
## eagle, and the eagle lays a wing on the page as the way up.
##
## Everything after Enter is a function of the seconds since then (`_show_at`), so that the act can be
## left at any time and goes on by itself, and a picture can be taken of any moment.

const FACT := "finale:word" ## What was written. 94 or 95 may want it.
const MOST := 24 # Letters.
const DEFAULT := "Diligite"
const PHRASE: Array[String] = ["DILIGITE", "IUSTITIAM", "QUI IUDICATIS", "TERRAM"]
const SKY := Vector3(0, 58, -84) # The middle of a word.
const FIELD := Vector2(134, 38)
const LINE := Vector3(2.5, 0.03, 7.3) # The middle of the empty line, at the foot of the letters.
const LINE_WIDE := 50.0
const LINE_HIGH := 5.6
const WELL := Vector3(0, 0, 14.6)
const EAGLE_OPEN := 9.0 # Poses, as in p92_eagle.py.
const EAGLE_DOWN := 17.0
# Seconds after Enter.
const RISE := 0.6
const FORM := 3.6
const FORMED := 7.8
const DISSOLVE := 11.4
const LETTER := 15.4
const TURN := 17.2
const SPREAD := 23.2
const LOWER := 25.8
const LANDED := 31.2
const END := 33.0
const LOOK_UP := 24.6 # Then the player has their own eyes back.
const CATCH := 1.3 # How far below the wing somebody has fallen when they are caught.

var word := "" ## What stands on the page.
var draft := "" ## What is being written.
var clock := -1.0 ## Seconds since Enter, or less than 0.
var writing: PropStation

var _flock: P92Flock
var _near: P92Flock # A smaller one that stays on the page.
var _book: P92Book
var _eagle: P92Eagle
var _page: P92Line
var _quill: P92Quill
var _way: Node3D
var _way_paint: ShaderMaterial
var _way_solid: CollisionShape3D
var _idle := 3.0
var _spelled := {} # Which text is in which slot.
var _last := 0.99
var _scatter_from := 0.0
var _heard: Dictionary[String, bool] = {}
var _safe := Vector3.INF
var _since_safe := 0.0
var _catching := false
var _again := -1.0 # Seconds since a word was written after the act.
var _air: AudioStreamPlayer3D
var _beyond: FinaleSouls # Light at the gate, once the way is open.


func _build() -> void:
	_book = P92Book.of(self)
	_flock = P92Flock.of(24)
	add_child(_flock)
	_near = P92Flock.of(5)
	add_child(_near)
	_near.fly(P92Flock.PAGE, P92Flock.PAGE, 0.0)
	_eagle = P92Eagle.new()
	add_child(_eagle)
	_page = P92Line.new()
	_page.position = LINE
	add_child(_page)
	_page.set_up(_book, Vector2(LINE_WIDE, LINE_HIGH))
	_well()
	_quill = P92Quill.new()
	_quill.position = WELL + Vector3(3.1, 0.0, -1.0)
	add_child(_quill)
	_quill.set_up(_book)
	_lay_way()
	_beyond = FinaleSouls.one(Vector3(0, 18.6, -46.6), Color("#ffdf9c"), 9.0)
	_beyond.value(&"drift", 0.0)
	add_child(_beyond)
	word = String(Facts.value(FACT, ""))
	_page.show_text(word)
	_air = loop("loop_finale_p92_wings", Vector3(0, 20, -20), -16.0, 160.0)
	_air.unit_size = 24.0
	_air.play()
	var bed := loop("loop_finale_paradiso", Vector3(0, 8, 0), -18.0, 300.0)
	bed.unit_size = 60.0
	bed.play()
	_idle_at(_idle)


func _well() -> void:
	var gold := _book.metal(Color("#f0a63c"))
	var land := (load(FinaleGround.LAND % "p92_well") as PackedScene).instantiate()
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		part((piece as MeshInstance3D).mesh, WELL).material_override = gold
	land.free()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 8.7
	var ink := part(plane, WELL + Vector3.UP * 0.12)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/finale/paradiso/p92_ink.gdshader")
	paint.set_shader_parameter(&"waves", load("res://art/textures/hotel_marble_white/normal.jpg"))
	ink.material_override = paint
	_book.mirror(paint)
	var solid := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 4.75
	round_.height = 1.6
	solid.shape = round_
	solid.position = WELL + Vector3.UP * 0.2
	add_child(solid)
	writing = station("Write a word", _hint(), Vector3(9.9, 1.9, 9.9), WELL + Vector3.UP * 0.75, _over_line().origin, LINE + Vector3(0, 0, -3.4))
	writing.began.connect(func() -> void:
		draft = ""
		_aim())
	writing.pressed.connect(_on_pressed)
	writing.finished.connect(func() -> void:
		if clock < 0.0 and _again < 0.0:
			draft = ""
			_page.show_text(word)
			_quill.go_home())


func _hint() -> String:
	return "[A] to [Z]  Write a word      [Enter]  Finish it      [Esc]  Step back"


func _over_line() -> Transform3D:
	var eye := Vector3(2.5, 17.0, 26.0)
	return Transform3D(Basis.looking_at(LINE + Vector3(0, 0, -4.6) - eye), eye)


func _lay_way() -> void:
	var land := (load(FinaleGround.LAND % "p92_way") as PackedScene).instantiate()
	_way = pivot(Vector3.ZERO)
	_way_paint = ShaderMaterial.new()
	_way_paint.shader = preload("res://game/props/finale/paradiso/p92_way.gdshader")
	_book.mirror(_way_paint)
	part((land.get_node(^"way") as MeshInstance3D).mesh, Vector3.ZERO, _way).material_override = _way_paint
	_way_solid = CollisionShape3D.new()
	_way_solid.shape = (land.get_node(^"solid") as MeshInstance3D).mesh.create_trimesh_shape()
	(_way_solid.shape as ConcavePolygonShape3D).backface_collision = true
	add_child(_way_solid)
	land.free()
	_open_way(0.0)


func _open_way(amount: float) -> void:
	_way.visible = amount > 0.0
	_way_paint.set_shader_parameter(&"reveal", amount)
	_way_solid.disabled = amount < 1.0
	if _beyond != null:
		_beyond.visible = amount > 0.0
		_beyond.value(&"shown", amount)


# Writing.

func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or is_busy():
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not key.echo:
			let_rise()
	elif key.keycode == KEY_BACKSPACE:
		draft = draft.left(-1)
		_write()
	elif key.unicode >= 32 and key.unicode != 127:
		type(String.chr(key.unicode))


func is_busy() -> bool:
	return (clock >= 0.0 and clock < END) or _again >= 0.0


func type(letter: String) -> void:
	if draft.length() >= MOST or (letter == " " and draft.is_empty()):
		return
	draft += letter
	sound("finale_p92_stroke_%d" % randi_range(1, 3), _page.position + _page.end(), -9.0, randf_range(0.94, 1.06))
	_write()


func _write() -> void:
	_page.show_text(draft, true)
	_quill.write_at(_page.position + _page.end())


## The word is finished. Whoever wrote nothing gives the first word of the page.
func let_rise() -> void:
	draft = draft.strip_edges()
	if draft.is_empty():
		draft = DEFAULT
	word = draft
	draft = ""
	Facts.put(FACT, word, ["finale"])
	_page.show_text(word, true)
	_quill.write_at(_page.position + _page.end())
	_quill.go_home()
	if clock >= END:
		_near.spell(P92Flock.WORD_A, word, _font(), Vector2(58, 13), Vector3(0, 21, -30))
		_again = 0.0
		if writing.in_use():
			writing.leave()
		return
	writing.say_hint("")
	begin()


func begin() -> void:
	_heard.clear()
	_scatter_from = 0.0
	clock = 0.0


func _font() -> Font:
	return Lettering.font("garamond")


func _spell(slot: int, text: String, free := 0.0) -> void:
	if _spelled.get(slot, "") != text:
		_spelled[slot] = text
		var letters := _flock.spell(slot, text, _font(), FIELD, SKY, free)
		_last = letters.last


# Every frame.

func _process(delta: float) -> void:
	var here := player_at()
	for paint: ShaderMaterial in [_flock.paint, _near.paint]:
		paint.set_shader_parameter(&"player", here)
	_way_paint.set_shader_parameter(&"player", player().global_position)
	if clock >= 0.0 and clock < END:
		clock = minf(clock + delta, END)
		_show_at(clock)
		if clock >= LANDED and not is_done():
			finish()
	elif clock < 0.0:
		_idle += delta
		_idle_at(_idle)
	if _again >= 0.0:
		_again += delta
		_near_word(_again)
	if writing.in_use():
		_aim()


func _physics_process(delta: float) -> void:
	var here := player_at()
	if here.y < -14.0 or absf(here.x) > 75.0 or here.z > 66.0 or here.z < -66.0: # Off the book altogether.
		player().velocity = Vector3.ZERO
		player().place(to_global(Vector3(0, 0.9, 22)), 0.0, 0.0)
		return
	if _way_solid.disabled or _catching:
		return
	var on := way_at(here.z)
	if player().is_on_floor() and here.z > -46.0 and here.z < 0.0 and absf(here.y - on.y) < 0.7 and absf(here.x - on.x) < 9.0:
		_safe = Vector3(lerpf(here.x, on.x, 0.7), on.y + 0.25, here.z)
		_since_safe = 0.0
	else:
		_since_safe += delta
		if _safe != Vector3.INF and _since_safe < 4.0 and here.y < on.y - CATCH and here.y > 0.8 and here.z < -4.0:
			_catch()
	if player().is_on_floor() and _since_safe > 1.0:
		_safe = Vector3.INF


## The middle of the wing by how far down the page it is. The same as way_middle and way_height in p92_eagle.py.
static func way_at(z: float) -> Vector3:
	var t := clampf((z + 43.4) / 42.2, 0.0, 1.0)
	var s := 0.72 * t + 0.28 * t * t * (3.0 - 2.0 * t)
	return Vector3(3.0 * t + 2.6 * sin(t * PI), 16.45 - 16.4 * s, z)


## Whoever steps off the wing is lifted back onto it.
func _catch() -> void:
	_catching = true
	var who := player()
	who.frozen = true
	sound("finale_p92_lift", who.global_position - global_position, -8.0)
	var from := who.global_position
	var to := to_global(_safe)
	var lift := create_tween()
	lift.tween_method(func(t: float) -> void:
		who.place(from.lerp(to, t) + Vector3.UP * sin(t * PI) * 1.2), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await lift.finished
	who.frozen = false
	_catching = false
	_since_safe = 0.0


func _exit_tree() -> void:
	if _catching and is_instance_valid(player()):
		player().frozen = false


## While nothing is written, the birds spell the first words of the page, and rest on it.
func _idle_at(time: float) -> void:
	const EACH := 17.0
	const PAUSE := 16.0
	var whole := EACH * PHRASE.size() + PAUSE
	var at := fposmod(time, whole)
	var which := int(at / EACH)
	_flock.value(&"scatter", 0.0)
	if which >= PHRASE.size():
		at -= EACH * PHRASE.size()
		if at < PAUSE - 5.0:
			_flock.fly(P92Flock.AIR, P92Flock.PAGE, at / 6.0, 1.0 / 6.0, 0.0, 0.6)
		else:
			_flock.fly(P92Flock.PAGE, P92Flock.AIR, (at - PAUSE + 5.0) / 5.0, 0.2, 0.0, 0.6)
		return
	var slot := P92Flock.WORD_A if which % 2 == 0 else P92Flock.WORD_B
	_spell(slot, PHRASE[which], 0.12)
	at -= which * EACH
	if at < 11.5:
		_flock.fly(P92Flock.AIR, slot, at / 6.0, 1.0 / 6.0, 0.75, 0.7)
	else:
		_flock.fly(slot, P92Flock.AIR, (at - 11.5) / 5.5, 1.0 / 5.5, 0.6, 0.7)


## The whole act, at a moment.
func _show_at(t: float) -> void:
	_book.dusk(dusk_at(t))
	_flock.value(&"dusk", dusk_at(t))
	_near.value(&"dusk", dusk_at(t))
	_eagle.set_dusk(dusk_at(t))
	_page.glow(smoothstep(0.0, 1.2, t) * (1.0 - 0.55 * smoothstep(FORM, FORMED, t)) * 1.0 if t < END else 0.45)
	_book.page.set_shader_parameter(&"word_light", Vector4(LINE.x, global_position.y, LINE.z - 2.0, 0.9 * smoothstep(0.0, 1.5, t) - 0.55 * smoothstep(FORM, FORMED, t)))
	if t < FORM:
		_flock.value(&"scatter", smoothstep(RISE, FORM - 0.2, t) * 0.999)
		_hear("rise", "finale_p92_rise", WELL, t > RISE)
	elif t < DISSOLVE:
		_spell(P92Flock.WORD_A, word)
		_flock.value(&"scatter", 0.0)
		var long := FORMED - FORM
		_flock.fly(P92Flock.AIR, P92Flock.WORD_A, (t - FORM) / long, 1.0 / long, 0.7, 0.55)
		_hear("word", "finale_p92_word", SKY, t > FORM + 1.2)
	elif t < TURN:
		_spell(P92Flock.WORD_A, word)
		_flock.value(&"scatter", 0.0)
		var long := LETTER - DISSOLVE
		_flock.value(&"loose", 0.35)
		_flock.fly(P92Flock.WORD_A, P92Flock.LETTER, (t - DISSOLVE) / long, 1.0 / long, 0.0, 0.9, _last)
		_hear("letter", "finale_p92_letter", SKY, t > DISSOLVE + 1.0)
	else:
		_flock.value(&"scatter", 0.0)
		_flock.value(&"loose", 0.8)
		_flock.fly(P92Flock.LETTER, P92Flock.EAGLE, (t - TURN) / 3.4, 1.0 / 3.4, 0.0, 0.0)
		_hear("eagle", "finale_p92_eagle", SKY, t > TURN)
	var pose := EAGLE_OPEN * _soft((t - TURN) / (SPREAD - TURN))
	pose += (EAGLE_DOWN - EAGLE_OPEN) * _soft((t - LOWER) / (LANDED - LOWER))
	_flock.value(&"pose", pose)
	_eagle.show_at(pose, clampf((t - TURN - 0.4) / (SPREAD - TURN + 0.6), 0.0, 1.0))
	_hear("lower", "finale_p92_lower", Vector3(4, 20, -40), t > LOWER + 0.3)
	_open_way(clampf((t - LANDED + 2.6) / 2.6, 0.0, 1.0))
	if t > SPREAD and t < SPREAD + 1.0 and not _heard.has("speaks"):
		_heard["speaks"] = true
		_hear("voice", "finale_p92_voice", SKY, true)
		Captions.say(self, "“Being just and merciful\nAm I exalted here unto that glory\nWhich cannot be exceeded by desire;”", 7.0)
	if t >= LOOK_UP and writing.in_use():
		player().place(player().global_position, 0.0, deg_to_rad(21.0))
		writing.leave()


static func _soft(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func dusk_at(t: float) -> float:
	return smoothstep(0.8, 7.0, t) * lerpf(1.0, 0.86, smoothstep(LOWER, END, t))


func _hear(id: String, name_: String, at: Vector3, when: bool) -> void:
	if when and not _heard.has(id):
		_heard[id] = true
		if clock < END:
			var speaker := loop(name_, at, -2.0, 400.0)
			speaker.unit_size = 70.0
			speaker.play()
			speaker.finished.connect(speaker.queue_free)


## Where the camera is while somebody writes and while the word rises: over the line, then low on the page, looking up.
func _aim() -> void:
	var from := _over_line()
	if clock < 0.0:
		writing.aim(global_transform * from)
		return
	var eye := to_local(player().global_position) + Vector3.UP * 1.67
	var up := Transform3D(Basis.from_euler(Vector3(deg_to_rad(21.0), 0, 0)), eye)
	var middle := Transform3D(Basis.from_euler(Vector3(deg_to_rad(6.0), 0, 0)), Vector3(1.0, 9.0, 27.0))
	var a := _soft((clock - 0.8) / 2.6)
	var b := _soft((clock - 2.0) / 3.2)
	writing.aim(global_transform * from.interpolate_with(middle, a).interpolate_with(up, b))


## A word written after the act: the birds of the page hold it up for a while.
func _near_word(t: float) -> void:
	_page.glow(lerpf(1.0, 0.45, smoothstep(2.0, 9.0, t)))
	if t < 9.0:
		_near.value(&"sky_size", 0.4)
		_near.fly(P92Flock.PAGE, P92Flock.WORD_A, t / 4.0, 0.25, 0.6, 0.25)
	else:
		_near.fly(P92Flock.WORD_A, P92Flock.PAGE, (t - 9.0) / 4.0, 0.25, 0.4, 0.25)
	if t > 13.0:
		_again = -1.0


## A light of the eye answers one that was touched on the page.
func flare(which: int) -> void:
	_eagle.flare(which)


func focus() -> Vector3:
	return to_global(WELL + Vector3.UP * 1.2) if clock < LOWER else to_global(Vector3(3, 2, -4))


func _show_done() -> void:
	clock = END
	_heard["speaks"] = true
	for id: String in ["rise", "word", "letter", "eagle", "lower"]:
		_heard[id] = true
	_show_at(END)


## For pictures: stops the act at a moment. The camera stays with the station if no place is given.
func hold(t: float, text := "Justice", at: Array = [], yaw := 0.0, pitch := 0.0) -> void:
	set_process(false)
	word = text
	_page.show_text(word)
	_heard = {"speaks": true, "rise": true, "word": true, "letter": true, "eagle": true, "lower": true}
	clock = t
	_show_at(t)
	if at.is_empty():
		_aim()
	else:
		writing.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)), Vector3(at[0], at[1], at[2])))


## As before the act, whatever another picture showed.
func _hold_day() -> void:
	clock = -1.0
	_book.dusk(0.0)
	_flock.value(&"dusk", 0.0)
	_near.value(&"dusk", 0.0)
	_eagle.show_at(0.0, 0.0)
	_page.glow(0.0)
	_book.page.set_shader_parameter(&"word_light", Vector4.ZERO)
	_open_way(0.0)
	set_process(false)


func hold_writing(text: String) -> void:
	_hold_day()
	draft = text
	_write()
	_aim()


func hold_idle(time: float, at: Array, yaw := 0.0, pitch := 0.0) -> void:
	_hold_day()
	_idle = time
	_idle_at(time)
	writing.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0)), Vector3(at[0], at[1], at[2])))
