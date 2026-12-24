extends PenthouseRoom
## Dressers, nightstands, tables and washstands: drawers and cupboard doors with
## something in each. The still parts are the prop's boxes.

@export var layout := "nightstand"

## Each drawer: middle of its front, size, line on opening, what is inside.
const LAYOUTS: Dictionary[String, Array] = {
	"nightstand": [
		[Vector3(0, 0.44, 0.2), Vector3(0.44, 0.13, 0.3), "Matches, a pencil, and a list of numbers, each a little smaller than the last.", "matches"],
		[Vector3(0, 0.28, 0.2), Vector3(0.44, 0.15, 0.3), "Candles, for when the power goes. It never has.", "candles"],
	],
	"nightstand_far": [
		[Vector3(0, 0.44, 0.2), Vector3(0.44, 0.13, 0.3), "Empty, and lined with fresh paper.", "paper"],
		[Vector3(0, 0.28, 0.2), Vector3(0.44, 0.15, 0.3), "Empty too. This side is being kept.", "paper"],
	],
	"nightstand_guest": [
		[Vector3(0, 0.44, 0.2), Vector3(0.44, 0.13, 0.3), "Lavender, writing paper and a new pencil.", "stationery"],
		[Vector3(0, 0.28, 0.2), Vector3(0.44, 0.15, 0.3), "A pair of slippers, still in tissue.", "tissue"],
	],
	"dresser": [
		[Vector3(-0.38, 0.8, 0.25), Vector3(0.72, 0.19, 0.36), "Gloves. Nine left hands.", "gloves"],
		[Vector3(0.38, 0.8, 0.25), Vector3(0.72, 0.19, 0.36), "Handkerchiefs, ironed into quarters. A.V., A.V., A.V.", "squares"],
		[Vector3(-0.38, 0.575, 0.25), Vector3(0.72, 0.22, 0.36), "Sweaters, and a cake of cedar.", "sweaters"],
		[Vector3(0.38, 0.575, 0.25), Vector3(0.72, 0.22, 0.36), "Shirts, folded by somebody with time.", "shirts"],
		[Vector3(-0.38, 0.32, 0.25), Vector3(0.72, 0.25, 0.36), "Spare blankets.", "blankets"],
		[Vector3(0.38, 0.32, 0.25), Vector3(0.72, 0.25, 0.36), "Light bulbs. Dozens. One has been used.", "bulbs"],
	],
	"dresser_guest": [
		[Vector3(-0.38, 0.8, 0.25), Vector3(0.72, 0.19, 0.36), "Empty, for Ivy.", "paper"],
		[Vector3(0.38, 0.8, 0.25), Vector3(0.72, 0.19, 0.36), "One glove, right hand.", "glove"],
		[Vector3(-0.38, 0.575, 0.25), Vector3(0.72, 0.22, 0.36), "Empty, for Ivy.", "paper"],
		[Vector3(0.38, 0.575, 0.25), Vector3(0.72, 0.22, 0.36), "Towels, tied with ribbon.", "squares"],
		[Vector3(-0.38, 0.32, 0.25), Vector3(0.72, 0.25, 0.36), "Blankets, in case it is cold up here.", "blankets"],
		[Vector3(0.38, 0.32, 0.25), Vector3(0.72, 0.25, 0.36), "Empty. Something has been lifted out lately. The paper is creased.", "paper"],
	],
	"vanity": [
		[Vector3(-0.47, 0.63, 0.2), Vector3(0.32, 0.13, 0.3), "Powder, combs, and a ticket stub for two.", "powder"],
		[Vector3(0.47, 0.63, 0.2), Vector3(0.32, 0.13, 0.3), "Collar pins and cuff links. All of them are pairs.", "links"],
		[Vector3(-0.47, 0.47, 0.2), Vector3(0.32, 0.17, 0.3), "Silk scarves, rolled.", "scarves"],
		[Vector3(0.47, 0.47, 0.2), Vector3(0.32, 0.17, 0.3), "An empty box that held a necklace.", "case"],
	],
	"writing": [
		[Vector3(0, 0.67, 0.24), Vector3(0.6, 0.09, 0.34), "Drafts.", "drafts"],
	],
	"washstand": [
		[Vector3(-0.55, 0.62, 0.27), Vector3(0.5, 0.14, 0.36), "Soap, eleven cakes.", "soap"],
		[Vector3(0, 0.62, 0.27), Vector3(0.5, 0.14, 0.36), "Combs, cotton and a spare toothbrush, labeled Ivy.", "powder"],
		[Vector3(0.55, 0.62, 0.27), Vector3(0.5, 0.14, 0.36), "Face towels, warm from the pipes.", "squares"],
	],
}


func _ready() -> void:
	remember()
	for row: Array in LAYOUTS[layout]:
		_fill(drawer(row[0], row[1], "the drawer", row[2]), row[3], row[1])
		await FloorManager.breathe(self)


func _fill(inside: Node3D, what: String, size: Vector3) -> void:
	var half := size.x / 2.0 - 0.05
	match what:
		"matches":
			rounded(Vector3(0.05, 0.016, 0.035), 0.003, Vector3(-0.1, 0.008, 0.05), "#8a3c28 r0.8", inside)
			var pencil := cylinder(0.0035, 0.15, Vector3(0.03, 0.004, 0.08), "#c8a050 r0.5", inside)
			pencil.rotation = Vector3(PI / 2, 0.9, 0)
			_document(inside, "numbers", Vector3(0.08, 0.003, 0.02), 12.0)
		"candles":
			for i: int in 6:
				var candle := cylinder(0.011, 0.2, Vector3(-0.12 + i * 0.03, 0.011, 0), "#efe4c8 r0.5", inside)
				candle.rotation.x = PI / 2
			rounded(Vector3(0.09, 0.03, 0.12), 0.012, Vector3(0.12, 0.015, 0.03), "pent_brass", inside)
		"paper":
			box(Vector3(size.x - 0.05, 0.001, size.z - 0.04), Vector3.ZERO, "#cfc4a4 r0.9", inside)
		"stationery":
			for i: int in 3:
				box(Vector3(0.14, 0.003, 0.2), Vector3(-0.09, 0.002 + i * 0.003, 0), "#ece2ca r0.9", inside).rotation.y = 0.04 * i
			rounded(Vector3(0.09, 0.035, 0.08), 0.017, Vector3(0.1, 0.018, 0.04), "#8a7ca0 r0.95", inside)
			var pencil := cylinder(0.0035, 0.17, Vector3(0.03, 0.004, 0.02), "pent_velvet", inside)
			pencil.rotation.x = PI / 2
		"tissue":
			part(draped(Vector2(0.26, 0.2), 0.02, 0.02, 0.012, cloth("#ddd6c6 r0.9"), 2.0, 16), Vector3(0, 0.03, 0), inside)
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.085, 0.04, 0.22), 0.02, Vector3(side * 0.05, 0.045, 0.0), "pent_rust", inside)
		"gloves":
			for i: int in 9:
				_glove(inside, Vector3(lerpf(-half + 0.04, half - 0.04, i / 8.0), 0.012, 0.0), ["leather", "#c8b48c r0.8", "#26262a r0.6"][i % 3])
		"glove":
			_glove(inside, Vector3(0, 0.012, 0), "leather")
		"squares":
			for i: int in 3:
				for j: int in 4:
					rounded(Vector3(0.13, 0.014, 0.13), 0.005, Vector3((i - 1) * minf(0.2, half * 0.7), 0.008 + j * 0.015, 0.01 * (j % 2)), "pent_cream" if i != 1 else "#d8d2c2 r0.9", inside)
		"sweaters", "shirts", "blankets":
			var paints: Array = {"sweaters": ["pent_rust", "pent_velvet", "#6a6458 r1"], "shirts": ["#e6e0d2 r0.9", "#d2d6d4 r0.9", "pent_cream"], "blankets": ["pent_cream", "pent_velvet", "pent_cream"]}[what]
			for i: int in 2:
				for j: int in 3:
					rounded(Vector3(0.29, 0.04, 0.27), 0.018, Vector3((i - 0.5) * 0.32, 0.02 + j * 0.041, 0.004 * j), paints[(i + j) % 3], inside)
		"bulbs":
			for i: int in 6:
				for j: int in 3:
					var at := Vector3((i - 2.5) * 0.1, 0.035, (j - 1) * 0.09)
					ball(0.03, at, "#e8e4d4 r0.1" if i != 4 or j != 2 else "#35302a r0.2", inside)
					cylinder(0.013, 0.03, at + Vector3(0, 0.035, 0), "pent_brass", inside)
		"powder":
			cylinder(0.035, 0.03, Vector3(-0.07, 0.015, 0), "#cdb48e r0.4", inside)
			ball(0.012, Vector3(-0.07, 0.035, 0), "pent_brass", inside)
			for i: int in 2:
				rounded(Vector3(0.14, 0.006, 0.026), 0.002, Vector3(0.05, 0.004, -0.04 + i * 0.05), "#3a2a20 r0.3", inside).rotation.y = 0.2 - i * 0.5
			box(Vector3(0.05, 0.001, 0.03), Vector3(0.05, 0.001, 0.09), "#d8b890 r0.9", inside)
		"links":
			for i: int in 5:
				for side: float in [-1.0, 1.0]:
					ball(0.006, Vector3((i - 2) * 0.045 + side * 0.009, 0.014, -0.05 + 0.05 * (i % 3)), "pent_brass" if i % 2 else "#24463e r0.1", inside)
			box(Vector3(0.24, 0.008, 0.2), Vector3(0, 0.004, 0), "pent_velvet", inside)
		"scarves":
			for i: int in 5:
				var roll := cylinder(0.022, 0.2, Vector3((i - 2) * 0.05, 0.022, 0), ["pent_rust", "pent_cream", "#24463e r0.5", "#b08a4a r0.5", "#1c2224 r0.5"][i], inside)
				roll.rotation.x = PI / 2
		"case":
			rounded(Vector3(0.2, 0.03, 0.18), 0.008, Vector3(0, 0.015, 0), "leather", inside)
			rounded(Vector3(0.17, 0.004, 0.15), 0.002, Vector3(0, 0.032, 0), "pent_cream", inside)
		"drafts":
			for i: int in 4:
				box(Vector3(0.2, 0.001, 0.26), Vector3(-0.12 + 0.02 * i, 0.001 + i * 0.001, 0), "#e8dfc8 r0.9", inside).rotation.y = 0.1 - 0.07 * i
			_document(inside, "drafts", Vector3(0.12, 0.006, 0.0), -6.0)
		"soap":
			for i: int in 11:
				rounded(Vector3(0.075, 0.026, 0.05), 0.011, Vector3((i % 5 - 2) * 0.085, 0.014 + 0.0 * i, (i / 5 - 1) * 0.07), ["#dcd2b4 r0.4", "#a9bfa8 r0.4"][i % 2], inside)
	var paper := inside.get_node_or_null(^"Document") as Node3D
	if paper != null:
		inside.remove_child(paper)
	merge_parts(inside)
	if paper != null:
		inside.add_child(paper)


func _document(inside: Node3D, id: String, at: Vector3, turn: float) -> void:
	var paper := Document.new()
	paper.name = "Document"
	paper.text = "penthouse_bedroom/" + id
	paper.position = at
	paper.rotation_degrees.y = turn
	inside.add_child(paper)
	# Only to be read when it can be seen.
	inside.visibility_changed.connect(func() -> void: paper.enabled = inside.is_visible_in_tree())
	paper.enabled = false


func _glove(inside: Node3D, at: Vector3, paint: String) -> void:
	rounded(Vector3(0.05, 0.014, 0.11), 0.007, at, paint, inside)
	for finger: int in 4:
		rounded(Vector3(0.011, 0.012, 0.06), 0.005, at + Vector3(-0.019 + finger * 0.0128, 0, 0.078), paint, inside)
	rounded(Vector3(0.012, 0.012, 0.05), 0.005, at + Vector3(0.032, 0, 0.03), paint, inside).rotation.y = 0.5
