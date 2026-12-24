class_name HotelBallTable
extends Prop
## A small table with two glasses of champagne that are never flat for long.

const TOP := 0.752



var _glasses: Array[Node3D] = []
var _taken: Array[bool] = [false, false]


func _ready() -> void:
	add_to_group(&"hotel_ball_restless")
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name)
	for i: int in 2:
		var glass := pivot(_spot(i, dice))
		coupe(glass, 1.0)
		_glasses.append(glass)
		handle("Take the champagne", Vector3(0.11, 0.18, 0.11), Vector3(0, 0.08, 0), func(player: Player) -> void: _take(i, player), glass)


func shift() -> void:
	var dice := RandomNumberGenerator.new()
	for i: int in 2:
		if _taken[i]:
			_taken[i] = false
			_glasses[i].visible = true
			_glasses[i].get_child(_glasses[i].get_child_count() - 1).set(&"enabled", true)
		_glasses[i].position = _spot(i, dice)


static func coupe(parent: Node3D, full: float) -> void:
	var glass := MeshInstance3D.new()
	glass.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0.004, 0.006), Vector2(0.004, 0.09), Vector2(0.03, 0.105), Vector2(0.048, 0.135), Vector2(0.047, 0.15)]), Blocks.material("#dfe8ea r0.05 a0.35"), 16)
	glass.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(glass)
	if full > 0.0:
		var wine := MeshInstance3D.new()
		wine.name = "Wine"
		wine.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.004, 0.098), Vector2(0.03, 0.107), Vector2(0.043, 0.13), Vector2(0.0001, 0.13)]), Blocks.material("#e8c060 r0.1 a0.75"), 16)
		wine.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(wine)


func _spot(i: int, dice: RandomNumberGenerator) -> Vector3:
	var angle := i * PI + dice.randf_range(-0.7, 0.7)
	return Vector3(sin(angle), 0, cos(angle)) * dice.randf_range(0.16, 0.25) + Vector3.UP * TOP


func _take(i: int, player: Player) -> void:
	_taken[i] = true
	_glasses[i].visible = false
	_glasses[i].get_child(_glasses[i].get_child_count() - 1).set(&"enabled", false)
	sound("hotel_glass", _glasses[i].position, -14.0)
	var held := Held.new(&"champagne", "Glass of champagne", Vector3(0.1, 0.15, 0.1))
	coupe(held, 1.0)
	held.verb = "Drink"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.28, -0.45))
	held.on_use = func(by: Player) -> void:
		var sips := int(held.data.get("sips", 0)) + 1
		held.data["sips"] = sips
		Sounds.play(by, "slurp", Vector3(0, 1.5, 0), -16.0, 1.3)
		var wine := held.get_node_or_null(^"Wine") as Node3D
		if sips >= 3:
			held.id = &"empty_glass"
			held.title = "Empty glass"
			held.verb = ""
			held.on_use = Callable()
			if wine != null:
				wine.queue_free()
		else:
			Captions.say(by, "Cold, and still full of bubbles." if sips == 1 else "Somebody opened this a minute ago.")
			wine.scale = Vector3(0.9, 0.94, 0.9)
		Hands.of(by).describe()
	Hands.of(player).take(held)
	get_tree().create_timer(60.0, false).timeout.connect(_refill.bind(i))


func _refill(i: int) -> void:
	var hotel := Hotel.of(self)
	if hotel != null and hotel.is_watched(global_position + Vector3.UP * 0.8):
		get_tree().create_timer(5.0, false).timeout.connect(_refill.bind(i))
	elif _taken[i]:
		shift()
