class_name LullCellarTasting
extends Prop
## The tasting table in the vault. A bottle brought here is opened and poured, and the
## glass can be tasted sitting or standing.

const GLASSES: Array[Vector3] = [Vector3(0.2, 0.75, 0.16), Vector3(-0.22, 0.75, -0.14)]
const BOTTLE := Vector3(0.0, 0.75, -0.2)

var open_wine := -1
var level := 0

var _bottle: Node3D
var _drink: MeshInstance3D
var _glass: Interactable
var _place: Interactable


func _ready() -> void:
	remember()
	for at: Vector3 in GLASSES:
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.003), Vector2(0.005, 0.008), Vector2(0.0042, 0.08), Vector2(0.02, 0.09), Vector2(0.038, 0.12), Vector2(0.038, 0.145), Vector2(0.032, 0.175)]), Blocks.material("#d8e6e6 r0.04 a0.28"), 18), at)
	_drink = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.004), Vector2(0.0355, 0.031), Vector2(0, 0.0312)]), Blocks.material("#5a1420 r0.08"), 18), GLASSES[0] + Vector3(0, 0.0905, 0))
	_glass = handle("", Vector3(0.12, 0.2, 0.12), GLASSES[0] + Vector3(0, 0.1, 0), func(_by: Player) -> void: taste())
	_place = handle("", Vector3(0.26, 0.3, 0.24), BOTTLE + Vector3(0, 0.15, 0), _use_place)
	_show()


func _use_place(player: Player) -> void:
	var item := Hands.of(player).item
	if open_wine < 0:
		if item == null or not String(item.id).begins_with(String(LullCellarWine.ID)):
			Captions.say(self, "A corkscrew and two clean glasses. It wants a bottle from the racks.")
			return
		open_wine = int(item.data.wine)
		Hands.of(player).discard()
		sound("jazz_cellar_cork", BOTTLE, -6.0)
		pour()
	elif level == 0:
		pour()
	else:
		open_wine = -1
		level = 0
		sound("hotel_clink", BOTTLE, -12.0, 0.8)
	_show()


func pour() -> void:
	level = 3
	sound("hotel_pour", GLASSES[0], -9.0)
	_show()


func taste() -> void:
	if open_wine < 0 or level == 0:
		Captions.say(self, "An empty glass, polished by somebody who cared.")
		return
	level -= 1
	sound("bowling_bar_sip", GLASSES[0], -9.0)
	Captions.say(self, String(LullCellarWine.all()[open_wine].taste), 6.0)
	_show()


func _show() -> void:
	if _bottle != null:
		_bottle.queue_free()
		_bottle = null
	if open_wine >= 0:
		_bottle = pivot(BOTTLE)
		LullCellarWine.build(_bottle, open_wine)
		Blocks.light_from_probes(_bottle)
	_drink.visible = open_wine >= 0 and level > 0
	_drink.scale = Vector3.ONE * (0.55 + 0.15 * level)
	if open_wine >= 0:
		_drink.material_override = Blocks.material(String(LullCellarWine.all()[open_wine].wine) + " r0.08")
	_glass.prompt = "Taste the wine" if level > 0 else "Look at the glass"
	_place.prompt = "Open a bottle" if open_wine < 0 else "Pour another" if level == 0 else "Clear the bottle away"


func capture() -> Variant:
	return [open_wine, level]


func restore(state: Variant) -> void:
	open_wine = clampi(int((state as Array)[0]), -1, LullCellarWine.all().size() - 1)
	level = int((state as Array)[1])
	_show()
