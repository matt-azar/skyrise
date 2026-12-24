extends Prop
## Supper for seven: a covered tray, a mug and a card at each place, and Mr. Lamb's birthday cake.
## The table is in the data.

const FOOD := preload("res://game/props/moon/living_food.gd")
const TOP := 0.735
## Where each sits, as x, z and the way the tray is turned.
const PLACES: Array[Array] = [[1.02, 0.0, 90.0], [0.62, -0.5, 180.0], [-0.12, -0.56, 180.0], [-0.86, -0.46, 180.0], [0.62, 0.5, 0.0], [-0.12, 0.56, 0.0], [-0.86, 0.46, 0.0]]
const WHO: Array[int] = [0, 1, 2, 3, 4, 6, 5] # In MoonLivingKit.CREW.
const MUGS: Array[String] = [
	"Commander Brandywine's. Black, and still warm.",
	"Dr. Calloway's. There's a little grit at the bottom.",
	"Mr. Pokorny's. You could solder with it.",
	"Miss Sorrell's. It isn't coffee.",
	"Dr. Achterberg's. Peppermint. For the nerves.",
	"Mr. Lamb's. Four sugars, at least.",
	"Still warm. Just how you like it.",
]
const SUPPERS: Array[String] = [
	"Meat loaf, cut into squares.", "Meat loaf. She has scratched a cross section on it.", "Meat loaf. The peas are held down with a net.",
	"Meat loaf, with a face.", "Meat loaf, and twice the lettuce.", "Meat loaf, and a second meat loaf.", "Meat loaf. The first bite is a good one.",
]
const CAKE := Vector3(-0.1, TOP, 0.0)

var eaten: Array[int] = []
var slices := 8
var lit := true

var _lids: Array[Node3D] = []
var _plates: Array[Node3D] = []
var _wedges: Array[MeshInstance3D] = []
var _uses: Array[Interactable] = []
var _open: Array[bool] = []
var _flames: MeshInstance3D
var _candles: Interactable
var _cut: Interactable


func _ready() -> void:
	remember()
	for i: int in PLACES.size():
		_make_place(i)
	_make_cake()
	_show()


func capture() -> Variant:
	return {"eaten": eaten, "slices": slices, "lit": lit}


func restore(state: Variant) -> void:
	eaten.assign((state.get("eaten", []) as Array).map(func(which: Variant) -> int: return int(which)))
	slices = clampi(int(state.get("slices", 8)), 0, 8)
	lit = bool(state.get("lit", true))
	_show()


func _make_place(i: int) -> void:
	var who := WHO[i]
	var place := pivot(Vector3(PLACES[i][0], TOP, PLACES[i][1]))
	place.rotation.y = deg_to_rad(float(PLACES[i][2]))
	rounded(Vector3(0.38, 0.014, 0.27), 0.006, Vector3(0, 0.007, 0), "#c89a34 r0.55" if i % 2 == 0 else "#6f7a3a r0.55", place)
	rounded(Vector3(0.022, 0.005, 0.15), 0.002, Vector3(-0.155, 0.017, 0), "#b4b9bb r0.22 m0.85", place)
	rounded(Vector3(0.014, 0.005, 0.16), 0.002, Vector3(0.135, 0.017, 0), "#b4b9bb r0.22 m0.85", place)
	rounded(Vector3(0.026, 0.005, 0.045), 0.002, Vector3(0.135, 0.017, -0.075), "#b4b9bb r0.22 m0.85", place)
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.105, 0.012), Vector2(0.103, 0.015), Vector2(0.068, 0.006), Vector2(0, 0.005)], Vector3(-0.01, 0.014, 0.01), "#e9ebe5 r0.4", place)
	# The name, folded to stand up and facing whoever sits here.
	box(Vector3(0.13, 0.036, 0.002), Vector3(-0.02, 0.031, -0.122), "#f2ead2 r0.8", place).rotation.x = -0.35
	words(MoonLivingKit.CREW[who], 0.02 if who != 4 else 0.0175, Vector3(-0.02, 0.0315, -0.1205), Color("23282a"), "sign", place).rotation.x = -0.35
	MoonLivingKit.Squash.parts(place)
	var plate := pivot(Vector3(-0.01, 0.022, 0.01), place)
	rounded(Vector3(0.075, 0.026, 0.055), 0.008, Vector3(-0.02, 0.013, 0.02), "#7a4a30 r0.7", plate)
	rounded(Vector3(0.06, 0.004, 0.045), 0.002, Vector3(-0.02, 0.028, 0.02), "#a5371f r0.3", plate)
	for pea: int in 11:
		ball(0.0065, Vector3(0.035 + 0.02 * sin(pea * 2.4) * (pea % 3) * 0.5, 0.007, 0.02 + 0.02 * cos(pea * 2.4) * (pea % 3) * 0.5), "#6f9a34 r0.5", plate)
	rounded(Vector3(0.05, 0.02, 0.04), 0.009, Vector3(0.005, 0.01, -0.045), "#ece2c4 r0.7", plate)
	MoonLivingKit.Squash.parts(plate)
	_plates.append(plate)
	var lid := pivot(Vector3(-0.01, 0.026, 0.01), place)
	lathe([Vector2(0.1, 0), Vector2(0.101, 0.004), Vector2(0.092, 0.035), Vector2(0.06, 0.058), Vector2(0.012, 0.066), Vector2(0, 0.066)], Vector3.ZERO, "#c9cdd0 r0.2 m0.9", lid)
	ball(0.012, Vector3(0, 0.074, 0), "#d2571e r0.4", lid)
	_lids.append(lid)
	_open.append(false)
	var use := handle("Lift the lid", Vector3(0.24, 0.1, 0.22), Vector3(-0.01, 0.06, 0.01), func(_player: Player) -> void: _on_tray(i), place)
	_uses.append(use)
	var cup := pivot(Vector3(0.24, 0.0, -0.05), place)
	MoonLivingKit.mug(self, cup, "#e9ebe5 r0.35")
	lathe([Vector2(0.034, 0.0), Vector2(0.02, 0.003), Vector2(0, 0.004)], Vector3(0, 0.068, 0), "#3a2416 r0.12", cup)
	var stripe := cylinder(0.0398, 0.012, Vector3(0, 0.05, 0), "#d2571e r0.4", cup)
	stripe.position.y = 0.03
	MoonLivingKit.Squash.parts(cup)
	handle("Try %s mug" % ("Ivy's" if who == 6 else ["the commander's", "Dr. Calloway's", "Mr. Pokorny's", "Miss Sorrell's", "Dr. Achterberg's", "Mr. Lamb's"][who]), Vector3(0.12, 0.1, 0.1), Vector3(0.01, 0.045, 0), func(_player: Player) -> void:
		sound("moon_living_sip", place.position, -7.0)
		Captions.say(self, MUGS[who])
		var tip := create_tween()
		tip.tween_property(cup, "position:y", 0.12, 0.35).set_trans(Tween.TRANS_SINE)
		tip.tween_property(cup, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN), cup)


func _on_tray(i: int) -> void:
	if not _open[i]:
		_open[i] = true
		sound("clink", (_lids[i].get_parent() as Node3D).position, -12.0, 0.8)
		# Lifted a little too hard, it goes up, thinks about it, and comes down beside the plate.
		var up := create_tween()
		up.tween_property(_lids[i], "position", Vector3(-0.08, 0.24, -0.08), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		up.tween_property(_lids[i], "position", Vector3(-0.2, 0.0, -0.14), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		up.tween_callback(func() -> void: sound("clink", (_lids[i].get_parent() as Node3D).position, -8.0, 0.75))
		_uses[i].prompt = "Put the lid back" if i in eaten else "Eat"
	elif i not in eaten:
		eaten.append(i)
		sound("bite", (_lids[i].get_parent() as Node3D).position, -5.0)
		Captions.say(self, SUPPERS[WHO[i]])
		_plates[i].hide()
		_uses[i].prompt = "Put the lid back"
		MoonBase.enter(self, "supper")
	else:
		_open[i] = false
		create_tween().tween_property(_lids[i], "position", Vector3(-0.01, 0.026, 0.01), 0.5).set_trans(Tween.TRANS_SINE)
		_uses[i].prompt = "Lift the lid"


# The cake

func _make_cake() -> void:
	lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.03, 0.02), Vector2(0.028, 0.05), Vector2(0.17, 0.06), Vector2(0.172, 0.068), Vector2(0, 0.068)], CAKE, "#e9ebe5 r0.35")
	for i: int in 8:
		var slice := part(MoonLivingKit.wedge(0.14, 0.085, TAU / 8.0, "#5a3420"), CAKE + Vector3(0, 0.068, 0))
		slice.rotation.y = i * TAU / 8.0
		_wedges.append(slice)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var candle := pivot(CAKE + Vector3(0, 0.153, 0))
	for i: int in 7:
		var at := Vector3(sin(i * TAU / 7.0), 0, cos(i * TAU / 7.0)) * 0.085
		cylinder(0.0045, 0.05, at + Vector3(0, 0.02, 0), "#e9ebe5 r0.5" if i % 2 == 0 else "#d2571e r0.5", candle)
		tool.append_from(Shapes.sphere(Vector3(0.013, 0.015, 0.013), null, 8), 0, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.055, 0)))
	MoonLivingKit.Squash.parts(candle)
	tool.set_material(Blocks.material("#ffc070 g3")) # Round, as flames are where the hot air is in no hurry.
	_flames = part(tool.commit(), Vector3.ZERO, candle)
	_candles = handle("Blow out the candles", Vector3(0.26, 0.09, 0.26), Vector3(0, 0.045, 0), func(_player: Player) -> void:
		lit = not lit
		sound("moon_living_blow" if not lit else "click", CAKE, -6.0)
		if not lit:
			Captions.say(self, "Happy birthday, Mr. Lamb. The bulbs go out one after another.")
		_show(), candle)
	_cut = handle("Cut a slice", Vector3(0.3, 0.1, 0.3), CAKE + Vector3(0, 0.1, 0), func(player: Player) -> void:
		if slices <= 0:
			return
		slices -= 1
		sound("moon_living_squish", CAKE, -10.0, 1.3)
		var lines: Array[String] = ["Chocolate. It crumbles, and the crumbs take their time."]
		Hands.of(player).take(FOOD.new("cake", FOOD.Kind.CAKE, "Birthday cake", "#5a3420", lines))
		_show())


func _show() -> void:
	for i: int in PLACES.size():
		_plates[i].visible = i not in eaten
	for i: int in 8:
		_wedges[i].visible = i < slices
	_flames.visible = lit
	(_flames.get_parent() as Node3D).visible = slices == 8
	MoonLivingKit.allow(_candles, slices == 8)
	_candles.prompt = "Blow out the candles" if lit else "Light the candles"
	MoonLivingKit.allow(_cut, slices > 0)
