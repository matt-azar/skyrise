extends Prop
## Newspapers on sticks, as a café keeps them. The words are in
## data/documents/restaurant_bar.json.

const PAPERS: Array[String] = ["paper_exposition", "paper_nothing", "paper_weather"]


func _ready() -> void:
	for i: int in PAPERS.size():
		var paper := Document.new()
		paper.name = "Paper%d" % (i + 1)
		paper.text = "restaurant_bar/" + PAPERS[i]
		paper.lying = false
		add_child(paper)
		var size := paper.size()
		paper.position = Vector3(0, 1.62 - i * 0.12 - size.y / 2.0, 0.085 + i * 0.045)
		var sheet := paper.get_node(^"Paper") as Node3D # The stick goes along when it is read.
		var y := size.y / 2.0 + 0.004
		tube([Vector3(-0.25, y, 0), Vector3(0.25, y, 0)], 0.0075, "#7a4a26 r0.5", sheet)
		ball(0.013, Vector3(0.26, y, 0), "#7a4a26 r0.5", sheet)
		ball(0.013, Vector3(-0.26, y, 0), "#7a4a26 r0.5", sheet)
	Blocks.light_from_probes(self)
