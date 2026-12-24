class_name BreakMug
extends Held
## A mug that holds coffee or water. Taps fill anything with "water" in its data.

const TALL := 0.095
const SIPS := 6.0

var coffee := 0.0

var _drink: MeshInstance3D
var _seen_water := 0.0


func _init(words := "", color := "#e8dcc0") -> void:
	super(&"mug", "Mug", Vector3(0.1, TALL, 0.09))
	data = {"water": 0.0, "words": words, "color": color}
	add_child(shape(words, color))
	var top := CylinderMesh.new()
	top.top_radius = 0.034
	top.bottom_radius = 0.034
	top.height = 0.002
	_drink = MeshInstance3D.new()
	_drink.mesh = top
	add_child(_drink)
	on_use = _sip
	_show()


static func shape(words: String, color: String) -> Node3D:
	var node := Node3D.new()
	var paint := Blocks.material(color + " r0.25")
	var cup := MeshInstance3D.new()
	cup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0.001), Vector2(0.034, 0.001), Vector2(0.039, 0.008), Vector2(0.039, TALL),
			Vector2(0.036, TALL), Vector2(0.036, 0.01), Vector2(0, 0.01)]), paint)
	node.add_child(cup)
	var ear := MeshInstance3D.new()
	var path := PackedVector3Array()
	for i: int in 9:
		var angle := -PI / 2.0 + PI * i / 8.0
		path.append(Vector3(0.038 + cos(angle) * 0.024, 0.048 + sin(angle) * 0.027, 0))
	ear.mesh = Shapes.tube(path, 0.005, paint)
	node.add_child(ear)
	var label := Label3D.new()
	label.text = words
	label.font = Lettering.font("round")
	label.font_size = 48
	label.pixel_size = minf(0.0004, 0.06 / maxf(1.0, words.length() * 24.0))
	label.outline_size = 0
	label.modulate = Color("3a2018") if Color(color).get_luminance() > 0.4 else Color("f0e4c8")
	label.position = Vector3(0, 0.05, 0.0405)
	node.add_child(label)
	return node


func level() -> float:
	return maxf(coffee, data.water)


func pour(amount := 1.0) -> void:
	coffee = amount
	data.water = 0.0
	_seen_water = 0.0
	_show()


func _process(_delta: float) -> void:
	if not is_equal_approx(_seen_water, data.water): # A tap got to it.
		_seen_water = data.water
		coffee = 0.0
		_show()
		var hands := get_parent() as Hands
		if hands != null:
			hands.describe()


func _sip(player: Player) -> void:
	if level() <= 0.01:
		return
	var was_coffee := coffee > 0.0
	if was_coffee:
		coffee = maxf(coffee - 1.0 / SIPS, 0.0)
	else:
		data.water = maxf(float(data.water) - 1.0 / SIPS, 0.0)
		_seen_water = data.water
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0, randf_range(0.75, 0.9))
	if level() < 0.02:
		coffee = 0.0
		if was_coffee:
			Captions.say(player, "The grounds at the bottom look like a floor plan." if data.words != "IVY" else "It tasted exactly how you take it.")
	_show()
	Hands.of(player).describe()


func _show() -> void:
	var full := level()
	var kind := "coffee" if coffee > 0.0 else "water"
	title = "Mug of " + kind if full > 0.01 else "Empty mug"
	verb = "Drink" if full > 0.01 else ""
	_drink.visible = full > 0.01
	_drink.position.y = 0.012 + full * (TALL - 0.022)
	(_drink.mesh as CylinderMesh).material = Blocks.material("#24130a r0.08" if kind == "coffee" else "#a8c4c8 r0.04 a0.6")
