extends Prop
## A rack of clothes. The round ones spin, and the straight ones have price tags.

const Stock := preload("res://game/props/mall/west15/stock.gd")

@export var clothes := "round_dresses"
@export var height := 1.52
@export var spins := true
@export var tags: Array = []

var _stock: Node3D
var _speed := 0.0
var _next := 0


func _ready() -> void:
	if spins:
		_stock = Stock.model(clothes, self, Vector3(0, height, 0))
	handle("Spin the rack" if spins else "Read a price tag", Vector3(1.15, 1.1, 1.15) if spins else Vector3(1.5, 1.0, 0.6), Vector3(0, height - 0.55, 0), _use)
	set_process(false)


func _use(_player: Player) -> void:
	sound("mall_w15_hangers", Vector3(0, height, 0), -8.0, randf_range(0.92, 1.1))
	if spins:
		_speed = minf(_speed + 3.2, 7.0)
		set_process(true)
	elif not tags.is_empty():
		Captions.say(self, String(tags[_next % tags.size()]))
		_next += 1


func _process(delta: float) -> void:
	_stock.rotation.y = wrapf(_stock.rotation.y + _speed * delta, 0.0, TAU)
	_speed = move_toward(_speed, 0.0, delta * (0.25 + _speed * 0.55))
	if _speed <= 0.0:
		set_process(false)
