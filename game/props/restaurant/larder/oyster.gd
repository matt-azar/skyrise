class_name RestLarderOyster
## The shape of an oyster. Each `kind` is a number that gives one shell its outline, its
## frills and its weak spot. The hinge is on +X, the rim lies at height 0, and the cup hangs
## 1.6 cm below it.

const DEPTH := 0.016
const SHELL: Array[Color] = [Color("8a8272"), Color("5d5a4c"), Color("a89f88"), Color("6d7260"), Color("4c4338")]


## Where the rim is, a turn `a` from the hinge.
static func rim(kind: int, a: float) -> Vector2:
	var k := float(kind)
	var wide := 0.037 + 0.003 * sin(k * 1.7)
	var long := 0.053 + 0.004 * sin(k * 2.9)
	var wave := 1.0 + 0.035 * sin(a * 3.0 + k) + 0.03 * sin(a * 5.0 + k * 2.3) + 0.018 * sin(a * 9.0 + k * 1.1)
	return Vector2(cos(a) * long, sin(a) * wide * (1.0 - 0.38 * cos(a)) + 0.004 * sin(k) * (1.0 - cos(a))) * wave


## How far round from the hinge the knife goes in.
static func weak(kind: int) -> float:
	return 0.5 * sin(float(kind) * 12.9898 + 1.0)


## How hard it holds on, about 1.
static func grip(kind: int) -> float:
	return 1.0 + 0.45 * sin(float(kind) * 4.17)


## The first pearl comes early, and later ones when they please.
static func has_pearl(kind: int) -> bool:
	return kind == 4 or (kind > 6 and hash(kind * 7919) % 9 == 0)


static func cup(mold: RestLarderMold, kind: int, place: Transform3D, columns := 30) -> void:
	_valve(mold, kind, place, columns, -DEPTH, false)


## The flat upper shell, lying on the rim.
static func lid(mold: RestLarderMold, kind: int, place: Transform3D, columns := 30) -> void:
	_valve(mold, kind, place, columns, 0.0075, true)


static func meat(mold: RestLarderMold, kind: int, place: Transform3D, columns := 26) -> void:
	var rows := 7
	mold.grid(rows, columns, place, func(i: int, j: int) -> Vector3:
			var a := TAU * j / (columns - 1)
			var t := 1.0 - float(i) / (rows - 1) # From the frill to the middle.
			var edge := rim(kind, a) * 0.8 * t
			var frill := 0.0016 * sin(a * 17.0 + kind) * smoothstep(0.6, 1.0, t)
			return Vector3(edge.x - 0.004, -0.011 + 0.008 * (1.0 - pow(t, 2.6)) + frill + 0.0012 * sin(edge.x * 210.0 + kind) * (1.0 - t), edge.y),
		func(i: int, j: int) -> Color:
			var t := 1.0 - float(i) / (rows - 1)
			var cream := Color("d9cdb4").lerp(Color("b8ad95"), 0.5 + 0.5 * sin(j * 0.9 + kind + i))
			return cream.lerp(Color("4b483f"), smoothstep(0.72, 0.95, t)))


static func _valve(mold: RestLarderMold, kind: int, place: Transform3D, columns: int, height: float, upper: bool) -> void:
	var out := 7 if columns > 20 else 5
	var rows := out * 2
	# Out from the middle on one side, over the rim and back in on the other.
	mold.grid(rows, columns, place, func(i: int, j: int) -> Vector3:
			var a := TAU * j / (columns - 1)
			var inner := (i < out) == upper
			var t := float(i) / (out - 1) if i < out else float(rows - 1 - i) / (out - 1)
			t = pow(t, 0.8)
			var edge := rim(kind, a)
			var ripple := 0.0012 * sin(a * 7.0 + kind) * t * t
			if inner:
				return Vector3(edge.x * t * 0.95, (height - signf(height) * 0.0022) * (1.0 - pow(t, 2.6)) + ripple, edge.y * t * 0.95)
			var flake := 1.0 + 0.035 * sin(t * 24.0 + 2.0 * sin(a * 2.0 + kind)) * t # The outside grows in leaves.
			return Vector3(edge.x * t * flake, height * (1.0 - pow(t, 3.0)) + signf(height) * 0.0014 * sin(t * 24.0 + a) * (1.0 - t) + ripple, edge.y * t * flake),
		func(i: int, j: int) -> Color:
			var inner := (i < out) == upper
			var a := TAU * j / (columns - 1)
			var t := float(i) / (out - 1) if i < out else float(rows - 1 - i) / (out - 1)
			if inner:
				var pearl := Color("e9e6de").lerp(Color("c9c4d2"), 0.4 + 0.4 * sin(a * 3.0 + t * 5.0))
				var there := rim(kind, a) * pow(t, 0.8) * 0.95
				if there.distance_to(Vector2(-0.016, 0.004)) < 0.0095: # Where the muscle held on.
					return Color("6f5470")
				return pearl.lerp(Color("5a5560"), smoothstep(0.86, 1.0, t))
			var band := int(absf(t * 9.0 + 1.2 * sin(a * 2.0 + kind))) + kind
			return SHELL[band % SHELL.size()].lerp(SHELL[(band + 2) % SHELL.size()], 0.5 + 0.5 * sin(a * 11.0 + kind)))
