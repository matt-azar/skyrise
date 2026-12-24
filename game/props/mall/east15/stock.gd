extends Prop
## Fills shelves with boxed toys or games. Look at a box and use it to take one
## like it. There is always another behind.

const Kit := preload("res://game/props/mall/east15/kit.gd")
const Boxes := preload("res://game/props/mall/east15/boxes.gd")

## Heights of the shelves, and what stands on each: "toys", "games" or "stacks".
@export var levels := "0.12 toys,0.56 toys"
@export var wide := 1.9
## How far the fronts of the boxes are from the middle, toward +Z.
@export var front := 0.12
@export var first := 0
## Fills the back too, for shelves in the middle of the floor.
@export var both_sides := false

var _spots: Array[Array] = [] # Where a box is on the front, its sheet and which.


func _ready() -> void:
	Kit.gather(self)
	var toys := Kit.new()
	var games := Kit.new()
	var next := first
	for side: int in (2 if both_sides else 1):
		var turn := Transform3D(Basis(Vector3.UP, PI * side), Vector3.ZERO)
		for level: String in levels.split(","):
			var y := level.get_slice(" ", 0).to_float()
			var kind := level.get_slice(" ", 1)
			var sheet := "toys" if kind == "toys" else "games"
			var shape := Boxes.size(sheet)
			var room := shape.x + 0.035
			var places := floori(wide / room)
			for i: int in places:
				var x := (i - (places - 1) / 2.0) * wide / places
				if kind == "stacks":
					for high: int in 5:
						var pick := posmod(next + i * 5 + high * 3, Boxes.count(sheet))
						var sway := sin(i * 7.0 + high * 2.4) * 0.012
						Boxes.add(games, sheet, pick, turn * Kit.at(x + sway, y + 0.0285 + high * 0.057, front - 0.147), true)
						_spots.append([side, Rect2(x - shape.x / 2.0, y + high * 0.057, shape.x, 0.057), sheet, pick])
				else:
					var pick := posmod(next + i / (2 if kind == "toys" else 1), Boxes.count(sheet))
					var lean := Vector3(-3.0, sin(i * 5.0 + y * 9.0) * 3.0, 0)
					Boxes.add(toys if sheet == "toys" else games, sheet, pick, turn * Kit.turned(x, y + shape.y / 2.0, front - shape.z / 2.0, lean))
					_spots.append([side, Rect2(x - shape.x / 2.0, y, shape.x, shape.y), sheet, pick])
			next += 3 if kind == "toys" else 7
	if levels.contains("toys"):
		part(toys.art_mesh("toys"), Vector3.ZERO)
	if levels.contains("games") or levels.contains("stacks"):
		part(games.art_mesh("games"), Vector3.ZERO)
	var top := 0.0
	for spot: Array in _spots:
		top = maxf(top, (spot[1] as Rect2).end.y)
	handle("Take a box", Vector3(wide, top, front * 2.0 + 0.02 if both_sides else 0.06), Vector3(0, top / 2.0, 0.0 if both_sides else front + 0.01), _take)


func _take(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var side := 0 if from.z > 0.0 or not both_sides else 1
	var face := front if side == 0 else -front
	var hit := from + way * ((face - from.z) / way.z if absf(way.z) > 0.05 else 1.0)
	var point := Vector2(hit.x if side == 0 else -hit.x, hit.y)
	var best: Array = []
	var nearest := INF
	for spot: Array in _spots:
		var away := (spot[1] as Rect2).get_center().distance_to(point) if not (spot[1] as Rect2).has_point(point) else 0.0
		if spot[0] == side and away < nearest:
			nearest = away
			best = spot
	sound("tile", Vector3(0, hit.y, front), -12.0, 0.7)
	Hands.of(player).take(Boxes.held(best[2], best[3]))
