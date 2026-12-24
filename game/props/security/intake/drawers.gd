extends Prop
## Drawers that slide. Each has a line about what is in it.

@export var count := 4
## Of one drawer's front.
@export var wide := 0.43
@export var tall := 0.3
@export var deep := 0.5
@export var front := 0.3
@export var bottom := 0.06
@export var gap := 0.012
@export var material := "#5f7d70 r0.45 m0.2"
## Separated by "|".
@export var labels := ""
@export var lines := ""
@export var noise := "drawer"

var open_ones: Array = []

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var names := labels.split("|")
	for i: int in count:
		var y := bottom + (count - 1 - i + 0.5) * (tall + gap)
		var drawer := pivot(Vector3(0, y, front))
		var made := Office80Weld.new()
		made.box(Vector3(wide, tall, 0.018), Vector3.ZERO, material, Vector3.ZERO, 0.004)
		made.box(Vector3(0.11, 0.014, 0.02), Vector3(0, -tall * 0.12, 0.018), "chrome", Vector3.ZERO, 0.004)
		var walls := tall * 0.7
		made.box(Vector3(wide - 0.04, 0.006, deep - 0.03), Vector3(0, -walls / 2.0, -deep / 2.0), "#39423e r0.6")
		for x: float in [-1.0, 1.0]:
			made.box(Vector3(0.006, walls, deep - 0.03), Vector3(x * (wide / 2.0 - 0.02), 0, -deep / 2.0), "#39423e r0.6")
		for sheet: int in 6: # Papers and folders, standing.
			made.box(Vector3(wide - 0.07, walls * (0.8 + 0.05 * (sheet % 3)), 0.012), Vector3(0, -0.01, -0.07 - sheet * (deep - 0.14) / 6.0), ["#d8c79c r0.8", "#e6dfc8 r0.8", "#b9a878 r0.8"][sheet % 3], Vector3(-7, 0, 0))
		part(made.done(), Vector3.ZERO, drawer)
		if i < names.size() and not names[i].is_empty():
			box(Vector3(0.12, 0.04, 0.002), Vector3(0, tall * 0.22, 0.01), "#ded6bd r0.6", drawer)
			words(names[i], minf(0.024, 0.2 / names[i].length()), Vector3(0, tall * 0.22, 0.012), Color("23282a"), "typed", drawer).visibility_range_end = 6.0
		var use := handle("", Vector3(wide, tall, 0.05), Vector3.ZERO, _slide.bind(i), drawer)
		use.name = "Drawer%d" % (i + 1)
		_drawers.append(drawer)
		_handles.append(use)
		open_ones.append(false)
	_show(true)


func capture() -> Variant:
	return open_ones


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), count):
		open_ones[i] = bool(state[i])
	_show(true)


func _slide(_player: Player, which: int) -> void:
	open_ones[which] = not open_ones[which]
	sound(noise + ("_open" if open_ones[which] else "_close"), _drawers[which].position, -8.0)
	var all := lines.split("|")
	if open_ones[which] and which < all.size() and not all[which].is_empty():
		Captions.say(self, all[which])
	_show()


func _show(instant := false) -> void:
	for i: int in count:
		var out := front + (deep * 0.72 if open_ones[i] else 0.0)
		_handles[i].prompt = "Close the drawer" if open_ones[i] else "Open the drawer"
		if instant:
			_drawers[i].position.z = out
		else:
			create_tween().tween_property(_drawers[i], "position:z", out, 0.35).set_trans(Tween.TRANS_SINE)
