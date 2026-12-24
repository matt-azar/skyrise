extends Prop
## The world, as painted on the study wall, with Caesar's remarks.

const WIDE := 2.4
const HIGH := 1.6
## Degrees east and north, as in tools/rome/caesar_art.py.
const PLACES: Array[Array] = [
	[Vector2(12.5, 41.9), "Rome. Everything is measured from here, including Rome."],
	[Vector2(12.4, 44.1), "The Rubicon. A small river. It was widened afterward, in the telling."],
	[Vector2(2.4, 46.2), "Gaul. In three parts. He counted."],
	[Vector2(6.8, 50.4), "The Rhine. He built a bridge in ten days, crossed, looked around, and took it down again."],
	[Vector2(-0.6, 51.6), "Britain. Visited twice. It was raining both times."],
	[Vector2(-4.7, 37.6), "Spain. The last battle. He says it was the only one he fought for his life."],
	[Vector2(22.3, 39.3), "Pharsalus. Pompey stood here, and then he didn't."],
	[Vector2(24.3, 41.0), "Philippi. Nobody knows why there is a pin in it."],
	[Vector2(30.0, 31.2), "Alexandria. A business trip."],
	[Vector2(36.0, 40.3), "Pontus. “Veni, vidi, vici.” The full report was longer by one word."],
]

var _at := 0
var _pin: Node3D
var _station: PropStation


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, HIGH)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = RomeCaesarHouse.picture("map")
	paint.roughness = 0.8
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 1.8, 0.02))
	_pin = pivot(Vector3.ZERO)
	tube([Vector3(0, 0, 0), Vector3(0.012, 0.05, 0.05)] as Array[Vector3], 0.0035, "#7a5a30 r0.42 m0.85", _pin)
	box(Vector3(0.05, 0.034, 0.003), Vector3(0.036, 0.062, 0.05), "#8a1a16 r0.8", _pin)
	_station = station("Study the map", "[A] [D]  Next place      [Esc]  Leave", Vector3(WIDE, HIGH, 0.14), Vector3(0, 1.8, 0.04), Vector3(0, 1.75, 1.45), Vector3(0, 1.8, 0))
	_station.field_of_view = 62.0
	_station.began.connect(_show)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right") or event.is_action_pressed(&"fire")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			_at = posmod(_at + step, PLACES.size())
			sound("rome_caesar_peg", _pin.position, -12.0)
			_show())
	_place()


func _show() -> void:
	_place()
	Captions.say(self, PLACES[_at][1], 5.0)


func _place() -> void:
	var spot: Vector2 = PLACES[_at][0]
	var at := Vector2((spot.x + 11.0) / 53.0 * 1456.0 + 40.0, (59.5 - spot.y) / 33.0 * 944.0 + 40.0) / Vector2(1536, 1024)
	_pin.position = Vector3((at.x - 0.5) * WIDE, 1.8 - (at.y - 0.5) * HIGH, 0.022)
