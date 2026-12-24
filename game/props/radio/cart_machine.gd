extends Prop
## A rack of eight tape cartridges on one button each, and a spare deck on top
## for a cart the player brings.

const CARTS: Array[Array] = [
	["jingle", "STATION ID", "#b8532a"], ["sweeper", "SWEEPER", "#1f4a4c"],
	["applause", "APPLAUSE", "#c9a03c"], ["foghorn", "FOGHORN", "#54616a"],
	["rooster", "ROOSTER", "#a8402c"], ["ding", "ELEVATOR", "#8a7a5c"],
	["sponsor", "SPONSOR", "#4a6a3c"], ["blank", "", "#d8ccb0"],
]
## Carts the shelf has, by the end of their ids.
const LOOSE: Array[Array] = [
	["rain", "Rain cart", "RAIN", "#46606e"], ["laughter", "Laughter cart", "LAUGHTER", "#c07a2c"],
	["telephone", "Telephone cart", "TELEPHONE", "#7a3040"],
]
const SPONSORS: Array[String] = ["sponsor_soup", "sponsor_lamp"]
const JINGLES := 3
const STEP := Vector2(0.17, 0.105)
const FIRST := Vector2(-0.255, 0.2)
const SPARE := Vector3(0, 0.345, 0.0)
const CART := Vector3(0.14, 0.03, 0.12)

var plays: Dictionary = {}

var _lamps: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _handles: Array[Interactable] = []
var _running := -1
var _spare: Node3D
var _spare_id := ""
var _spare_handle: Interactable
var _lamp_spare: MeshInstance3D
var _blink := 0.0
var _check := 0.0
var _air: RadioAir


func _ready() -> void:
	remember()
	for i: int in CARTS.size():
		var at := Vector3(FIRST.x + STEP.x * (i % 4), FIRST.y - STEP.y * (i / 4), 0.145)
		rounded(CART, 0.004, at - Vector3(0, 0, 0.045), "#e4dac0 r0.55")
		box(Vector3(0.125, 0.022, 0.002), at + Vector3(0, 0, 0.0155), CARTS[i][2] + " r0.6")
		_labels.append(words(CARTS[i][1], 0.021, at + Vector3(0, 0, 0.0172), Color("#fbf3df"), "sign"))
		_lamps.append(rounded(Vector3(0.05, 0.022, 0.014), 0.005, at + Vector3(0, -0.038, -0.018), "#5a3a14 r0.4"))
		var button := handle("", Vector3(0.15, 0.085, 0.05), at + Vector3(0, -0.015, 0.01), func(_player: Player) -> void: press(i))
		button.name = "Cart%d" % i
		_handles.append(button)
	_lamp_spare = rounded(Vector3(0.05, 0.022, 0.014), 0.005, SPARE + Vector3(0.12, 0, 0.12), "#5a3a14 r0.4")
	_spare_handle = handle("Empty cart deck", Vector3(0.32, 0.075, 0.1), SPARE + Vector3(0, 0, 0.09), _use_spare)
	_spare_handle.name = "Spare"
	Facts.fact_changed.connect(func(id: String, _value: Variant) -> void:
		if id == "radio.hours":
			_show())
	_show()
	set_process(false)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)


## Runs one of the eight carts, or stops it if it is running.
func press(i: int) -> void:
	if _air == null:
		return
	sound("radio_ctl_cart", _handles[i].position, -6.0)
	if _running == i and _air.is_busy(RadioAir.Channel.CART):
		_air.stop(RadioAir.Channel.CART)
		return
	var id: String = CARTS[i][0]
	var turn := int(plays.get(id, 0))
	plays[id] = turn + 1
	_air.stop(RadioAir.Channel.CART)
	match id:
		"jingle":
			_play("radio_jingle_%d" % (turn % JINGLES + 1), id)
		"ding":
			_play("elevator_ding", id)
		"sponsor":
			_air.say(RadioAir.Channel.CART, "radio_mic/" + SPONSORS[turn % SPONSORS.size()], &"cart", global_position)
		"blank":
			_play_blank(turn)
		_:
			_play("radio_cart_" + id, id)
	_run(i)
	fact("radio_cart_" + id)


## The cart nobody labeled. After a finished hour, somebody has.
func _play_blank(turn: int) -> void:
	if int(Facts.value("radio.hours", 0)) > 0:
		_air.say(RadioAir.Channel.CART, "radio_mic/blank_2", &"cart", global_position)
	elif turn % 2 == 0:
		_play("radio_cart_blank", "blank")
	else:
		_air.say(RadioAir.Channel.CART, "radio_mic/blank_1", &"cart", global_position)


func _play(recording: String, id: String) -> void:
	if not ResourceLoader.exists(Sounds.FOLDER + recording + ".ogg"):
		recording = "elevator_ding"
	_air.play(RadioAir.Channel.CART, Sounds.stream(recording), &"cart", id, global_position)


func _run(which: int) -> void:
	_running = which
	_blink = 0.0
	set_process(true)


func _use_spare(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and String(held.id).begins_with("cart:"):
		var id := String(held.id).get_slice("cart:", 1)
		var before := _spare_id
		Hands.of(player).discard()
		if not before.is_empty():
			Hands.of(player).take(held_cart(before))
		_load_spare(id)
		sound("radio_ctl_cart", SPARE, -3.0, 0.9)
	elif _spare_id.is_empty():
		Captions.say(self, "Nothing in it. The spare carts are on the shelf by the door.")
	elif _running == CARTS.size() and _air != null and _air.is_busy(RadioAir.Channel.CART):
		_air.stop(RadioAir.Channel.CART)
	elif _air != null:
		sound("radio_ctl_cart", SPARE, -6.0)
		_play("radio_cart_" + _spare_id, _spare_id)
		_run(CARTS.size())


func _load_spare(id: String) -> void:
	_spare_id = id
	if _spare != null:
		_spare.queue_free()
		_spare = null
	if not id.is_empty():
		_spare = pivot(SPARE + Vector3(-0.05, -0.016, 0.05))
		_spare.add_child(cart_mesh(id))
	_show()


func _show() -> void:
	for i: int in CARTS.size():
		var title: String = CARTS[i][1]
		if CARTS[i][0] == "blank":
			var known := int(Facts.value("radio.hours", 0)) > 0
			_labels[i].text = "you, later" if known else ""
			_labels[i].font = Lettering.font("hand")
			_labels[i].pixel_size = 0.026 / 64.0
			_labels[i].modulate = Color("#25356b")
			title = "you, later" if known else "no label"
		_handles[i].prompt = "Play cart: " + title.to_lower()
	_spare_handle.prompt = "Empty cart deck" if _spare_id.is_empty() else "Play cart: " + _spare_id


func _process(delta: float) -> void:
	_blink += delta
	var busy := _air != null and _air.is_busy(RadioAir.Channel.CART)
	var bright := busy and fmod(_blink, 0.7) < 0.5
	for i: int in CARTS.size():
		_light(_lamps[i], bright and i == _running)
	_light(_lamp_spare, bright and _running == CARTS.size())
	if not busy and _blink > 0.3:
		_running = -1
		set_process(false)


func _light(lens: MeshInstance3D, on: bool) -> void:
	lens.set_surface_override_material(0, Blocks.material("#ffb04a r0.4 g3" if on else "#5a3a14 r0.4"))


func capture() -> Variant:
	return {"plays": plays, "spare": _spare_id}


func restore(state: Variant) -> void:
	plays = state.plays
	_load_spare(String(state.spare))


static func _about(id: String) -> Array:
	for cart: Array in LOOSE:
		if cart[0] == id:
			return cart
	return [id, "Tape cart", id.to_upper(), "#8a7a5c"]


## A cartridge lying flat with its label toward +Z.
static func cart_mesh(id: String) -> Node3D:
	var about := _about(id)
	var root := Node3D.new()
	var shell := MeshInstance3D.new()
	shell.mesh = Blocks.rounded_mesh(CART, 0.004, "#e4dac0 r0.55")
	shell.position.y = CART.y / 2.0
	root.add_child(shell)
	var band := MeshInstance3D.new()
	band.mesh = Blocks.box_mesh(Vector3(0.125, 0.022, 0.002), about[3] + " r0.6")
	band.position = Vector3(0, CART.y / 2.0, CART.z / 2.0)
	root.add_child(band)
	var top := MeshInstance3D.new()
	top.mesh = Blocks.box_mesh(Vector3(0.1, 0.001, 0.07), about[3] + " r0.6")
	top.position = Vector3(0, CART.y, -0.01)
	root.add_child(top)
	for flat: bool in [true, false]:
		var label := Label3D.new()
		label.text = about[2]
		label.font = Lettering.font("sign")
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = 0.016 / 64.0
		label.modulate = Color("#fbf3df")
		label.position = Vector3(0, CART.y + 0.0012, -0.01) if flat else Vector3(0, CART.y / 2.0, CART.z / 2.0 + 0.0015)
		label.rotation.x = -PI / 2.0 if flat else 0.0
		root.add_child(label)
	return root


static func held_cart(id: String) -> Held:
	var held := Held.new(StringName("cart:" + id), _about(id)[1], CART)
	held.add_child(cart_mesh(id))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.6, 0.3, 0)), Vector3(0.2, -0.24, -0.45))
	return held
