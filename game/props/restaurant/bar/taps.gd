extends Prop
## Two beer taps on a brass column. Put a glass under one, pull it, and take the glass.

const KINDS: Array[Array] = [["Blond beer", "#d99a2b", "Cold, with a good collar. The barman would nod."], ["Brown beer", "#4a2210", "Malt, smoke and an armchair."]]

var filled: Array = [0.0, 0.0]

var _glasses: Array[HotelGlass] = []
var _grips: Array[Node3D] = []
var _streams: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _busy := [false, false]


func _ready() -> void:
	remember()
	for i: int in 2:
		var x := -0.17 + 0.34 * i
		var glass := HotelGlass.new("beer")
		glass.position = Vector3(x, 0.012, 0.12)
		add_child(glass)
		_glasses.append(glass)
		var grip := pivot(Vector3(x, 0.345, 0.07))
		tube([Vector3.ZERO, Vector3(0, 0.05, 0)], 0.007, "#b8923f r0.26 m0.9", grip)
		lathe([Vector2(0, 0), Vector2(0.012, 0.004), Vector2(0.017, 0.05), Vector2(0.012, 0.085), Vector2(0, 0.09)], Vector3(0, 0.05, 0), RestDish.PLATE, grip)
		lathe([Vector2(0.0168, 0.04), Vector2(0.0172, 0.055)], Vector3(0, 0.05, 0), RestDish.RIM, grip)
		_grips.append(grip)
		var stream := cylinder(0.004, 1.0, Vector3(x, 0.13, 0.12), String(KINDS[i][1]) + " r0.1 g0.2")
		stream.hide()
		_streams.append(stream)
		_handles.append(handle("", Vector3(0.16, 0.46, 0.18), Vector3(x, 0.22, 0.11), func(player: Player) -> void: use(player, i)))
	_show()
	Blocks.light_from_probes(self)


func use(player: Player, i: int) -> void:
	if _busy[i]:
		return
	if float(filled[i]) > 0.5:
		filled[i] = 0.0
		_show()
		RestBarDrink.hand(player, "beer", KINDS[i][0], KINDS[i][2], Color(String(KINDS[i][1])), 0.018)
		return
	_busy[i] = true
	sound("click", _grips[i].position, -18.0, 0.7)
	var speaker := loop("loop_soda", _glasses[i].position + Vector3.UP * 0.1, -14.0, 9.0)
	speaker.pitch_scale = 0.7
	speaker.play()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_grips[i], "rotation:x", 0.9, 0.25)
	tween.tween_method(func(amount: float) -> void:
		_streams[i].visible = amount < 0.89
		var bottom := _glasses[i].position.y + _glasses[i].surface
		_streams[i].position.y = (0.245 + bottom) / 2.0
		_streams[i].scale.y = maxf(0.245 - bottom, 0.001)
		_glasses[i].fill(amount, Color(String(KINDS[i][1])), 0.006 + 0.016 * amount), 0.02, 0.9, 2.2)
	tween.tween_callback(func() -> void: speaker.queue_free())
	tween.tween_property(_grips[i], "rotation:x", 0.0, 0.2)
	await tween.finished
	filled[i] = 0.9
	_busy[i] = false
	_show()


func _show() -> void:
	for i: int in 2:
		_glasses[i].fill(float(filled[i]), Color(String(KINDS[i][1])), 0.02 if float(filled[i]) > 0.0 else 0.0)
		_handles[i].prompt = ("Take the " if float(filled[i]) > 0.5 else "Pull a ") + String(KINDS[i][0]).to_lower()
		_streams[i].hide()


func capture() -> Variant:
	return filled


func restore(state: Variant) -> void:
	filled = [float((state as Array)[0]), float((state as Array)[1])]
	_show()
