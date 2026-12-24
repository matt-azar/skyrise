class_name CathedralRoofShoes
extends Prop
## Shoes traced on the roof's lead with a knife, as plumbers have always done, each with its owner's
## letters and a year. The player can leave one too. The outlines lie on the ground, toes toward -Z.

const INK := "#aab4c0 r0.45 m0.3"
const OWN := Vector3(0.0, 0, 0)
## Where, which way, how long, whose. All of them trades that have been up here.
const TRACED: Array = [[Vector3(-1.5, 0, -0.5), 0.3, 0.28, "J.S.", "1912"], [Vector3(-1.2, 0, 0.35), -0.5, 0.25, "R.O.", "1912"], [Vector3(-0.75, 0, -0.6), 2.4, 0.3, "BIG TAM", "1926"],
	[Vector3(0.75, 0, 0.42), 0.15, 0.27, "O.L.", "1951"], [Vector3(1.0, 0, 0.4), 0.05, 0.27, "O.L.", "1983"], [Vector3(1.25, 0, 0.44), 0.2, 0.26, "O.L.", "NOW"], [Vector3(1.35, 0, -0.5), -1.1, 0.26, "W.", "1974"], [Vector3(-2.0, 0, 0.3), 1.2, 0.29, "T. PLUMBER", "1938"]]

var traced := false

var _mine: MeshInstance3D


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	for one: Array in TRACED:
		_trace(made, one[0] as Vector3, float(one[1]), float(one[2]), String(one[3]), String(one[4]))
	var all := part(made.build(), Vector3.ZERO)
	all.visibility_range_end = 12.0
	var own := BowlingAssembly.new()
	_trace(own, OWN, -0.12, 0.28, "YOU", "WERE HERE")
	_mine = part(own.build(), Vector3.ZERO)
	_mine.hide()
	handle("Trace your shoe in the lead", Vector3(0.5, 0.06, 0.6), OWN + Vector3(0, 0.03, 0), func(_player: Player) -> void: _leave())


func capture() -> Variant:
	return traced


func restore(state: Variant) -> void:
	traced = bool(state)
	_mine.visible = traced


func _leave() -> void:
	if traced:
		Captions.say(self, "Your shoe. It looks as if it had always been here.", 3.0)
		return
	traced = true
	_mine.show()
	sound("cathedral_roof_scratch", OWN, -5.0)
	Captions.say(self, "Heel, side, toe, side. Now the roof knows you.", 4.0)
	fact("cathedral_shoe")


func _trace(made: BowlingAssembly, at: Vector3, yaw: float, long: float, who: String, year: String) -> void:
	var turned := Basis(Vector3.UP, yaw)
	var path: Array[Vector3] = []
	const SOLE: Array[Vector2] = [Vector2(0, -0.5), Vector2(0.11, -0.46), Vector2(0.18, -0.33), Vector2(0.185, -0.18), Vector2(0.14, -0.02), Vector2(0.115, 0.14), Vector2(0.135, 0.3), Vector2(0.12, 0.43), Vector2(0.0, 0.5),
			Vector2(-0.115, 0.43), Vector2(-0.12, 0.3), Vector2(-0.09, 0.14), Vector2(-0.12, -0.05), Vector2(-0.165, -0.2), Vector2(-0.15, -0.36), Vector2(-0.08, -0.47), Vector2(0, -0.5)]
	for spot: Vector2 in SOLE:
		path.append(at + turned * Vector3(spot.x * long, 0.003, spot.y * long))
	made.tube(path, 0.0035, INK, 4)
	made.tube([at + turned * Vector3(-0.125 * long, 0.003, 0.2 * long), at + turned * Vector3(0.13 * long, 0.003, 0.2 * long)], 0.003, INK, 4)
	var flat := Vector3(-90, rad_to_deg(yaw), 0)
	made.text(who, 0.045 if who.length() < 6 else 0.032, at + turned * Vector3(0, 0.005, 0.68 * long), INK, "round", flat)
	made.text(year, 0.036, at + turned * Vector3(0, 0.005, 0.86 * long), INK, "round", flat)
