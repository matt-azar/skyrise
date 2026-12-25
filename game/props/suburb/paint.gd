class_name SuburbPaint
extends Prop
## A board of siding samples. Choose one and No. 8 has been painted it by the
## next time anyone looks.

const COLORS: Array[Array] = [["Mint Julep", Color(0.639, 0.804, 0.706)], ["Peach Fuzz", Color(0.93, 0.74, 0.62)], ["Lilac", Color(0.74, 0.69, 0.83)], ["Dove Gray", Color(0.72, 0.73, 0.72)]]
const HOUSE := Vector3(11, 2.5, 8.5) # From the floor's middle.

var chosen := 0

var _ring: MeshInstance3D
var _wet := -1


func _ready() -> void:
	remember()
	rounded(Vector3(1.2, 0.72, 0.03), 0.008, Vector3(0, 1.45, 0.015), "#f3f0e7 r0.6")
	for y: float in [1.075, 1.825]: # A frame round the board.
		rounded(Vector3(1.24, 0.03, 0.045), 0.006, Vector3(0, y, 0.0225), "#f3f0e7 r0.5")
	for x: float in [-0.605, 0.605]:
		rounded(Vector3(0.03, 0.75, 0.045), 0.006, Vector3(x, 1.45, 0.0225), "#f3f0e7 r0.5")
	words("SIDING FOR NO. 8", 0.05, Vector3(0, 1.735, 0.032), Color("#2b2d33"), "sign")
	for i: int in COLORS.size():
		var x := (i - 1.5) * 0.28
		var paint := "#" + (COLORS[i][1] as Color).to_html(false) + " r0.6"
		for k: int in 4:
			var lap := rounded(Vector3(0.22, 0.085, 0.012), 0.003, Vector3(x, 1.3 + 0.08 * k, 0.04), paint)
			lap.rotation.x = -0.09
		words(String(COLORS[i][0]).to_upper(), 0.021, Vector3(x, 1.2, 0.032), Color("#2b2d33"), "sign_light")
		handle("Choose %s" % COLORS[i][0], Vector3(0.24, 0.42, 0.08), Vector3(x, 1.4, 0.05), func(_player: Player) -> void: choose(i)).name = "Chip%d" % i
	_ring = tube([Vector3(-0.125, 1.18, 0.05), Vector3(0.125, 1.18, 0.05)], 0.006, "#b3322c r0.4")
	SuburbTown.of(self).whenever_unseen(self, 3.0, Vector3(0, -50, 0), _paint)
	_put_on(0)


func capture() -> Variant:
	return chosen


func restore(state: Variant) -> void:
	_put_on(clampi(int(state), 0, COLORS.size() - 1))


func choose(i: int) -> void:
	_wet = i
	sound("suburb_brush", Vector3(0, 1.4, 0.1), -6.0)
	_ring.position.x = (i - 1.5) * 0.28


func _paint() -> void:
	if _wet < 0:
		return
	var town := SuburbTown.of(self)
	for corner: Vector3 in [HOUSE, HOUSE + Vector3(0, 0, 4.5), HOUSE + Vector3(0, 0, -4.5), HOUSE + Vector3(4, 0, -4.8)]:
		if town.is_watched((get_parent() as Node3D).to_global(corner)):
			return
	_put_on(_wet)


func _put_on(i: int) -> void:
	chosen = i
	_wet = -1
	_ring.position.x = (i - 1.5) * 0.28
	(Blocks.material("suburb_siding_mint") as ShaderMaterial).set_shader_parameter(&"paint", COLORS[i][1])
