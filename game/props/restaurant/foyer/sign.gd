extends Prop
## The name of the house in gilt over the way into the dining room, on two long stems.

const GILT := "#c79a4a r0.3 m0.85"


func _ready() -> void:
	var letters := TextMesh.new()
	letters.text = "PERSONNE"
	letters.font = Lettering.font("script")
	letters.font_size = 72
	letters.pixel_size = 0.4 / 64.0
	letters.depth = 0.045
	letters.curve_step = 1.5
	letters.material = Blocks.material(GILT)
	part(letters, Vector3(0, -0.02, 0.05))
	var stems := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var long: Array[Vector3] = []
		var short: Array[Vector3] = []
		for i: int in 33: # A whiplash that ends in a curl.
			var t := i / 32.0
			var curl := maxf(t - 0.62, 0.0) / 0.38
			var turn := curl * curl * TAU * 1.05
			var reach := lerpf(0.0, 0.17, sin(minf(curl * 1.4, 1.0) * PI / 2.0)) * (1.0 - 0.45 * curl)
			long.append(Vector3(side * (1.32 + t * 1.05 + sin(turn) * reach * 0.6), -0.2 + 0.2 * sin(t * PI * 0.9) + (1.0 - cos(turn)) * reach * 0.62, 0.02))
			short.append(Vector3(side * (1.32 + t * 0.62), 0.12 * sin(t * PI) - 0.02 + 0.16 * t * t, 0.024))
		tube(long, 0.013, GILT, stems)
		tube(short, 0.008, GILT, stems)
		for i: int in 5: # A lily grows from the end of the short stem.
			var petal := rounded(Vector3(0.026, 0.12, 0.012), 0.005, Vector3(side * (1.97 + (i - 2) * 0.032), 0.2 - 0.006 * absi(i - 2), 0.03), GILT, stems)
			petal.rotation.z = -(i - 2) * 0.4
	HotelPaper.merge(stems)
	Blocks.light_from_probes(self)
