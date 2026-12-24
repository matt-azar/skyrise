class_name HauntedTasting
extends HauntedProp
## Five glasses and a spittoon. Sip what is poured, or bring a bottle from the
## racks and pour that.

const TOP := 0.76
const COUNT := 5

var poured: Array[int] = [0, 3, 5, 6, 8] # Which wine is in each glass.
var full: Array[bool] = [true, true, true, true, true]

var _wine: Array[MeshInstance3D] = []
var _glasses: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var angle := deg_to_rad(-62.0 + i * 31.0)
		var glass := pivot(Vector3(sin(angle) * 0.36, TOP, cos(angle) * 0.36))
		lathe([Vector2(0, 0), Vector2(0.034, 0.001), Vector2(0.034, 0.003), Vector2(0.004, 0.008), Vector2(0.0035, 0.075), Vector2(0.018, 0.085), Vector2(0.036, 0.11), Vector2(0.037, 0.135), Vector2(0.029, 0.17)], Vector3.ZERO, "#dfe8e8 r0.03 a0.22", glass)
		_wine.append(lathe([Vector2(0, 0.084), Vector2(0.016, 0.086), Vector2(0.034, 0.11), Vector2(0.0345, 0.126), Vector2(0, 0.126)], Vector3.ZERO, "#5a0f1c r0.08", glass))
		handle("Sip", Vector3(0.11, 0.2, 0.11), Vector3(0, 0.1, 0), _use.bind(i), glass)
		_glasses.append(glass)
	_show()


func _use(player: Player, i: int) -> void:
	var held := Hands.carried(self)
	if held != null and held.data.has("wine"):
		var wines: Array = HauntedLab.data().wines
		for k: int in wines.size():
			if wines[k].name == held.data.wine.name:
				poured[i] = k
		full[i] = true
		sound("haunted_lab_cork", _glasses[i].position, -10.0)
		sound("haunted_lab_glug", _glasses[i].position, -12.0, 1.3)
		Captions.say(self, "%s, poured." % held.data.wine.name)
		_show()
		Hands.of(player).discard() # Gone back to the rack by the time anybody looks.
		return
	var wine: Dictionary = HauntedLab.data().wines[poured[i]]
	if not full[i]:
		full[i] = true
		sound("haunted_lab_glug", _glasses[i].position, -14.0, 1.4)
		Captions.say(self, "You look away, and it is full again.")
		_show()
		return
	full[i] = false
	var sip := create_tween()
	var home := Vector3(_glasses[i].position.x, TOP, _glasses[i].position.z)
	sip.tween_property(_glasses[i], ^"position", home + Vector3(0, 0.3, 0.2), 0.35).set_trans(Tween.TRANS_SINE)
	sip.parallel().tween_property(_glasses[i], ^"rotation:x", 0.7, 0.35)
	sip.tween_callback(func() -> void:
		sound("greenhouse_sip", home, -8.0)
		_show())
	sip.tween_interval(0.5)
	sip.tween_property(_glasses[i], ^"position", home, 0.35).set_trans(Tween.TRANS_SINE)
	sip.parallel().tween_property(_glasses[i], ^"rotation:x", 0.0, 0.35)
	Captions.say(self, "%s, %d. %s" % [wine.name, int(wine.year), wine.taste], 6.0)
	fact("haunted_lab_wine")


func _show() -> void:
	for i: int in COUNT:
		var wine: Dictionary = HauntedLab.data().wines[poured[i]]
		_wine[i].visible = full[i]
		_wine[i].material_override = Blocks.paint("%s r0.06 g0.15" % wine.color)
		(_glasses[i].get_child(_glasses[i].get_child_count() - 1) as Interactable).prompt = "Sip the %s" % wine.name if full[i] else "Look at the empty glass"


func capture() -> Variant:
	return {"poured": Array(poured), "full": Array(full)}


func restore(state: Variant) -> void:
	for i: int in COUNT:
		poured[i] = int((state as Dictionary).poured[i])
		full[i] = bool((state as Dictionary).full[i])
	_show()
