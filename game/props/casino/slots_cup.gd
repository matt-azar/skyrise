class_name CasinoSlotsCup
extends Held
## A paper coin cup. What the machines pay falls into it, and the counting machine empties it.
## The chips are the player's already: the cup is for the weight and the noise.

const FULL := 60

var coins := 0

var _pile: MeshInstance3D


func _init() -> void:
	super(&"coin_cup", "Coin cup", Vector3(0.1, 0.13, 0.1))
	pose = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.2, -0.27, -0.42))
	add_child(body())
	_pile = MeshInstance3D.new()
	_pile.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.043, 0), Vector2(0.03, 0.007), Vector2(0.0001, 0.012)]), Blocks.material("#c9ccd2 r0.3 m0.9"), 9)
	_pile.visible = false
	add_child(_pile)
	verb = "Rattle"
	on_use = func(player: Player) -> void:
		if coins == 0:
			Captions.say(player, "Empty. What the machines pay will fall in here.")
			return
		Sounds.play(player, "casino_slots_rattle", Vector3(0, 1.3, -0.4), -6.0)
		Captions.say(player, "That sounds like %d coins. The counting machine will want to see it." % coins if coins > 1 else "One coin. It does its best.")


## A cup's paper, for the stack on the booth's counter too.
static func body() -> MeshInstance3D:
	var cup := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0), Vector2(0.034, 0), Vector2(0.041, 0.055)]), null, 16)), 0, Transform3D.IDENTITY)
	tool.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.044, 0.085), Vector2(0.049, 0.125), Vector2(0.046, 0.125), Vector2(0.032, 0.004), Vector2(0.0001, 0.004)]), null, 16)), 0, Transform3D.IDENTITY)
	tool.set_material(Blocks.material("#c8452f r0.7"))
	var mesh := tool.commit()
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	band.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.041, 0.055), Vector2(0.044, 0.085)]), null, 16)), 0, Transform3D.IDENTITY)
	band.set_material(Blocks.material("#ecdcb6 r0.7"))
	cup.mesh = band.commit(mesh)
	return cup


func add(more: int) -> void:
	coins += more
	_show()


func pour_out() -> int:
	var had := coins
	coins = 0
	_show()
	return had


func _show() -> void:
	title = "Coin cup" if coins == 0 else "Coin cup: %d" % coins
	_pile.visible = coins > 0
	_pile.position.y = 0.02 + 0.095 * minf(coins / float(FULL), 1.0)
	_pile.scale = Vector3.ONE * lerpf(0.78, 1.05, minf(coins / float(FULL), 1.0))
	if get_parent() is Hands:
		(get_parent() as Hands).describe()
