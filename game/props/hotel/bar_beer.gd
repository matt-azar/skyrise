extends Prop
## Two beer taps. Pull one and a glass fills by itself, foam and all.

const BEERS: Array[Dictionary] = [
	{"name": "Harbor Pale", "color": "#d89a2c", "line": "Cold and plain. It asks nothing of you."},
	{"name": "Night Watch Stout", "color": "#23120b", "line": "Bread, smoke and somewhere to be in the morning."},
]
const SECONDS := 3.4

var _glasses: Array[HotelGlass] = [null, null]
var _full: Array[bool] = [false, false]
var _handles: Array[Interactable] = []
var _pouring: AudioStreamPlayer3D


func _ready() -> void:
	for i: int in 2:
		var x := -0.13 + i * 0.26
		var lever := pivot(Vector3(x, 0.21, 0.085))
		lathe([Vector2(0.006, 0), Vector2(0.007, 0.03), Vector2(0.018, 0.05), Vector2(0.02, 0.15), Vector2(0.012, 0.17), Vector2(0, 0.172)], Vector3.ZERO, "#1d1a16 r0.3" if i == 1 else "#7a1620 r0.3", lever)
		words(String(BEERS[i].name).replace(" ", "\n"), 0.0125, Vector3(0, 0.1, 0.0205), Color("f0cf8a"), "deco", lever)
		_handles.append(handle("Pull a " + String(BEERS[i].name), Vector3(0.12, 0.38, 0.12), Vector3(x, 0.2, 0.11), _on_used.bind(i, lever)))
	_pouring = loop("loop_water_tap", Vector3(0, 0.12, 0.1), -18.0, 9.0)
	_pouring.pitch_scale = 1.25
	Blocks.light_from_probes(self)


func _on_used(player: Player, i: int, lever: Node3D) -> void:
	if _full[i]:
		var glass := _glasses[i]
		_glasses[i] = null
		_full[i] = false
		_handles[i].prompt = "Pull a " + String(BEERS[i].name)
		remove_child(glass)
		glass.transform = Transform3D.IDENTITY
		HotelGlass.hand_over(player, glass, BEERS[i].name, BEERS[i].line, Color(String(BEERS[i].color)), 0.35)
		return
	if _glasses[i] != null:
		return
	var fresh := HotelGlass.new("beer")
	_glasses[i] = fresh
	add_child(fresh)
	fresh.position = Vector3(-0.13 + i * 0.26, 0.026, 0.11)
	sound("hotel_clink", fresh.position, -16.0, 0.8)
	_handles[i].enabled = false
	_pouring.play()
	var tween := create_tween()
	tween.tween_property(lever, "rotation:x", 0.6, 0.25)
	tween.parallel().tween_method(func(amount: float) -> void:
		fresh.fill(amount * 0.86, Color(String(BEERS[i].color)), 0.004 + 0.018 * amount), 0.0, 1.0, SECONDS)
	tween.tween_property(lever, "rotation:x", 0.0, 0.2)
	tween.tween_callback(func() -> void:
		_pouring.stop()
		_full[i] = true
		_handles[i].enabled = true
		_handles[i].prompt = "Take the beer")
