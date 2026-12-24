extends Prop
## A machine that cuts name tags. Type a name, choose a shape, and carry it.

const MOST := 9
const HINT := "Type a name     [Left] [Right]  Shape     [Enter]  Engrave     [Esc]  Leave"
const SHAPES: Array[String] = ["disc", "bone", "heart"]
const GLASS := Vector3(0, 1.235, 0.187)

var typed := ""
var shape := 0
var busy := false

var _station: PropStation
var _screen: Label3D
var _blank: Node3D
var _needle: Node3D
var _buzz: AudioStreamPlayer3D


func _ready() -> void:
	_screen = words("", 0.05, Vector3(0, 1.5, 0.179), Color("58ffd0"), "terminal")
	_blank = pivot(GLASS)
	_needle = pivot(GLASS + Vector3(-0.05, 0.05, 0.01))
	lathe([Vector2(0, 0), Vector2(0.006, 0.03), Vector2(0.012, 0.034), Vector2(0.012, 0.09), Vector2(0, 0.09)], Vector3.ZERO, "chrome", _needle)
	_buzz = loop("loop_mall_engrave", GLASS, -9.0)
	_station = station("Make a name tag", HINT, Vector3(0.62, 0.9, 0.4), Vector3(0, 1.25, 0.05), Vector3(0, 1.42, 0.78), Vector3(0, 1.34, 0.1))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(_show)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if busy or key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_LEFT:
			shape = posmod(shape - 1, SHAPES.size())
		KEY_RIGHT:
			shape = posmod(shape + 1, SHAPES.size())
		KEY_BACKSPACE:
			typed = typed.left(-1)
		KEY_ENTER, KEY_KP_ENTER:
			if _station._armed:
				engrave()
			return
		_:
			var letter := char(key.unicode).to_upper() if key.unicode > 32 else ""
			if letter.is_empty() or typed.length() >= MOST or not (letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.'"):
				return
			typed += letter
	sound("click", GLASS, -14.0, 1.3)
	_show()


func engrave() -> void:
	if busy:
		return
	if typed.is_empty():
		Captions.say(self, "It needs a name. Somebody around here must have one.")
		return
	busy = true
	_buzz.play()
	var tween := create_tween()
	for i: int in typed.length() * 2:
		tween.tween_property(_needle, "position", GLASS + Vector3(-0.03 + 0.06 * i / (typed.length() * 2.0), 0.004 + 0.012 * (i % 2), 0.01), 0.11)
	tween.tween_property(_needle, "position", GLASS + Vector3(-0.05, 0.05, 0.01), 0.2)
	await tween.finished
	_buzz.stop()
	sound("mall_jingle", GLASS, -5.0)
	busy = false
	var by := _station.player
	if by == null:
		return
	var name_on_it := typed
	var held := Held.new(&"pet_tag", "Tag: " + name_on_it, Vector3(0.05, 0.01, 0.05))
	held.data["name"] = name_on_it
	var face := Node3D.new()
	face.rotation.x = -PI / 2
	face.position.y = 0.004
	held.add_child(face)
	_tag(face, name_on_it, 1.0)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.1, -0.1, -0.28))
	held.verb = "Jingle"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "mall_jingle", Vector3(0, -0.1, -0.2), -10.0)
		get_tree().call_group(&"mall_parrot", &"heard", "mall_jingle")
	typed = ""
	_station.leave()
	Hands.of(by).take(held)


func _show() -> void:
	_screen.text = typed + ("_" if typed.length() < MOST else "") if _station.in_use() else "NAME?"
	for old: Node in _blank.get_children():
		old.queue_free()
	_tag(_blank, typed, 2.4)


func _tag(parent: Node3D, name_on_it: String, size: float) -> void:
	var outline := PackedVector2Array()
	match SHAPES[shape]:
		"disc":
			for i: int in 28:
				outline.append(Vector2.from_angle(TAU * i / 28.0) * 0.02 * size)
		"bone":
			for i: int in 40:
				var way := TAU * i / 40.0
				var knob := absf(cos(way))
				outline.append(Vector2(cos(way) * 0.026, sin(way) * (0.008 + 0.012 * pow(knob, 3.0)) + signf(sin(way)) * 0.006 * pow(knob, 6.0) + sin(way) * 0.006) * size)
		"heart":
			for i: int in 36:
				var way := TAU * i / 36.0
				outline.append(Vector2(16.0 * pow(sin(way), 3.0), 13.0 * cos(way) - 5.0 * cos(2.0 * way) - 2.0 * cos(3.0 * way) - cos(4.0 * way) + 2.0) * 0.00135 * size)
	part(Shapes.prism(outline, 0.002 * size, Blocks.material("brass")), Vector3.ZERO, parent)
	var hole := TorusMesh.new()
	hole.inner_radius = 0.0025 * size
	hole.outer_radius = 0.0042 * size
	hole.material = Blocks.material("chrome")
	part(hole, Vector3(0, 0.021 * size, 0), parent).rotation.x = PI / 2
	words(name_on_it, minf(0.0105, 0.05 / maxf(name_on_it.length(), 1.0)) * size, Vector3(0, 0, 0.0013 * size), Color("2a1c14"), "bold", parent)
