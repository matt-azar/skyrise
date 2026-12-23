extends Prop
## A six-sided lantern on an iron rod. The origin is the hook in the ceiling, so
## in floor data its `y` is the height of the ceiling. The light it seems to
## give is a baked one from the floor's data.

@export var chain := 0.6

const RADIUS := 0.1
const TALL := 0.26


func _ready() -> void:
	part(_body(), Vector3(0, -chain, 0))
	var rod: Array[Array] = [[Ironwork.rod(Vector3.ZERO, Vector3(0, -chain, 0), 0.005, Ironwork.IRON, 6), Vector3.ZERO],
			[Ironwork.spun([Vector2(0, -0.03), Vector2(0.02, -0.028), Vector2(0.05, -0.006), Vector2(0.05, 0)], Ironwork.IRON), Vector3.ZERO]]
	var rings := int(chain / 0.25)
	for i: int in rings:
		rod.append([Shapes.sphere(Vector3(0.022, 0.03, 0.022), Blocks.material(Ironwork.IRON), 8), Vector3(0, -chain * (i + 1) / (rings + 1), 0)])
	part(Ironwork.join(rod, "lantern rod %.2f" % chain), Vector3.ZERO)


## The lantern, hanging from its ring at the origin.
static func _body() -> ArrayMesh:
	const KEY := "lantern"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var iron := Ironwork.IRON
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.02, -0.03), Vector2(0.03, -0.05), Vector2(0.05, -0.06), Vector2(0.055, -0.075),
				Vector2(RADIUS + 0.03, -0.12), Vector2(RADIUS + 0.03, -0.13), Vector2(0, -0.125)], Ironwork.COPPER, 6), Vector3.ZERO],
		[Ironwork.spun([Vector2(0, -0.135 - TALL), Vector2(RADIUS + 0.02, -0.135 - TALL), Vector2(RADIUS + 0.02, -0.15 - TALL), Vector2(0.05, -0.175 - TALL),
				Vector2(0.014, -0.19 - TALL), Vector2(0.018, -0.205 - TALL), Vector2(0, -0.225 - TALL)], iron, 6), Vector3.ZERO],
		[Shapes.sphere(Vector3(0.075, 0.13, 0.075), Blocks.material("#ffd9a0 g3.2"), 12), Vector3(0, -0.13 - TALL * 0.52, 0)],
		[Ironwork.spun([Vector2(0.03, -0.135 - TALL), Vector2(0.03, -0.1 - TALL), Vector2(0, -0.1 - TALL)], Ironwork.BRASS, 12), Vector3.ZERO],
	]
	for i: int in 6:
		var way := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0))
		var next := Vector3(sin(TAU * (i + 1) / 6.0), 0, cos(TAU * (i + 1) / 6.0))
		var top := Vector3(0, -0.125, 0)
		var foot := Vector3(0, -0.135 - TALL, 0)
		pieces.append([Ironwork.rod(top + way * RADIUS * 1.15, foot + way * RADIUS, 0.006, iron, 6), Vector3.ZERO])
		pieces.append([Ironwork.rod(foot + way * RADIUS + Vector3.UP * 0.045, foot + next * RADIUS + Vector3.UP * 0.045, 0.004, iron, 5), Vector3.ZERO])
		# Panes, faintly lit.
		var middle := (way + next) / 2.0
		var pane := Ironwork.box(Vector3(RADIUS * 0.98, TALL, 0.002), 0.0, "#ffe2b4 r0.2 g0.5 a0.16")
		pieces.append([pane, Transform3D(Basis(Vector3.UP, atan2(middle.x, middle.z)), middle * RADIUS + Vector3(0, -0.13 - TALL / 2.0, 0))])
	return Ironwork.join(pieces, KEY)
