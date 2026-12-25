class_name D88Finds
extends Prop
## What stands along the shore and works. A silver bowl, struck, sends its ring over the whole pond. The rings
## of a small armillary turn the great ones behind the gate. A feather goes wherever a breath takes it. And
## Justinian's book of laws, from which he "took the useless and redundant": touch its pages, and they go.

const BOWL := Vector2(234, 20.1) # Where each stands: by the compass, and from the middle.
const ARMILLARY := Vector2(122, 20.6)
const FEATHER := Vector2(300, 20.8)
const LAWS := Vector2(0, 21.6)
const DOWN := 0.6 # How the desk leans, in radians.
const FLIGHT := 15.0
const KEPT: Array[String] = ["honeste vivere,", "alterum non laedere,", "suum cuique tribuere."]
# The beginning of his Institutes.
const LINES: Array[String] = ["Imperatoriam maiestatem non solum armis", "decoratam, sed etiam legibus oportet esse", "armatam, ut utrumque tempus et bellorum", "et pacis recte possit gubernari et princeps",
	"Romanus victor existat non solum in", "hostilibus proeliis, sed etiam per legitimos", "tramites calumniantium iniquitates", "expellens, et fiat tam iuris religiosissimus", "quam victis hostibus triumphator.",
	"Iustitia est constans et perpetua voluntas", "ius suum cuique tribuens. Iuris prudentia", "est divinarum atque humanarum rerum", "notitia, iusti atque iniusti scientia.", "Iuris praecepta sunt haec:"]

var _pond: D88Pond
var _outer: Node3D
var _inner: Node3D
var _bowl: Node3D
var _feather: Node3D
var _flying := -1.0
var _breath_way := 0.0
var _book: Node3D
var _hinge: Node3D
var _read: Interactable
var _useless: Array[Label3D] = []
var _kept: Array[Label3D] = []
var _state := 0 # Of the book: shut, open, or cleared.
var _busy := false
var _spinning := false


func _ready() -> void:
	_pond = D88Pond.of(self)
	_set_bowl()
	_set_armillary()
	_set_feather()
	_set_laws()
	set_process(false)


func _stand(where: Vector2, turned := 0.0) -> Node3D:
	var foot := Node3D.new()
	foot.transform = D88Pond.facing(where.x, where.y, 0.0, 1.0, turned)
	add_child(foot)
	return foot


func _show(part_: String, at: Vector3, under: Node3D) -> MeshInstance3D:
	return _pond.show_piece(_pond.piece("d88_things", part_), Transform3D(Basis.IDENTITY, at), _pond.paint("things", {"loose": true}), under)


func _post(under: Node3D, r: float, high: float) -> void:
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = high
	solid.shape = shape
	add_child(solid)
	solid.position = under.position + Vector3.UP * high / 2.0


func _set_bowl() -> void:
	var foot := _stand(BOWL)
	_show("bowl_foot", Vector3.ZERO, foot)
	_bowl = pivot(Vector3(0, 0.86, 0), foot)
	_show("bowl", Vector3.ZERO, _bowl)
	_post(foot, 0.24, 1.1)
	handle("Strike", Vector3(0.62, 0.3, 0.62), Vector3(0, 0.98, 0), _strike, foot)


func _strike(_player: Player) -> void:
	var from := D88Pond.at(BOWL.x, BOWL.y)
	sound("d88_bowl", from + Vector3.UP, -3.0)
	_pond.ring(from, 3.4)
	var tween := create_tween()
	for i: int in 9:
		tween.tween_property(_bowl, "rotation", Vector3(0.05, 0, 0.03) * pow(0.62, i) * (1 if i % 2 else -1), 0.07)
	for i: int in 3:
		get_tree().create_timer(1.1 * (i + 1)).timeout.connect(_pond.ring.bind(from, 1.6 - 0.45 * i))


func _set_armillary() -> void:
	var foot := _stand(ARMILLARY)
	_show("armillary_foot", Vector3.ZERO, foot)
	_outer = pivot(Vector3(0, 1.36, 0), foot)
	_outer.rotation.z = 0.41
	_show("armillary_outer", Vector3.ZERO, _outer)
	_inner = pivot(Vector3.ZERO, _outer)
	_show("armillary_inner", Vector3.ZERO, _inner)
	_post(foot, 0.3, 1.8)
	handle("Turn", Vector3(1.1, 1.1, 1.1), Vector3(0, 1.36, 0), _spin, foot)


func _spin(_player: Player) -> void:
	if _spinning:
		return
	_spinning = true
	sound("d88_turn", D88Pond.at(ARMILLARY.x, ARMILLARY.y, 1.4), -6.0)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_outer, "rotation:y", _outer.rotation.y + 1.2, 5.0)
	tween.tween_property(_inner, "rotation:y", _inner.rotation.y - 5.2, 5.0)
	tween.tween_property(_inner, "rotation:z", _inner.rotation.z + 0.9, 5.0)
	tween.tween_property(_pond, "heaven", _pond.heaven + 1.05, 6.0)
	tween.chain().tween_callback(func() -> void: _spinning = false)


func _set_feather() -> void:
	var foot := _stand(FEATHER)
	_show("feather_foot", Vector3.ZERO, foot)
	_feather = pivot(D88Pond.at(FEATHER.x, FEATHER.y, 1.05))
	_show("feather", Vector3.ZERO, _feather)
	_feather.rotation.y = 0.7
	_post(foot, 0.22, 1.05)
	handle("Blow", Vector3(0.6, 0.35, 0.6), Vector3(0, 1.1, 0), _blow, foot)


func _blow(player_: Player) -> void:
	if _flying >= 0.0:
		return
	_flying = 0.0
	_breath_way = player_.global_rotation.y if player_.camera == null else player_.camera.global_rotation.y
	sound("d88_breath", D88Pond.at(FEATHER.x, FEATHER.y, 1.1), -10.0)
	set_process(true)


## It rises over the pond, rocks from side to side, nearly touches the water, and is carried back.
func _process(delta: float) -> void:
	_flying += delta
	var t := clampf(_flying / FLIGHT, 0.0, 1.0)
	var home := D88Pond.at(FEATHER.x, FEATHER.y, 1.05)
	var way := D88Pond.at(FEATHER.x, -1.0).rotated(Vector3.UP, 0.4 * sin(_breath_way))
	var out := sin(t * PI)
	var rock := sin(_flying * 2.1) * out
	var where := home + way * out * 6.5 + way.cross(Vector3.UP) * (rock * 0.55 + sin(t * TAU) * 1.6)
	where.y += 1.5 * sin(minf(t * 2.6, 1.0) * PI) * (1.0 if t < 0.385 else 0.0) + 0.3 * out - 1.45 * smoothstep(0.3, 0.55, t) * (1.0 - smoothstep(0.66, 0.92, t)) + 0.12 * absf(rock)
	if t > 0.56 and t - delta / FLIGHT <= 0.56:
		_pond.ring(where, 0.8)
		sound("d88_touch_3", where, -14.0)
	_feather.position = where
	_feather.rotation = Vector3(rock * 0.7, 0.7 + out * _flying * 0.5, rock * 0.5) * (1.0 if t < 1.0 else 0.0)
	if t >= 1.0:
		_feather.position = home
		_feather.rotation = Vector3(0, 0.7, 0)
		_flying = -1.0
		set_process(false)


# The laws ---------------------------------------------------------------------

func _set_laws() -> void:
	var foot := pivot(D88Pond.at(LAWS.x, LAWS.y)) # Its reader looks north, up at him who made it.
	_show("desk", Vector3.ZERO, foot)
	_post(foot, 0.3, 1.25)
	_book = pivot(Vector3(0, 1.025, 0), foot)
	_book.rotation.x = DOWN
	_book.position += Basis(Vector3.RIGHT, DOWN) * Vector3(-0.21, 0, 0)
	var leaves := _pond.paint("leaves", {"reads": 2, "whole": Vector2.ZERO, "loose": true, "stone": Color("#efe3c4")})
	var under := _show("cover", Vector3(0, 0.014, 0), _book)
	under.rotation.x = PI # Its ornament is outside.
	_pond.show_piece(_leaves(), Transform3D(Basis.IDENTITY, Vector3(0, 0.016, 0)), leaves, _book)
	_hinge = pivot(Vector3(0, 0.05, 0), _book)
	var over := _show("cover", Vector3(0, -0.034, 0), _hinge)
	over.transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -0.034, 0))
	_pond.show_piece(_leaves(), Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.034, 0)), leaves, _hinge)
	_hinge.rotation.z = -PI
	for i: int in LINES.size():
		var left := i < 9
		_useless.append(_line(LINES[i], 0.0135, Vector3(-0.205 if left else 0.205, 0.0, -0.215 + 0.0345 * (i if left else i - 9)), _hinge if left else _book))
	for i: int in KEPT.size():
		_kept.append(_line(KEPT[i], 0.021, Vector3(0.205, 0.0, 0.0 + 0.052 * i), _book))
	_words(false)
	_read = handle("Open", Vector3(1.0, 0.4, 0.7), Vector3(0, 1.12, 0), _turn_book, foot)


func _leaves() -> Mesh:
	var box_ := BoxMesh.new()
	box_.size = Vector3(0.4, 0.034, 0.51)
	var arrays := box_.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i] += Vector3(0.202, 0.017, 0)
	arrays[Mesh.ARRAY_VERTEX] = points
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _line(text: String, high: float, at: Vector3, under: Node3D) -> Label3D:
	var label := words(text, high, at + Vector3.UP * (0.0515 if under == _book else 0.0015), Color("#2a1a10"), "garamond", under)
	label.rotation.x = -PI / 2.0
	label.set_meta("home", label.position)
	return label


func _words(shown: bool) -> void:
	for label: Label3D in _useless + _kept:
		label.visible = shown
	for label: Label3D in _useless:
		label.position = label.get_meta("home")
		label.modulate.a = 1.0
		label.modulate = Color("#2a1a10")
	for label: Label3D in _kept:
		label.modulate = Color("#2a1a10")


func _turn_book(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var here := D88Pond.at(LAWS.x, LAWS.y, 1.2)
	var middle := Vector3(0, 1.025, 0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	match _state:
		0:
			sound("bowling_paper", here, -6.0)
			_words(true)
			tween.tween_property(_hinge, "rotation:z", 0.0, 1.5)
			tween.parallel().tween_property(_book, "position", middle, 1.5)
			_read.prompt = "Touch the page"
		1:
			sound("d88_leave", here, -8.0)
			var dice := RandomNumberGenerator.new()
			dice.seed = 6
			tween.set_parallel()
			for i: int in _useless.size():
				var label := _useless[i]
				var late := 0.17 * i
				tween.tween_property(label, "modulate", Color("#ffce7a"), 0.7).set_delay(late)
				tween.tween_property(label, "position", label.position + Vector3(dice.randf_range(-0.15, 0.15), dice.randf_range(0.5, 0.9), dice.randf_range(-0.3, 0.0)), 2.6).set_delay(late + 0.3).set_ease(Tween.EASE_IN)
				tween.tween_property(label, "modulate:a", 0.0, 1.0).set_delay(late + 1.8)
			for label: Label3D in _kept:
				tween.tween_property(label, "modulate", Color("#a8660f"), 2.0).set_delay(2.4)
			_read.prompt = "Close"
		2:
			sound("bowling_paper", here, -8.0)
			tween.tween_property(_hinge, "rotation:z", -PI, 1.4)
			tween.parallel().tween_property(_book, "position", middle + Vector3(-0.21, 0, 0), 1.4)
			_read.prompt = "Open"
	_state = (_state + 1) % 3
	var after := _state
	tween.chain().tween_callback(func() -> void:
		if after == 0:
			_words(false)
		_busy = false)
