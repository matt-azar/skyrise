class_name CasinoPoolMixer
extends Prop
## Where the Porthole's drinks are made. Take a mug, pour three things, blend them and carry the
## drink off. The menu on the bar has four recipes. Anything else gets a name of its own.
## Whoever makes the drinks stands at +Z.

const MUGS: Array[String] = ["coconut", "idol", "shell"]
const BOTTLES: Array[Array] = [["White rum", "#d8e6e0"], ["Dark rum", "#5a2c14"], ["Pineapple", "#e6c04a"], ["Coconut cream", "#f4efe2"], ["Lime", "#8fbf4a"], ["Blue curaçao", "#2a7fd0"]]
const RECIPES: Dictionary[String, Dictionary] = {
	"Tail Wind": {"mug": "coconut", "parts": ["White rum", "Pineapple", "Coconut cream"], "line": "Sweet, cold and gone. It goes where you're going, faster."},
	"Drowned Comet": {"mug": "shell", "parts": ["White rum", "Lime", "Blue curaçao"], "line": "Blue all the way down. There is a light at the bottom."},
	"Marlowe's Regret": {"mug": "idol", "parts": ["Dark rum", "Lime", "Pineapple"], "line": "Strong, then sour, then you'd do it again."},
	"The Usual": {"mug": "coconut", "parts": ["Pineapple", "Coconut cream", "Lime"], "line": "No rum in it. Ivy liked to keep count."},
}
const FULL := 3

var mug := ""
var parts: Array[String] = []
var blended := false
var made: Array[String] = [] ## Recipes got right, for the save.

var _glass: Node3D
var _drink: MeshInstance3D
var _blender: Node3D
var _mix: MeshInstance3D
var _bottles: Array[Node3D] = []
var _take: Interactable
var _pouring := false


func _ready() -> void:
	for i: int in 3:
		var x := -0.98 + i * 0.2
		_build_mug(MUGS[i], pivot(Vector3(x, 0.02, 0.0)))
		handle("Take a %s mug" % ["coconut", "grinning", "shell"][i], Vector3(0.17, 0.24, 0.2), Vector3(x, 0.13, 0.0), func(_player: Player) -> void: choose(MUGS[i]))
	for i: int in BOTTLES.size():
		var x := -0.36 + i * 0.125
		var bottle := pivot(Vector3(x, 0.0, -0.24))
		var paint := "%s r0.15" % BOTTLES[i][1]
		lathe([Vector2(0.034, 0), Vector2(0.038, 0.01), Vector2(0.038, 0.14), Vector2(0.014, 0.19), Vector2(0.013, 0.24), Vector2(0, 0.24)] as Array[Vector2], Vector3.ZERO, paint, bottle)
		cylinder(0.0155, 0.02, Vector3(0, 0.245, 0), "pent_brass", bottle)
		cylinder(0.0388, 0.06, Vector3(0, 0.075, 0), "#ecdcb6 r0.7", bottle)
		words(String(BOTTLES[i][0]).to_upper().replace(" ", "\n"), 0.0125, Vector3(0, 0.075, 0.0395), Color("7c1e26"), "sign", bottle)
		_bottles.append(bottle)
		handle("Pour " + String(BOTTLES[i][0]).to_lower(), Vector3(0.115, 0.28, 0.12), Vector3(x, 0.14, -0.24), func(_player: Player) -> void: pour(i))
	_blender = pivot(Vector3(0.46, 0.03, 0.02))
	lathe([Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0.06, 0.1), Vector2(0.05, 0.12), Vector2(0, 0.12)] as Array[Vector2], Vector3.ZERO, "chrome", _blender)
	lathe([Vector2(0.045, 0), Vector2(0.075, 0.2), Vector2(0.072, 0.2), Vector2(0.042, 0.005)] as Array[Vector2], Vector3(0, 0.12, 0), "#cfe8e8 r0.05 a0.3", _blender)
	cylinder(0.076, 0.02, Vector3(0, 0.33, 0), "#17130f r0.4", _blender)
	_mix = lathe([Vector2(0.041, 0), Vector2(0.062, 0.12), Vector2(0, 0.12)] as Array[Vector2], Vector3(0, 0.126, 0), "#ffffff r0.4", _blender)
	_mix.hide()
	handle("Blend it", Vector3(0.2, 0.36, 0.2), Vector3(0.46, 0.18, 0.02), func(_player: Player) -> void: blend())
	_glass = pivot(Vector3(0.0, 0.012, 0.03))
	_take = handle("Take the drink", Vector3(0.2, 0.26, 0.2), Vector3(0, 0.13, 0.04), _on_take)
	_take.enabled = false
	_take.collision_layer = 0
	Blocks.light_from_probes(self)
	remember()
	CasinoPoolWet.only_near(self, 7.0)


## A mug with its origin under it. Used for the shelf, the mat and the drink in hand.
func _build_mug(kind: String, parent: Node3D) -> void:
	match kind:
		"coconut":
			lathe([Vector2(0.03, 0), Vector2(0.055, 0.02), Vector2(0.066, 0.065), Vector2(0.058, 0.105), Vector2(0.054, 0.105), Vector2(0.06, 0.065), Vector2(0.0, 0.03)] as Array[Vector2], Vector3.ZERO, "#5c3a22 r0.95", parent)
			lathe([Vector2(0.0545, 0.1), Vector2(0.0585, 0.1), Vector2(0.0585, 0.107), Vector2(0.0545, 0.107)] as Array[Vector2], Vector3.ZERO, "#f2ead6 r0.7", parent)
		"idol":
			lathe([Vector2(0.04, 0), Vector2(0.045, 0.01), Vector2(0.045, 0.14), Vector2(0.04, 0.145), Vector2(0.038, 0.14), Vector2(0.038, 0.03), Vector2(0, 0.03)] as Array[Vector2], Vector3.ZERO, "#2a7a5a r0.3", parent)
			for side: float in [-1.0, 1.0]:
				ball(0.013, Vector3(side * 0.018, 0.1, 0.04), "#ecdcb6 r0.4", parent)
				ball(0.006, Vector3(side * 0.018, 0.1, 0.051), "#17130f r0.4", parent)
			rounded(Vector3(0.05, 0.026, 0.014), 0.005, Vector3(0, 0.05, 0.043), "#17130f r0.5", parent)
			for i: int in 4:
				box(Vector3(0.009, 0.02, 0.004), Vector3(-0.0165 + i * 0.011, 0.05, 0.051), "#ecdcb6 r0.5", parent)
			rounded(Vector3(0.016, 0.034, 0.018), 0.005, Vector3(0, 0.08, 0.046), "#23694d r0.3", parent)
		"shell":
			lathe([Vector2(0.026, 0), Vector2(0.03, 0.006), Vector2(0.01, 0.02), Vector2(0.012, 0.03), Vector2(0.06, 0.075), Vector2(0.07, 0.11), Vector2(0.066, 0.11), Vector2(0.055, 0.075), Vector2(0, 0.035)] as Array[Vector2], Vector3.ZERO, "#f0b8a4 r0.25", parent)
			for i: int in 9:
				var a := TAU * i / 9.0
				ball(0.011, Vector3(cos(a) * 0.068, 0.11, sin(a) * 0.068), "#f8dccb r0.3", parent)


func choose(kind: String) -> void:
	if _pouring:
		return
	_empty()
	mug = kind
	_build_mug(kind, _glass)
	sound("casino_pool_mug", _glass.position, -10.0)
	Blocks.light_from_probes(_glass)
	Captions.say(self, "Now three pours, in any order.", 2.5)


func pour(i: int) -> void:
	if _pouring:
		return
	if mug.is_empty():
		Captions.say(self, "A mug first, or it's just a wet bar.", 2.5)
		return
	if blended or parts.size() >= FULL:
		Captions.say(self, "It's full. " + ("Take it." if blended else "Blend it."), 2.5)
		return
	_pouring = true
	parts.append(BOTTLES[i][0])
	var bottle := _bottles[i]
	var home := bottle.position
	sound("hotel_pour", _glass.position, -8.0, 1.1)
	var tween := create_tween()
	tween.tween_property(bottle, "position", _glass.position + Vector3(0.16, 0.2, 0.0), 0.28).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(bottle, "rotation:z", 2.0, 0.3)
	tween.tween_interval(0.4)
	tween.tween_callback(_show_drink)
	tween.tween_property(bottle, "position", home, 0.3).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(bottle, "rotation:z", 0.0, 0.25)
	tween.tween_callback(func() -> void:
		_pouring = false
		if parts.size() == FULL:
			Captions.say(self, "Three in. Now the blender.", 2.5))


func color() -> Color:
	var sum := Color(0, 0, 0)
	for name_of: String in parts:
		for bottle: Array in BOTTLES:
			if bottle[0] == name_of:
				sum += Color(String(bottle[1]))
	return Color(sum.r / parts.size(), sum.g / parts.size(), sum.b / parts.size()) if not parts.is_empty() else Color.WHITE


func _show_drink() -> void:
	if _drink != null:
		_drink.queue_free()
	var high := {"coconut": 0.09, "idol": 0.135, "shell": 0.098}[mug] as float
	var wide := {"coconut": 0.056, "idol": 0.0375, "shell": 0.062}[mug] as float
	_drink = cylinder(wide, 0.004, Vector3(0, lerpf(high * 0.6, high, parts.size() / float(FULL)), 0), "#%s r0.2" % color().to_html(false), _glass)


func blend() -> void:
	if _pouring or blended:
		return
	if parts.is_empty():
		Captions.say(self, "It blends air very well.", 2.5)
		sound("casino_pool_blender", _blender.position, -10.0, 1.3)
		return
	_pouring = true
	_glass.hide()
	_mix.material_override = Blocks.material("#%s r0.4" % color().to_html(false))
	_mix.show()
	sound("casino_pool_blender", _blender.position, -4.0)
	var tween := create_tween()
	tween.tween_method(func(share: float) -> void:
		_blender.position.x = 0.46 + sin(share * 90.0) * 0.003, 0.0, 1.0, 1.7)
	tween.tween_callback(func() -> void:
		_mix.hide()
		_glass.show()
		_garnish(_glass)
		_pouring = false
		blended = true
		_take.enabled = true
		_take.collision_layer = Interactable.LAYER
		_take.prompt = "Take the " + title())


## The recipe this follows, or a name for what it is.
func title() -> String:
	var sorted_parts := parts.duplicate()
	sorted_parts.sort()
	for id: String in RECIPES:
		var wanted: Array = (RECIPES[id].parts as Array).duplicate()
		wanted.sort()
		if RECIPES[id].mug == mug and sorted_parts == wanted:
			return id
	return "Shipwreck" if parts.count("White rum") + parts.count("Dark rum") >= 2 else "House Mistake"


func _garnish(parent: Node3D) -> void:
	var stick := pivot(Vector3(0.035, 0.08, 0), parent)
	stick.rotation.z = -0.35
	cylinder(0.0015, 0.12, Vector3(0, 0.06, 0), "#c79a52 r0.8", stick)
	lathe([Vector2(0.04, 0), Vector2(0.0, 0.02)] as Array[Vector2], Vector3(0, 0.1, 0), "#c8452f r0.8", stick)
	tube([Vector3(-0.02, 0.03, 0.01), Vector3(-0.035, 0.16, 0.0), Vector3(-0.055, 0.18, 0.0)] as Array[Vector3], 0.003, "#ecdcb6 r0.5", parent)
	ball(0.011, Vector3(0.0, 0.112, 0.03), "#c22f2a r0.2", parent)


func _on_take(player: Player) -> void:
	if not blended:
		return
	var called := title()
	var line := String(RECIPES[called].line) if RECIPES.has(called) else "Somebody will ask for the recipe. Say no."
	var held := Held.new(StringName("casino_pool_drink:" + called), called, Vector3(0.14, 0.16, 0.14))
	held.verb = "Sip"
	held.data = {"sips": 4}
	for child: Node in _glass.get_children():
		_glass.remove_child(child)
		held.add_child(child)
	_drink = null
	held.on_use = func(by: Player) -> void:
		var left := int(held.data.sips) - 1
		held.data.sips = left
		Sounds.play(by.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -8.0)
		if left == 3:
			Captions.say(by, line, 4.0)
		elif left <= 0:
			held.verb = ""
			held.on_use = Callable()
			held.title = "Empty mug"
			Captions.say(by, "Gone, but for the umbrella.", 2.5)
			Hands.of(by).describe()
	Hands.of(player).take(held)
	if RECIPES.has(called) and not made.has(called):
		made.append(called)
		if made.size() == RECIPES.size():
			Casino.pay(self, 50)
			Captions.say(self, "Four out of four on the menu. The till opens by itself.  +50", 5.0)
	_empty()


func _empty() -> void:
	for child: Node in _glass.get_children():
		_glass.remove_child(child)
		child.queue_free()
	_drink = null
	mug = ""
	parts.clear()
	blended = false
	_take.enabled = false
	_take.collision_layer = 0


func capture() -> Dictionary:
	return {"made": made}


func restore(state: Dictionary) -> void:
	made.assign(state.get("made", []))
