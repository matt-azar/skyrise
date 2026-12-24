extends LullBackProp
## The band's kitchen counter: three cupboards, and mugs with names on them.

const FACES := Vector3(0.52, 0.66, 0.02)
const INSIDE: Array[String] = ["Cups for forty. There were never forty.", "Coffee, sugar, coffee, and a sack marked “CHICORY (GUS ONLY).”", "A mop, a bucket, and somebody’s other trumpet."]

var _doors: Array[LullBackOpener] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var x := (i - 1) * 0.55
		var hinge := pivot(Vector3(x - FACES.x / 2.0, 0.12, 0.265))
		var made := BowlingAssembly.new()
		made.rounded(FACES, 0.004, Vector3(FACES.x / 2.0, FACES.y / 2.0, 0.0), "#7f9a86 r0.5")
		made.box(Vector3(FACES.x - 0.12, FACES.y - 0.12, 0.004), Vector3(FACES.x / 2.0, FACES.y / 2.0, 0.011), "#8ea893 r0.5")
		made.ball(Vector3(0.03, 0.03, 0.026), Vector3(FACES.x - 0.045, FACES.y - 0.1, 0.022), "#e6dabd r0.3", Vector3.ZERO, 12)
		put(made, hinge)
		var inside := pivot(Vector3(x, 0.13, 0))
		_fill(inside, i)
		_doors.append(opener("Open the cupboard", "Close the cupboard", Vector3(FACES.x, FACES.y, 0.05), Vector3(FACES.x / 2.0, FACES.y / 2.0, 0.01), hinge, func(t: float) -> void:
			hinge.rotation.y = -t * 1.8
			inside.visible = t > 0.01, ["door_open", "door_close"], 0.45))
		_doors[i].used.connect(func(_player: Player) -> void:
			if _doors[i].is_open:
				say(INSIDE[i]))


func _fill(on: Node3D, i: int) -> void:
	var made := BowlingAssembly.new()
	match i:
		0:
			made.box(Vector3(0.5, 0.014, 0.42), Vector3(0, 0.32, 0), "#a5814f r0.7")
			for n: int in 12:
				made.lathe([Vector2(0.03, 0), Vector2(0.041, 0.075), Vector2(0.037, 0.075), Vector2(0.027, 0.006), Vector2(0, 0.006)], Vector3(-0.17 + 0.11 * (n % 4), 0.0 if n < 8 else 0.327, 0.1 - 0.13 * floorf((n % 8) / 4.0)), "#efe7d2 r0.25", Vector3.ZERO, 14)
		1:
			for n: int in 3:
				made.rounded(Vector3(0.14, 0.22 - 0.03 * n, 0.12), 0.03, Vector3(-0.16 + n * 0.16, 0.11 - 0.015 * n, 0.05), ["#7a2430 r0.8", "#e6dabd r0.9", "#b08a5a r1"][n])
			made.box(Vector3(0.1, 0.05, 0.002), Vector3(-0.16, 0.12, 0.112), "#c9a24a r0.7")
		2:
			made.lathe([Vector2(0.09, 0), Vector2(0.12, 0.2), Vector2(0.115, 0.2), Vector2(0.086, 0.008), Vector2(0, 0.008)], Vector3(-0.08, 0, 0), "#9aa09c r0.35 m0.8", Vector3.ZERO, 20)
			made.tube([Vector3(0.12, 0.02, 0.1), Vector3(0.16, 0.3, -0.05), Vector3(0.18, 0.6, -0.12)], 0.011, "#c9a26a r0.6", 7)
			made.ball(Vector3(0.16, 0.06, 0.1), Vector3(0.12, 0.03, 0.12), "#d9cfb4 r1", Vector3.ZERO, 12)
	put(made, on)


func capture() -> Variant:
	return open_ones(_doors)


func restore(state: Variant) -> void:
	open_again(_doors, state)
