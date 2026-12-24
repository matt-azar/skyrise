class_name HotelCityClocks
extends Prop
## Five clocks for five places. The one marked HERE runs the other way.

const CITIES: Array[Array] = [["LONDON", 0.0], ["PARIS", 1.0], ["HERE", -5.0], ["CAIRO", 2.0], ["TOKYO", 9.0]]
const SPACING := 0.66
const DAY := 86400.0

var _hands: Array[Array] = []
var _began := 0.0


func _ready() -> void:
	_began = Time.get_unix_time_from_system()
	for i: int in CITIES.size():
		var at := Vector3((i - 2) * SPACING, 0, 0.055)
		var trio: Array[Node3D] = []
		for size: Vector3 in [Vector3(0.012, 0.085, 0.003), Vector3(0.008, 0.125, 0.003), Vector3(0.003, 0.13, 0.002)]:
			var hand := pivot(at + Vector3(0, 0, 0.004 * trio.size()))
			box(size, Vector3(0, size.y * 0.42, 0), "#8a1c1c r0.4" if trio.size() == 2 else "#1a1614 r0.4", hand)
			trio.append(hand)
		_hands.append(trio)
		var label := part(TextMesh.new(), Vector3(at.x, -0.255, 0.02))
		var mesh := label.mesh as TextMesh
		mesh.text = CITIES[i][0]
		mesh.font = Lettering.font("deco")
		mesh.font_size = 32
		mesh.pixel_size = 0.0021
		mesh.depth = 0.008
		mesh.material = Blocks.material("hotel_gold")
	HotelPaper.every(self, 1.0, _tick)
	_show()


## Seconds since midnight on one clock's face.
func seconds_on(clock: int) -> float:
	var now := Time.get_unix_time_from_system()
	if CITIES[clock][0] == "HERE":
		now = _began - (now - _began)
	return fposmod(now + float(CITIES[clock][1]) * 3600.0, DAY)


func _tick() -> void:
	if HotelPaper.is_near(self, 15.0):
		_show()


func _show() -> void:
	for i: int in _hands.size():
		var seconds := seconds_on(i)
		_hands[i][0].rotation.z = -TAU * seconds / 43200.0
		_hands[i][1].rotation.z = -TAU * fmod(seconds, 3600.0) / 3600.0
		_hands[i][2].rotation.z = -TAU * floorf(fmod(seconds, 60.0)) / 60.0
