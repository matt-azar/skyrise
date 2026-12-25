class_name HospitalFrontChart
extends OfficePaper
## The visitor's chart on a clipboard, to carry about. It shows what has been
## written since, every time it is read.

const NAME := "hospital_chart"


static func clipboard() -> Held:
	var held := Held.new(NAME, "Your chart", Vector3(0.25, 0.02, 0.36))
	held.verb = "Read"
	held.mass = 0.3
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.18, 0)), Vector3(0.2, -0.26, -0.46))
	board(held)
	var chart := HospitalFrontChart.new()
	chart._data = {"size": [0.23, 0.33], "style": "typed", "paper": "f0ead6", "pages": [[]]}
	chart.position.y = 0.008
	held.add_child(chart)
	held.on_use = func(player: Player) -> void: chart.use(player)
	return held


## The board under the paper: birch, with a steel clip.
static func board(parent: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.25, 0.008, 0.36), 0.003, Vector3(0, 0.004, 0), HospitalFront.BIRCH)
	made.rounded(Vector3(0.11, 0.012, 0.035), 0.005, Vector3(0, 0.014, -0.163), HospitalFront.STEEL)
	made.cylinder(0.009, 0.09, Vector3(0, 0.022, -0.176), HospitalFront.STEEL, Vector3(0, 0, 90), 10)
	HospitalFront.still(parent, made)


func _enter_tree() -> void:
	_data = HospitalFront.chart_doc(self)


func use(by: Player) -> void:
	_data = HospitalFront.chart_doc(self)
	_page = 0
	_draw_page()
	super(by)
