class_name CathedralCryptCoins
extends Prop
## The wishing ledge: coins from everywhere, and a dish to take one from. Thrown into the
## spring, they count for something.

const ID := &"cathedral_crypt_coin"
const SOME: Array[String] = ["with a hole in it", "with a whale on it", "worn flat", "with a queen on it that nobody has heard of",
	"from a country that isn't there now", "made of tin", "with a bell on it", "cut in half, to give change"]
const PAINT: Array[String] = ["#9a6a35 r0.4 m0.85", "#a9a7a0 r0.35 m0.85", "#b08d42 r0.35 m0.85"]
const COUNT := 78

var wishes := 0


func _ready() -> void:
	remember()
	var dice := RandomNumberGenerator.new()
	dice.seed = 512
	for paint: int in PAINT.size():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0115, 0), Vector2(0.0125, 0.0005), Vector2(0.0125, 0.0014), Vector2(0.0115, 0.0019), Vector2(0, 0.0017)]), Blocks.material(PAINT[paint]), 14)
		many.instance_count = COUNT / PAINT.size()
		for i: int in many.instance_count:
			var on_dish := i % 3 == 0
			var way := dice.randf() * TAU
			var at := Vector3(0.5 + 0.075 * sqrt(dice.randf()) * cos(way), 0.968 + dice.randf() * 0.012, 0.18 + 0.075 * sin(way) * sqrt(dice.randf())) if on_dish \
					else Vector3(dice.randf_range(-0.8, 0.34), 0.9505 + 0.002 * (i % 3), dice.randf_range(0.04, 0.29))
			var turn := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randf_range(-0.25, 0.25) if on_dish else 0.0)
			many.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * dice.randf_range(0.75, 1.3)), at))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.visibility_range_end = 9.0
		add_child(node)
	handle("Take a coin", Vector3(0.24, 0.12, 0.24), Vector3(0.5, 1.0, 0.18), _take)
	handle("Look at the coins", Vector3(1.1, 0.08, 0.3), Vector3(-0.24, 0.98, 0.17), func(_player: Player) -> void:
		sound("cathedral_crypt_coins", Vector3(-0.2, 0.96, 0.17), -8.0)
		Captions.say(self, "Dozens of countries. Not one coin from here."))


func _take(player: Player) -> void:
	if Hands.has(self, ID):
		Captions.say(self, "One wish at a time.")
		return
	var coin := Held.new(ID, "Coin " + SOME[wishes % SOME.size()], Vector3(0.05, 0.02, 0.05))
	var disc := lathe([Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0135, 0.0006), Vector2(0.0135, 0.0015), Vector2(0.0125, 0.002), Vector2(0, 0.0018)], Vector3.ZERO, PAINT[wishes % PAINT.size()], coin)
	disc.visibility_range_end = 0.0
	coin.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.3, 0)), Vector3(0.08, -0.09, -0.24))
	coin.verb = "Make a wish"
	coin.on_use = _throw
	Hands.of(player).take(coin)
	sound("cathedral_crypt_coins", Vector3(0.5, 0.97, 0.18), -6.0)


func _throw(player: Player) -> void:
	var pool := CathedralCryptPool.of(self)
	var to := pool.landing(player)
	if to.distance_to(player.global_position) > 6.0:
		Captions.say(self, "It wants water to land in.")
		return
	var coin := Hands.of(player).give()
	var from := player.camera.global_position + player.camera.global_basis * Vector3(0.1, -0.12, -0.3)
	add_child(coin)
	var fly := create_tween()
	var seconds := 0.25 + 0.14 * from.distance_to(to)
	fly.tween_method(func(part: float) -> void:
		coin.global_position = from.lerp(to, part) + Vector3.UP * sin(PI * part) * 0.45
		coin.rotation.x = part * 26.0, 0.0, 1.0, seconds)
	fly.tween_callback(func() -> void:
		coin.queue_free()
		var at := pool.to_local(to)
		pool.drop(Vector2(at.x, at.z), 1.0)
		pool.sound("cathedral_crypt_coin", at, -2.0, randf_range(0.93, 1.08))
		wishes += 1
		if wishes == 12:
			Captions.say(self, "That makes twelve."))


func capture() -> Variant:
	return wishes


func restore(state: Variant) -> void:
	wishes = int(state)
