extends Prop
## A chart of the building with every camera counted, floor by floor. It is
## drawn from the real list, so it is always right.

const PIXELS := Vector2i(900, 1100)

var _counts: Dictionary[int, int] = {}
var _total := 0


func _ready() -> void:
	for camera: Dictionary in Cctv.all():
		_counts[int(camera.level)] = int(_counts.get(int(camera.level), 0)) + 1
		_total += 1
	BackRoomArt.add(self, PIXELS, Vector2(1.35, 1.65), Vector3(0, 0, 0.026), _paint, 0.12)
	handle("Count the cameras", Vector3(1.35, 1.65, 0.05), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		Captions.say(self, "%d cameras, says the chart. Somebody has added: AND ONE MORE." % _total))


func _paint(on: Control) -> void:
	var ink := Color("dce8e0")
	on.draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("23483f"))
	for i: int in 23:
		on.draw_line(Vector2(0, i * 50), Vector2(900, i * 50), Color(1, 1, 1, 0.05), 2.0)
		on.draw_line(Vector2(i * 50, 0), Vector2(i * 50, 1100), Color(1, 1, 1, 0.05), 2.0)
	BackRoomArt.write(on, "THE BUILDING, BY EYES", Vector2(450, 56), 54, Color("e0a040"))
	var levels: Array = _counts.keys()
	levels.sort()
	var step := 960.0 / maxi(levels.size(), 1)
	for i: int in levels.size():
		var y := 1075.0 - (i + 0.5) * step
		var stop := Building.stop_at(levels[i])
		var points := mini(roundi(step * 0.72), 26)
		BackRoomArt.write(on, str(stop.label), Vector2(56, y), points, Color("e0a040"))
		BackRoomArt.write(on, Visited.name_of(stop).left(26), Vector2(92, y), points, ink, "sign_light", false)
		on.draw_rect(Rect2(400, y - step * 0.42, 440, step * 0.84), Color(1, 1, 1, 0.07))
		for eye: int in _counts[levels[i]]:
			var at := Vector2(416 + eye * 24, y)
			on.draw_circle(at, minf(step * 0.34, 9.0), Color("e8e0c6"))
			on.draw_circle(at, minf(step * 0.16, 4.0), Color("17211f"))
