class_name AirportVending
extends Prop
## Six things for travelers. A lit button turns the coil, and the thing lands in the
## tray. It takes no money.

const GOODS: Array = [["pillow", "NECK PILLOW"], ["plugs", "EAR PLUGS"], ["map", "MAP"], ["sock", "SOCKS"], ["air", "AIR FRESHENER"], ["warm", "COFFEE, HOT"]]
const SHELF := Vector3(-0.30, 1.42, 0.12)

var _coils: Array[Node3D] = []
var _shown: Array[Node3D] = []
var _waiting: Held
var _flap: Interactable
var _busy := false


func _ready() -> void:
	part(AirportKit.mesh("machines/machines", "vending"), Vector3.ZERO).name = "Cabinet"
	var weld := Office80Weld.new()
	for row: int in 2:
		weld.box(Vector3(0.72, 0.02, 0.34), Vector3(-0.09, 1.03 + (1 - row) * 0.36, 0.14), AirportKit.STEEL)
	for i: int in GOODS.size():
		var at := _slot(i)
		var held := AirportGoods.make(GOODS[i][0])
		var stand := pivot(at + Vector3(0, 0.03, 0.02))
		held.scale = Vector3.ONE * (0.62 if GOODS[i][0] == "pillow" else 0.9)
		if GOODS[i][0] == "map":
			held.scale = Vector3.ONE * 0.75
			held.rotation.x = 1.2
			held.position.y = 0.06
		stand.add_child(held)
		Blocks.light_from_probes(held)
		_shown.append(stand)
		var coil := pivot(at + Vector3(0, 0.02, -0.02))
		var path := PackedVector3Array()
		for step: int in 40:
			var a := step * 0.62
			path.append(Vector3(cos(a) * 0.05, 0.05 + sin(a) * 0.05, -0.12 + step * 0.0062))
		tube(path, 0.0022, AirportKit.STEEL, coil)
		_coils.append(coil)
		var key := Vector3(0.40, 1.52 - i * 0.075, 0.355)
		weld.box(Vector3(0.06, 0.05, 0.016), key - Vector3(0, 0, 0.028), "#f4b80c r0.4 g0.35", Vector3.ZERO, 0.006)
		words(str(i + 1), 0.034, key + Vector3(0, 0, -0.0195), Color("121212"), "sign")
		words(GOODS[i][1], 0.022, at + Vector3(0, -0.012, 0.165), Color("e9e4d4"), "sign").visibility_range_end = 5.0
		handle("%d  %s" % [i + 1, String(GOODS[i][1]).capitalize()], Vector3(0.08, 0.07, 0.06), key, func(_player: Player) -> void: vend(i))
	part(weld.done(), Vector3.ZERO)
	words("TRAVEL NECESSITIES", 0.084, Vector3(0, 1.868, 0.323), Color("f4b80c"), "sign")
	words("Press a number", 0.042, Vector3(0, 1.783, 0.323), Color("e9e4d4"), "sign_light")
	lamp(Vector3(-0.08, 1.55, 0.26), Color("eef4e6"), 0.35, 1.6)
	_flap = handle("Push the flap", Vector3(0.56, 0.24, 0.12), Vector3(-0.1, 0.52, 0.34), _reach_in)


func _slot(i: int) -> Vector3:
	return Vector3(SHELF.x + (i % 3) * 0.225, 1.04 + (1 - i / 3) * 0.36, SHELF.z)


func vend(i: int) -> void:
	if _busy:
		return
	if _waiting != null:
		Captions.say(self, "There is already something in the tray.")
		return
	_busy = true
	sound("airport_button", Vector3(0.4, 1.4, 0.36), -8.0, 1.2)
	sound("airport_vend", Vector3(0, 1.2, 0.2), -7.0)
	var turn := create_tween()
	turn.tween_property(_coils[i], "rotation:z", _coils[i].rotation.z - TAU, 1.5)
	turn.parallel().tween_property(_shown[i], "position:z", SHELF.z + 0.15, 1.5)
	turn.tween_property(_shown[i], "position:y", 0.62, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	turn.tween_callback(func() -> void:
		sound("airport_thud", Vector3(0, 0.6, 0.2), -4.0)
		_shown[i].hide()
		_waiting = AirportGoods.make(GOODS[i][0])
		_flap.prompt = "Take the " + _waiting.title.to_lower()
		_busy = false)


func _reach_in(player: Player) -> void:
	if _waiting == null:
		sound("airport_flap", Vector3(0, 0.5, 0.3), -10.0, 0.6)
		return
	Hands.of(player).take(_waiting)
	_waiting = null
	_flap.prompt = "Push the flap"


func _process(_delta: float) -> void:
	if _busy:
		return
	for i: int in _shown.size(): # Restocked, once nobody is looking.
		if not _shown[i].visible and not AirportKit.watched(self, to_global(Vector3(0, 1.3, 0.3))):
			_shown[i].position = _slot(i) + Vector3(0, 0.03, 0.02)
			_shown[i].show()


func _exit_tree() -> void:
	if _waiting != null and _waiting.get_parent() == null:
		_waiting.queue_free()
