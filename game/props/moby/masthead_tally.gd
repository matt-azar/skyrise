class_name MobyMastheadTally
extends Prop
## A slate by the plank: how many whales of each kind have been raised from the masthead.

const ROWS: Array[Array] = [["sperm", "Sperm"], ["right", "Right"], ["fin", "Fin-back"]]
const CHALK := "#cfcabb r1"

var _marks: MeshInstance3D


func _ready() -> void:
	var art := BowlingAssembly.new()
	art.box(Vector3(0.62, 0.5, 0.02), Vector3(0, 0, 0.01), "#23272a r0.9")
	for q: Array in [[Vector3(0.7, 0.045, 0.035), Vector3(0, 0.27, 0.0175)], [Vector3(0.7, 0.045, 0.035), Vector3(0, -0.27, 0.0175)], [Vector3(0.045, 0.5, 0.035), Vector3(-0.3275, 0, 0.0175)], [Vector3(0.045, 0.5, 0.035), Vector3(0.3275, 0, 0.0175)]]:
		art.box(q[0], q[1], "#6d5a44 r0.85")
	art.text("Raised from the masthead", 0.05, Vector3(0, 0.185, 0.021), CHALK, "serif_bold")
	for i: int in ROWS.size():
		art.text(String(ROWS[i][1]), 0.05, Vector3(-0.175, 0.08 - i * 0.12, 0.021), CHALK, "serif_bold")
	art.tube([Vector3(0.24, -0.25, 0.03), Vector3(0.24, -0.4, 0.035), Vector3(0.245, -0.44, 0.03)], 0.002, "#8f7a55 r0.95", 4)
	art.cylinder(0.007, 0.05, Vector3(0.245, -0.465, 0.03), CHALK, Vector3.ZERO, 8)
	part(art.build(), Vector3.ZERO)
	_marks = part(null, Vector3(0, 0, 0.021))
	var ship := Pequod.of(self)
	if ship != null:
		ship.changed.connect(_show)
		if ship.is_restored:
			FloorManager.when_complete(_show)
		else:
			ship.restored.connect(_show)


func _show() -> void:
	var tally: Dictionary = Pequod.of(self).memory.get("masthead_tally", {})
	var art := BowlingAssembly.new()
	var any := false
	for i: int in ROWS.size():
		var count := int(tally.get(ROWS[i][0], 0))
		var y := 0.075 - i * 0.12
		if count > 25:
			art.text(str(count), 0.07, Vector3(0.1, y, 0), CHALK, "serif_bold")
			any = true
			continue
		for k: int in count: # In fives, with a stroke through.
			var x := -0.05 + (k / 5) * 0.07 + (k % 5) * 0.012
			if k % 5 == 4:
				art.box(Vector3(0.062, 0.004, 0.001), Vector3(x - 0.03, y, 0), CHALK, Vector3(0, 0, 28))
			else:
				art.box(Vector3(0.0042, 0.062, 0.001), Vector3(x, y, 0), CHALK, Vector3(0, 0, -4 + (k * 7 % 5) * 2))
			any = true
	_marks.mesh = art.build() if any else null


func strokes() -> bool:
	return _marks.mesh != null
