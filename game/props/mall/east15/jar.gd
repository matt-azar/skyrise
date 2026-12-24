extends Prop
## Guess how many gobstoppers are in the jar. They really are in there, and can
## be counted: they lie in level layers. The winner gets a picture of winning.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const LAYERS := 14
const RINGS := 3 # 37 to a layer.
const SIZE := 0.08
const RISE := 0.068
const BOTTOM := 0.62
const TINTS: Array[String] = ["#d8443c", "#f0b040", "#1f8a86", "#d86c9c", "#fbf6ea", "#3a5fb0", "#5aa860", "#6a3a8a"]
const PAD: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]

var count := 0 # How many are in the jar now.
var wins := 0
var typed := ""

var _balls: MultiMesh
var _places: Array[Vector3] = []
var _screen: Label3D
var _small: Label3D
var _station: PropStation
var _at := 4 # The key under the stick.
var _mark: MeshInstance3D
var _busy := false


func _ready() -> void:
	Kit.gather(self)
	remember()
	_lay()
	_balls = MultiMesh.new()
	_balls.transform_format = MultiMesh.TRANSFORM_3D
	_balls.use_colors = true
	var kit := Kit.new()
	kit.ball(Vector3.ONE * SIZE, Transform3D.IDENTITY, "#ffffff", 10)
	_balls.mesh = kit.mesh(0.15)
	_balls.instance_count = _places.size()
	for i: int in _places.size():
		_balls.set_instance_transform(i, Transform3D(Basis.IDENTITY, _places[i]))
		_balls.set_instance_color(i, Color(TINTS[(i * 5 + i / 37 * 3) % TINTS.size()]))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _balls
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	_set_count(LAYERS * 37 + 1)
	_screen = words("", 0.052, Vector3(0, 0.545, 0.437), Color("ffb0a0"), "terminal")
	_small = words("", 0.022, Vector3(0, 0.502, 0.437), Color("f4e3cc"), "bold")
	var keys := Kit.new()
	for i: int in PAD.size():
		var at := _key(i)
		keys.box(Vector3(0.05, 0.034, 0.012), Transform3D(Basis.IDENTITY, at), "#f4e3cc" if i not in [9, 11] else ["#d8443c", "", "#5aa860"][i - 9])
		keys.words(PAD[i], "bold", 0.018, 0.002, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.007)), "#1d1f24")
	part(keys.mesh(0.4), Vector3.ZERO).visibility_range_end = 0.0
	_mark = box(Vector3(0.058, 0.042, 0.004), _key(_at), "#ff8fc0 r0.4 g1.5")
	_mark.visible = false
	_station = station("Guess how many", "[0] - [9]  Type      [Enter]  Guess      [Backspace]  Clear", Vector3(0.3, 0.34, 0.08), Vector3(0, 0.43, 0.46), Vector3(0, 1.04, 1.0), Vector3(0, 0.58, 0.25))
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _mark.visible = true)
	_station.finished.connect(func() -> void: _mark.visible = false)
	_say("GUESS", "HOW MANY?")


func capture() -> Variant:
	return {"wins": wins}


func restore(state: Variant) -> void:
	wins = int(state.wins)
	_set_count(LAYERS * 37 + 1 + mini(wins, 6))


static func _key(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.062, 0.455 - i / 3 * 0.044, 0.44)


## Hexagons of 37, each layer set into the one below. A few more go on top.
func _lay() -> void:
	for layer: int in LAYERS + 1:
		var shift := Vector2(0, SIZE * 0.577) * float(layer % 2)
		var spots: Array[Vector2] = []
		for q: int in range(-RINGS, RINGS + 1):
			for r: int in range(maxi(-RINGS, -q - RINGS), mini(RINGS, -q + RINGS) + 1):
				spots.append(Vector2(q + r / 2.0, r * 0.866) * SIZE)
		if layer == LAYERS:
			spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
			spots = spots.slice(0, 7)
		for spot: Vector2 in spots:
			var at := spot + (shift if layer < LAYERS else Vector2(0, SIZE * 0.1))
			_places.append(Vector3(at.x, BOTTOM + 0.05 + layer * RISE, at.y - SIZE * 0.29))


func _set_count(many: int) -> void:
	count = many
	_balls.visible_instance_count = many


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	var digit := -1
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			digit = code - KEY_0
		elif code >= KEY_KP_0 and code <= KEY_KP_9:
			digit = code - KEY_KP_0
		elif code == KEY_BACKSPACE or code == KEY_DELETE:
			type("C")
			return
		elif code == KEY_ENTER or code == KEY_KP_ENTER:
			type("OK")
			return
	if digit >= 0:
		type(str(digit))
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_move(1 if event.is_action_pressed(&"right") else -1)
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_move(3 if event.is_action_pressed(&"back") else -3)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		type(PAD[_at])


func _move(by: int) -> void:
	_at = posmod(_at + by, PAD.size())
	_mark.position = _key(_at) - Vector3(0, 0, 0.005)


func type(key: String) -> void:
	sound("mall_candy_key", Vector3(0, 0.4, 0.45), -14.0, 1.0 + 0.06 * PAD.find(key))
	if key == "C":
		typed = ""
	elif key == "OK":
		if not typed.is_empty():
			_guess(int(typed))
		return
	elif typed.length() < 5:
		typed += key
	_say(typed if not typed.is_empty() else "GUESS", "HOW MANY?")


func _guess(number: int) -> void:
	typed = ""
	var off := absi(number - count)
	if off == 0:
		_win()
		return
	sound("wrong", Vector3(0, 0.5, 0.4), -14.0)
	_say(str(number), "TOO MANY" if number > count else "TOO FEW")
	Captions.say(self, "Off by one. The jar goes very still." if off == 1
			else "So close that it is embarrassing for everyone." if off < 10
			else "Warm. They lie in layers, if that helps." if off < 60
			else "A guess, certainly." if off < 400
			else "That would need a bigger jar.")


func _win() -> void:
	_busy = true
	wins += 1
	_say(str(count), "CORRECT")
	sound("mall_candy_win", Vector3(0, 1.0, 0.3), -2.0)
	Facts.put("mall_candy.gobstoppers", wins)
	await get_tree().create_timer(1.6, false).timeout
	_say("SMILE", "")
	sound("camera_flash", Vector3(0, 2.4, 1.5), -4.0)
	var photo := await _picture()
	_set_count(LAYERS * 37 + 1 + mini(wins, 6))
	_busy = false
	_say(str(count), "THANK YOU")
	var player := _station.player if _station.in_use() else Kit.player(self)
	_station.leave()
	sound("printer", Vector3(0, 0.4, 0.45), -10.0)
	Hands.of(player).take(_photo(photo))
	Captions.say(self, "Your prize: a picture of the winner, taken from behind. And one more gobstopper, for the jar.", 6.0)


func _say(big: String, small: String) -> void:
	_screen.text = big
	_small.text = small


## The keypad and the jar, from over the winner's shoulder. Nobody is there.
func _picture() -> Image:
	var view := SubViewport.new()
	view.size = Vector2i(400, 320)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var camera := Camera3D.new()
	camera.fov = 58
	view.add_child(camera)
	camera.global_transform = global_transform * Transform3D(Basis.looking_at(Vector3(-0.62, -0.42, -1.0)), Vector3(1.35, 1.95, 2.35))
	await get_tree().process_frame
	await get_tree().process_frame
	var image: Image = null if DisplayServer.get_name() == "headless" else view.get_texture().get_image()
	view.queue_free()
	return image


func _photo(image: Image) -> Held:
	var item := Held.new(&"winner_photo", "Picture of the winner", Vector3(0.11, 0.006, 0.12))
	item.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.08, -0.07, -0.27))
	box(Vector3(0.11, 0.0012, 0.12), Vector3(0, 0.0006, 0), "#f8f4ea r0.4", item)
	var caption := words("THE WINNER", 0.0095, Vector3(0, 0.0016, 0.049), Color("4a2246"), "hand", item)
	caption.rotation.x = -PI / 2.0
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.3
	paper.albedo_color = Color("40343c")
	if image != null and not image.is_empty():
		paper.albedo_color = Color.WHITE
		paper.albedo_texture = ImageTexture.create_from_image(image)
		paper.emission_enabled = true
		paper.emission_texture = paper.albedo_texture
		paper.emission_energy_multiplier = 0.25
	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.08)
	quad.material = paper
	part(quad, Vector3(0, 0.0015, -0.012), item).rotation.x = -PI / 2.0
	item.verb = "Look closer"
	item.on_use = func(player: Player) -> void:
		var near := Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0, -0.01, -0.15))
		var far := Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.08, -0.07, -0.27))
		item.pose = far if item.pose.is_equal_approx(near) else near
		item.transform.basis = item.pose.basis
		if item.pose.is_equal_approx(near):
			Captions.say(player, "The jar, the keypad, the floor. You remember standing right there.")
	return item
