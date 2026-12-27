extends Prop
## A Book of Hours, open on a reading desk: real pages painted in Flanders about 1500 for Queen
## Isabella of Spain. A and D turn the pages.

const SHEET := "res://art/textures/cathedral_cloister/hours.webp"
const NOTES: Array[String] = [
	"Christ as Savior of the World.",
	"The prayer begins “Salve sancta facies,” which means “Hail, holy face.”",
	"The Nativity.",
	"The prayers for six in the morning, called Prime.",
	"An angel tells the shepherds that Christ is born.",
	"The prayers for nine in the morning, called Terce.",
	"The Virgin Mary with the infant Jesus.",
	"The prayer begins “Obsecro te,” which means “I beseech you.” It is addressed to Mary.",
]

var page := 0 # Which pair is open

var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: MeshInstance3D
var _station: PropStation
var _busy := false


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.box(Vector3(0.42, 0.012, 0.3), Vector3(0, 0.026, 0), "#4a2c1e r0.6")
	for side: float in [-1.0, 1.0]:
		for i: int in 4: # The leaves, in a few loose bundles
			made.box(Vector3(0.196 - i * 0.0016, 0.0064, 0.276 - 0.002 * (i % 2)), Vector3(side * (0.0985 - i * 0.0008), 0.0355 + i * 0.0067, 0), ["#cdbf9b r0.95", "#c2b28b r0.95"][i % 2])
	part(made.build(), Vector3.ZERO)
	_left = _page(0.0, 0.5)
	_right = _page(0.5, 1.0)
	_leaf = _sheet()
	_leaf.hide()
	_station = station("Read the Book of Hours", "A and D  Turn the page     Esc  Leave it open", Vector3(0.42, 0.1, 0.3), Vector3(0, 0.05, 0), Vector3(0, 0.44, 0.15), Vector3(0, 0.05, 0.005))
	_station.pressed.connect(_pressed)
	_station.began.connect(_say)
	_show()


## One of the two pages that lie open.
func _page(from: float, to: float) -> MeshInstance3D:
	return part(CathedralNaveLeaves.leaves(Vector2(0.384, 0.27), _paper(), 0.0605, 0.8, from, to), Vector3.ZERO)


func _paper() -> StandardMaterial3D:
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.85
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.uv1_scale = Vector3(0.25, 0.5, 1)
	paper.albedo_texture = load(SHEET) as Texture2D
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.1
	return paper


## The leaf in the air.
func _sheet() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.19, 0.267)
	quad.material = _paper()
	return part(quad, Vector3.ZERO)


func _paint(on: MeshInstance3D, number: int) -> void:
	var paper := on.mesh.surface_get_material(0) as StandardMaterial3D
	paper.uv1_offset = Vector3(number % 4 * 0.25, number / 4 * 0.5, 0)


func _show() -> void:
	_paint(_left, page * 2)
	_paint(_right, page * 2 + 1)


func _say() -> void:
	Captions.say(self, NOTES[page * 2] + "\n" + NOTES[page * 2 + 1], 8.0)


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)


func turn(way: int) -> void:
	var to := page + way
	if _busy or to < 0 or to > 3:
		return
	_busy = true
	sound("page", Vector3.UP * 0.05, -8.0)
	# The leaf in the air shows the page it leaves, and past the middle the one it brings.
	var from_right := way > 0
	_paint(_leaf, page * 2 + (1 if from_right else 0))
	_leaf.show()
	if from_right:
		_paint(_right, to * 2 + 1)
	else:
		_paint(_left, to * 2)
	var brought := to * 2 + (0 if from_right else 1)
	var swap := [false]
	var lift := create_tween()
	lift.tween_method(func(t: float) -> void:
		var a := lerpf(0.0, PI, t) if from_right else lerpf(PI, 0.0, t)
		if t > 0.5 and not swap[0]:
			swap[0] = true
			_paint(_leaf, brought)
		var over := a > PI / 2.0
		_leaf.position = Vector3(cos(a) * 0.097, 0.064 + sin(a) * 0.097, 0)
		_leaf.rotation = Vector3(-PI / 2.0, 0, 0)
		_leaf.basis = Basis(Vector3.BACK, a - PI if over else a) * _leaf.basis, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	await lift.finished
	page = to
	_leaf.hide()
	_show()
	_busy = false
	if _station.in_use():
		_say()


func capture() -> Dictionary:
	return {"page": page}


func restore(state: Dictionary) -> void:
	page = clampi(int(state.get("page", 0)), 0, 3)
	_show()
