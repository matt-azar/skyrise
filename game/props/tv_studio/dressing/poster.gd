extends Prop
## A framed station poster: "news", "porter", "stay" or "dusk".

const NAVY := "#14213d r0.7"
const BANDS: Array[String] = ["#c9652a r0.6", "#c79a3a r0.6", "#2f6f73 r0.6"]
const INK := Color("#e2d8c2")

@export var style := "news"


func _ready() -> void:
	rounded(Vector3(0.94, 1.32, 0.03), 0.008, Vector3(0, 0.66, 0.0), "#b08a45 r0.3 m1")
	box(Vector3(0.89, 1.27, 0.008), Vector3(0, 0.66, 0.014), "#d9cfb8 r0.75" if style == "stay" else NAVY)
	match style:
		"news":
			for i: int in 3:
				_arc(Vector2(0, 0.62), 0.4 - i * 0.065, 0.05, BANDS[i])
			_disc(Vector2(0, 0.62), 0.17, "#d06a28 r0.25")
			box(Vector3(0.85, 0.24, 0.004), Vector3(0, 0.5, 0.022), NAVY)
			box(Vector3(0.8, 0.012, 0.004), Vector3(0, 0.62, 0.026), "#e2d8c2 r0.3")
			_line("Evening Edition", 0.105, 0.49)
			_line("Every night at six", 0.056, 0.39)
			_line("VESPER 45", 0.05, 0.12)
		"porter":
			for i: int in 3:
				box(Vector3(0.87, 0.045, 0.003), Vector3(0, 0.86 + i * 0.06, 0.02), BANDS[2 - i])
			_disc(Vector2(0, 0.86), 0.15, "#e2d8c2 r0.6")
			part(Shapes.prism(PackedVector2Array([Vector2(-0.2, 0.4), Vector2(0.2, 0.4), Vector2(0.16, 0.66), Vector2(0.08, 0.72), Vector2(-0.08, 0.72), Vector2(-0.16, 0.66)]), 0.004, Blocks.material(BANDS[0])), Vector3(0, 0, 0.024))
			box(Vector3(0.24, 0.1, 0.004), Vector3(0, 1.0, 0.028), "#c9652a r0.6")
			box(Vector3(0.245, 0.028, 0.004), Vector3(0, 0.96, 0.031), "#c79a3a r0.6")
			for i: int in 3:
				_disc(Vector2(0.04, 0.63 - i * 0.075), 0.012, "#c79a3a r0.4", 0.028)
			_line("The Night Porter", 0.1, 0.27)
			_line("He never misses a floor", 0.048, 0.17)
		"stay":
			for i: int in 3:
				_arc(Vector2(-0.44, 0.45), 0.75 - i * 0.12, 0.1, BANDS[i], 90.0)
			_line("Stay", 0.21, 1.08, Color("#14213d"))
			_line("with us.", 0.12, 0.28, Color("#14213d"))
			_line("CHANNEL 45   NEW YORK", 0.042, 0.13, Color("#c9652a"))
		"dusk":
			for i: int in 5:
				box(Vector3(0.87, 0.15, 0.003), Vector3(0, 0.52 + i * 0.15, 0.019), ["#c9652a r0.7", "#a8593f r0.7", "#6f4a5a r0.7", "#3a3f63 r0.7", "#232c4a r0.7"][i])
			for i: int in 9:
				var tall := 0.12 + 0.22 * absf(sin(i * 2.7))
				box(Vector3(0.092, tall, 0.003), Vector3(-0.384 + i * 0.096, 0.44 + tall / 2.0, 0.022), "#0f1526 r0.9")
			_line("Tomorrow: Dusk", 0.1, 0.27)
			_line("Weather, after the news", 0.05, 0.16)

	TvWeld.all(self)


func _line(text: String, height: float, at: float, ink := INK) -> void:
	words(text, height, Vector3(0, at, 0.034), ink, "round")


func _disc(at: Vector2, radius: float, tint: String, out := 0.021) -> void:
	var points := PackedVector2Array()
	for i: int in 32:
		points.append(at + Vector2.from_angle(TAU * i / 32.0) * radius)
	part(Shapes.prism(points, 0.004, Blocks.material(tint)), Vector3(0, 0, out))


func _arc(at: Vector2, radius: float, wide: float, tint: String, sweep := 180.0) -> void:
	var points := PackedVector2Array()
	for i: int in 25:
		points.append(at + Vector2.from_angle(deg_to_rad(sweep) * i / 24.0) * radius)
	for i: int in range(24, -1, -1):
		points.append(at + Vector2.from_angle(deg_to_rad(sweep) * i / 24.0) * (radius - wide))
	part(Shapes.prism(points, 0.003, Blocks.material(tint)), Vector3(0, 0, 0.02))
