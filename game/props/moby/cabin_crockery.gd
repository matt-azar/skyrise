class_name MobyCabinCrockery
extends Prop
## Dough-Boy's crockery, hung on hooks around his pantry. It rattles at the
## dinner bell, and when touched. The hooks' board is the prop's boxes.

@export var count := 7
@export var gap := 0.17
@export var rows := 2
@export var top := 1.95

var _hung: Array[Node3D] = []
var _shake := 0.0
var _time := 0.0


func _ready() -> void:
	for row: int in rows: # Every other piece swings the other way.
		for half: int in 2:
			var bar := pivot(Vector3(0, top - row * 0.3, 0.075))
			part(HotelParts.shared("moby_crockery %s %s %s %s" % [count, gap, row, half], _pieces.bind(row, half)), Vector3.ZERO, bar)
			_hung.append(bar)
	handle("Touch the crockery", Vector3(count * gap, 0.3 * rows, 0.16), Vector3(0, top - 0.15 * rows, 0.08), func(_player: Player) -> void:
		rattle()
		Captions.say(self, "It hardly needed touching."))
	FloorManager.when_complete(_listen)
	MobyCabinKit.only_near(self)
	set_process(false)


func _pieces(row: int, half: int) -> Array:
	var parts: Array = []
	for i: int in count:
		if i % 2 != half:
			continue
		var x := (i - (count - 1) / 2.0) * gap
		var glaze: String = ["#c9c2ae r0.3", "#b7a98a r0.35", "#8d9aa0 r0.3"][(i + row * 2) % 3]
		if (i + row) % 4 == 3: # A jug
			parts.append(HotelParts.lathe([Vector2(0, -0.17), Vector2(0.035, -0.17), Vector2(0.05, -0.13), Vector2(0.032, -0.07), Vector2(0.038, -0.045), Vector2(0.03, -0.05), Vector2(0.02, -0.08), Vector2(0, -0.1)], x, 0, 0.02, glaze))
		else:
			parts.append(HotelParts.lathe([Vector2(0, -0.125), Vector2(0.032, -0.125), Vector2(0.037, -0.115), Vector2(0.038, -0.045), Vector2(0.034, -0.045), Vector2(0.032, -0.11), Vector2(0, -0.115)], x, 0, 0.02, glaze))
		parts.append(HotelParts.tube([Vector3(x, -0.05, -0.016), Vector3(x, -0.03, -0.04), Vector3(x, 0.0, -0.045), Vector3(x, -0.07, -0.05), Vector3(x, -0.105, -0.018)], 0.005, glaze))
		parts.append(HotelParts.tube([Vector3(x, 0.004, -0.075), Vector3(x, -0.012, -0.05), Vector3(x, 0.004, -0.034)], 0.0025, "#26282a r0.6 m0.6"))
	return parts


func _listen() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"cabin_dinner":
				await get_tree().create_timer(1.4, false).timeout
				if is_inside_tree():
					rattle())


func rattle() -> void:
	sound("moby_cabin_crockery", Vector3(0, top - 0.3, 0.1), -4.0, randf_range(0.95, 1.05))
	_shake = 1.0
	set_process(true)


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 0.45)
	_time += delta
	for i: int in _hung.size():
		_hung[i].rotation.x = 0.22 * _shake * sin(_time * (19.0 + i * 1.7) + i)
	if _shake <= 0.0:
		set_process(false)
