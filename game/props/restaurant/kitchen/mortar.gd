extends Prop
## A marble mortar as big as a font. A few good turns of the pestle make a paste of what
## is in it, and then somebody puts in more.

const BOTTOM := Vector3(0, 0.67, 0)
const FILLS: Array[Array] = [["Garlic and salt", "#efe6cf r0.7", "#e9dfbf r0.5", "Garlic, and it knows it."], ["Basil", "#3f7a2c r0.7", "#5d9238 r0.4", "Green right through. It smells of a garden after a quarrel."], ["Peppercorns", "#2a221c r0.8", "#6a5f52 r0.95", "Fine as soot. Do not lean over it."], ["Almonds", "#c99a64 r0.6", "#ead9b6 r0.7", "Sweet dust. Bettine will come for it."]]
const STROKES := 5

var fill := 0
var pounded := 0

var _pestle: Node3D
var _bits: Array[MeshInstance3D] = []
var _paste: MeshInstance3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	_pestle = pivot(BOTTOM + Vector3(0, 0.02, 0))
	_pestle.rotation = Vector3(0.1, 0, -0.42)
	part(RestKitchen.turned([0, 0, 0.035, 0.006, 0.046, 0.03, 0.04, 0.07, 0.022, 0.12, 0.02, 0.3, 0.028, 0.34, 0.026, 0.37, 0, 0.38], "#e9e5dc r0.2", 18), Vector3.ZERO, _pestle)
	for i: int in 16:
		_bits.append(part(RestKitchen.orb(Vector3(0.022, 0.016, 0.02), RestKitchen.CHINA, 7), BOTTOM + Vector3(cos(i * 2.4) * 0.02 * sqrt(float(i)), 0.008 + 0.0035 * sqrt(float(i)), sin(i * 2.4) * 0.02 * sqrt(float(i)))))
	_paste = part(RestKitchen.turned([0.1, 0.03, 0.06, 0.02, 0, 0.026], RestKitchen.CHINA, 16), BOTTOM)
	_handle = handle("", Vector3(0.52, 0.5, 0.52), Vector3(0, 0.95, 0), func(_player: Player) -> void: _pound())
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return {"fill": fill, "pounded": pounded}


func restore(state: Variant) -> void:
	fill = int((state as Dictionary).get("fill", 0)) % FILLS.size()
	pounded = int((state as Dictionary).get("pounded", 0))
	_show()


func _show() -> void:
	var what := FILLS[fill]
	var done := clampf(pounded / float(STROKES), 0.0, 1.0)
	for i: int in _bits.size():
		_bits[i].visible = i >= done * _bits.size()
		_bits[i].material_override = Blocks.material(what[1])
	_paste.visible = pounded > 0
	_paste.scale = Vector3(0.4 + 0.6 * done, 1, 0.4 + 0.6 * done)
	_paste.material_override = Blocks.material(what[2])
	_handle.prompt = "Pound the %s" % String(what[0]).to_lower() if pounded < STROKES else "Smell it"


func _pound() -> void:
	if _tween != null and _tween.is_running():
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	if pounded >= STROKES:
		Captions.say(self, FILLS[fill][3])
		_tween.tween_interval(1.5)
		_tween.tween_callback(func() -> void:
			fill = (fill + 1) % FILLS.size()
			pounded = 0
			sound("splat", BOTTOM, -20.0, 1.4)
			_show())
		return
	for i: int in 3:
		_tween.tween_property(_pestle, "position:y", BOTTOM.y + 0.13, 0.16)
		_tween.parallel().tween_property(_pestle, "rotation", Vector3(0.12 * cos(i * 2.1), 0, 0.12 * sin(i * 2.1)), 0.16)
		_tween.tween_property(_pestle, "position:y", BOTTOM.y + 0.015, 0.08)
		_tween.tween_callback(func() -> void: sound("restaurant_kitchen_pestle", BOTTOM, -6.0, randf_range(0.92, 1.08)))
	_tween.tween_callback(func() -> void:
		pounded += 1
		_show())
	_tween.tween_property(_pestle, "rotation", Vector3(0.1, 0, -0.42), 0.2)
