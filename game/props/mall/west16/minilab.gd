extends Prop
## The one-hour machine. Drop in a camera, keep the bath at the right heat,
## balance the color, and it prints the roll.

const Photos := preload("res://game/props/mall/west16/photos.gd")
const Disposable := preload("res://game/props/mall/west16/disposable.gd")

enum Step { EMPTY, BATH, BALANCE, PRINTING, READY }

const SLOT := Vector3(-0.86, 1.02, 0.36)
const TRAY := Vector3(0.95, 0.98, 0.33)
const MONITOR := Vector3(0.12, 1.5, 0.143)
const BATH_SECONDS := 9.0
const RIGHT_HEAT := 0.13 # Either side of the middle, of a gauge that runs from -1 to 1.

var step := Step.EMPTY
var images: Array[Image] = []
var showing := 0
var heat := -0.8
var warm := 0.0
var dark := 0.0
## How much of the bath was at the right heat.
var good := 0.0

var _station: PropStation
var _slot: Interactable
var _collect: Interactable
var _sheet: ShaderMaterial
var _film: MeshInstance3D
var _gauge: Node3D
var _needle: MeshInstance3D
var _title: Label3D
var _note: Label3D
var _bulbs: Array[MeshInstance3D] = []
var _motor: AudioStreamPlayer3D
var _packet: Node3D
var _left := 0.0
var _drift := 0.0
var _next_drop := 0.0
var _textures: Array[Dictionary] = []


func _ready() -> void:
	_sheet = Photos.paper()
	_sheet.set_shader_parameter(&"border", 0.0)
	_sheet.set_shader_parameter(&"glow", 0.9)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.3)
	quad.material = _sheet
	_film = part(quad, MONITOR + Vector3(0, 0.03, 0.002))
	_film.hide()
	_title = words("", 0.034, MONITOR + Vector3(0, 0.205, 0.003), Color("70ffb0"), "terminal")
	_note = words("", 0.026, MONITOR + Vector3(0, -0.155, 0.003), Color("ffc060"), "terminal")
	_gauge = pivot(MONITOR + Vector3(0, 0.02, 0.003))
	box(Vector3(0.42, 0.05, 0.001), Vector3.ZERO, "#1a3a2c g0.6", _gauge)
	box(Vector3(0.21 * RIGHT_HEAT * 2.0, 0.05, 0.0015), Vector3(0, 0, 0.0005), "#40e080 g1.2", _gauge)
	_needle = box(Vector3(0.007, 0.08, 0.002), Vector3(0, 0, 0.002), "#ff9040 g2", _gauge)
	_gauge.hide()
	for i: int in 4:
		_bulbs.append(ball(0.011, Vector3(-0.42 + i * 0.05, 1.06, 0.42), "#3a3c44 r0.4"))
	_motor = loop("loop_mall_minilab", Vector3(0, 0.9, 0.2), -8.0, 14.0)
	_packet = pivot(TRAY + Vector3(0, 0.02, 0))
	_make_packet(_packet)
	_packet.hide()
	_slot = handle("Drop in your film", Vector3(0.3, 0.24, 0.16), SLOT, _on_slot)
	_collect = handle("Take your pictures", Vector3(0.36, 0.16, 0.3), TRAY + Vector3(0, 0.05, 0), _on_collect)
	_station = station("Work the machine", "", Vector3(0.62, 0.62, 0.12), MONITOR + Vector3(0, -0.02, 0.06), MONITOR + Vector3(0, 0.06, 0.62), MONITOR)
	_station.pressed.connect(_on_key)
	_station.began.connect(_begin)
	_show()


func load_film(taken: Array[Image]) -> void:
	images = taken
	_textures.clear()
	for image: Image in images:
		_textures.append({"image": image})
	step = Step.BATH
	heat = -0.8
	good = 0.0
	showing = 0
	_left = BATH_SECONDS
	warm = (0.45 + randf() * 0.4) * (1.0 if randf() < 0.5 else -1.0)
	dark = (0.35 + randf() * 0.35) * (1.0 if randf() < 0.5 else -1.0)
	_motor.play()
	_show()


func _on_slot(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != Disposable.ID:
		Captions.say(self, "It takes disposable cameras, whole. The rack is by the door." if step == Step.EMPTY else "It has a roll in it.")
		return
	if step != Step.EMPTY and step != Step.READY:
		Captions.say(self, "One roll at a time.")
		return
	var works := held.get_node(^"Works")
	if (works.get(&"shots") as Array).is_empty():
		Captions.say(self, "Nothing has been taken yet. It wants something to look at.")
		return
	var taken: Array[Image] = works.call(&"finish")
	Hands.of(player).discard()
	sound("mall_tape_clunk", SLOT, -4.0, 0.7)
	load_film(taken)
	_station.use(player)


func _begin() -> void:
	if step == Step.EMPTY:
		Captions.say(self, "The machine is warm. It would like some film.")
	_show()


func _on_key(event: InputEvent) -> void:
	match step:
		Step.BALANCE:
			if event.is_action_pressed(&"fire") and _station.is_held():
				_print()
			elif event.is_action_pressed(&"extra") or Captions.picked(event) == 0:
				showing = (showing + 1) % images.size()
				sound("mall_flip", MONITOR, -14.0, 1.3)
				_show()
		Step.READY, Step.EMPTY:
			if event.is_action_pressed(&"fire") and step == Step.READY:
				var player := _station.player
				_station.leave()
				_on_collect(player)


func _process(delta: float) -> void:
	match step:
		Step.BATH:
			_bathe(delta)
		Step.BALANCE:
			var stick := _station.stick()
			if stick != Vector2.ZERO:
				warm = clampf(warm + stick.x * delta * 0.55, -1.0, 1.0)
				dark = clampf(dark + stick.y * delta * 0.55, -1.0, 1.0)
				_sheet.set_shader_parameter(&"warm", warm)
				_sheet.set_shader_parameter(&"dark", dark)
		Step.PRINTING:
			_left -= delta
			_next_drop -= delta
			if _next_drop <= 0.0 and _left > 0.3:
				_next_drop = 0.42
				showing = (showing + 1) % images.size()
				Photos.put_on(_sheet, _textures[showing])
				_sheet.set_shader_parameter(&"warm", warm)
				_sheet.set_shader_parameter(&"dark", dark)
				sound("mall_print_drop", TRAY, -8.0, randf_range(0.9, 1.1))
			if _left <= 0.0:
				_finish()


## The heat wanders. Left alone, it does badly, but it does finish.
func _bathe(delta: float) -> void:
	_left -= delta
	_drift = lerpf(_drift, randf_range(-1.0, 1.0), 1.0 - exp(-1.5 * delta))
	var push := -_station.stick().y if _station.in_use() else 0.0
	heat = clampf(heat + (_drift * 0.9 + push * 0.95) * delta, -1.0, 1.0)
	if absf(heat) < RIGHT_HEAT:
		good += delta / BATH_SECONDS
	_needle.position.x = heat * 0.2
	_title.text = "BATH  %.1f C" % (38.0 + heat * 6.0)
	_note.text = "Keep it in the green.  %d" % ceili(_left)
	if _left <= 0.0:
		step = Step.BALANCE
		sound("mall_timer", MONITOR, -10.0)
		_show()


func _print() -> void:
	step = Step.PRINTING
	_left = 0.5 + 0.42 * images.size()
	_next_drop = 0.0
	sound("switch", MONITOR, -10.0)
	_show()


func _finish() -> void:
	step = Step.READY
	_motor.stop()
	sound("mall_timer", MONITOR, -8.0)
	var prints: Array[Dictionary] = []
	for image: Image in images:
		# A cold bath leaves everything a little thin and grey.
		prints.append(Photos.with_look(image, {"warm": warm, "dark": dark - (1.0 - clampf(good * 1.6, 0.0, 1.0)) * 0.25, "grey": (1.0 - clampf(good * 1.6, 0.0, 1.0)) * 0.45}))
	Photos.keep_roll(prints)
	images = []
	_textures.clear()
	_show()


func _on_collect(player: Player) -> void:
	if step != Step.READY:
		return
	step = Step.EMPTY
	_show()
	var packet := Held.new(Photos.ENVELOPE, "Envelope of prints", Vector3(0.2, 0.02, 0.15))
	_make_packet(packet)
	packet.pose = Transform3D(Basis.from_euler(Vector3(1.15, -0.1, 0)), Vector3(0.13, -0.12, -0.36))
	packet.verb = "Read the label"
	packet.on_use = func(by: Player) -> void:
		Captions.say(by, "Prints: %d. Look through them on the light table." % Photos.last_roll().size())
	Hands.of(player).take(packet)


static func _make_packet(parent: Node3D) -> void:
	Blocks.add_mesh(parent, "Paper", Blocks.rounded_mesh(Vector3(0.2, 0.018, 0.15), 0.004, "#f0b040 r0.7"), Vector3(0, 0.009, 0))
	Blocks.add_mesh(parent, "Band", Blocks.box_mesh(Vector3(0.201, 0.0185, 0.04), "#d04030 r0.7"), Vector3(0, 0.0092, 0.03))
	var label := Label3D.new()
	label.text = "SAY WHEN"
	label.font = Lettering.font("round")
	label.font_size = 48
	label.pixel_size = 0.0006
	label.outline_size = 0
	label.modulate = Color("d04030")
	label.position = Vector3(0, 0.0192, -0.03)
	label.rotation.x = -PI / 2.0
	parent.add_child(label)


func _show() -> void:
	_film.visible = step in [Step.BALANCE, Step.PRINTING]
	_gauge.visible = step == Step.BATH
	if _film.visible:
		Photos.put_on(_sheet, _textures[showing])
		_sheet.set_shader_parameter(&"warm", warm)
		_sheet.set_shader_parameter(&"dark", dark)
	_packet.visible = step == Step.READY
	_collect.enabled = step == Step.READY
	for i: int in 4:
		_bulbs[i].material_override = Blocks.material("#40e080 g2.5" if step > i else "#3a3c44 r0.4")
	match step:
		Step.EMPTY:
			_title.text = "ONE HOUR PHOTO"
			_note.text = "Insert film."
			_station.say_hint("[Esc]  Leave")
		Step.BATH:
			_station.say_hint("[W]  Heat      [S]  Cool      [Esc]  Leave it to itself")
		Step.BALANCE:
			_title.text = "PICTURE %d OF %d" % [showing + 1, images.size()]
			_note.text = "Set the color for the whole roll."
			_station.say_hint("[A] [D]  Cooler, warmer      [W] [S]  Lighter, darker      [Q]  Next picture      [Space]  Print them all")
		Step.PRINTING:
			_title.text = "PRINTING"
			_note.text = "Do not say how long."
			_station.say_hint("[Esc]  Leave")
		Step.READY:
			_title.text = "READY"
			_note.text = "That was one hour."
			_station.say_hint("[Space]  Take your pictures      [Esc]  Leave")
