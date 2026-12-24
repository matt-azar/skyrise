class_name BowlingBed
extends StaticBody3D
## The solid parts of a lane that only balls and pins feel: boards, gutters, the
## walls beside the pins and the pit. People walk on the lane's plain flat box.


func _init() -> void:
	name = "Bed"
	collision_layer = BowlingPlay.LAYER
	collision_mask = 0
	physics_material_override = BowlingPlay.surface(0.5, 0.0)


func _ready() -> void:
	var top := BowlingPlay.TOP
	var half := BowlingPlay.HALF
	var edge := half + BowlingPlay.GUTTER
	var side := BowlingPlay.PITCH / 2.0
	_block(Vector3(-half, top - 0.3, BowlingPlay.DECK_END), Vector3(half, top, 0))
	_block(Vector3(-side, top - 0.3, 0), Vector3(side, top, BowlingPlay.APPROACH))
	for way: float in [-1.0, 1.0]:
		_block(Vector3(half * way, top - 0.3, BowlingPlay.DECK_END), Vector3(edge * way, top - BowlingPlay.GUTTER_DEPTH, 0))
		_block(Vector3(edge * way, top - 0.3, BowlingPlay.PIT_END), Vector3(side * way, top + 0.012, 0))
		_block(Vector3(edge * way, 0, BowlingPlay.PIT_END), Vector3(side * way, 1.2, -17.95))
	# The pit, its cushion, and the machine over the pins.
	_block(Vector3(-side, -0.5, BowlingPlay.PIT_END), Vector3(side, -0.12, BowlingPlay.DECK_END))
	_block(Vector3(-side, 0.95, BowlingPlay.PIT_END), Vector3(side, 1.2, -17.95))
	var cushion := StaticBody3D.new()
	cushion.collision_layer = BowlingPlay.LAYER
	cushion.collision_mask = 0
	cushion.physics_material_override = BowlingPlay.surface(0.9, 0.35)
	cushion.physics_material_override.absorbent = true
	add_child(cushion)
	Blocks.add_shape(cushion, "Cushion", Vector3(BowlingPlay.PITCH, 1.5, 0.4), Vector3(0, 0.45, BowlingPlay.PIT_END - 0.2))


func _block(a: Vector3, b: Vector3) -> void:
	Blocks.add_shape(self, "Shape%d" % get_child_count(), (b - a).abs(), (a + b) / 2.0)
