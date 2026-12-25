class_name RomeCaesarSupper
extends Prop
## The dish in the middle of the table, for sharing: bread, figs, olives and a bowl of fruit.

const SAID: Dictionary[String, Array] = {
	"bread": ["The bread is scored into eight pieces.", "The bread is still warm.", "There is one piece left."],
	"figs": ["The figs are from Tusculum.", "The figs are very good.", "That was the last fig."],
	"olives": ["The stones go in the little dish.", "The olives are salty.", "The olives are salty."],
}

var eaten: Dictionary[String, int] = {"bread": 0, "figs": 0, "olives": 0}

var _pieces: Dictionary[String, Array] = {"bread": [], "figs": [], "olives": []}


func _ready() -> void:
	for slice: ArrayMesh in RomeCaesarSupper.slices(RomeFinds.mesh("loaf_round"), 8):
		var wedge := pivot(Vector3(-0.21, 0.7245, 0.1))
		part(slice, Vector3.ZERO, wedge)
		_pieces.bread.append(wedge)
	for i: int in 8: # Two on top of a ring of six
		var a := TAU * i / 6.0
		var fig := pivot(Vector3(0.21 + cos(a) * 0.047, 0.737, 0.15 + sin(a) * 0.047) if i > 1 else Vector3(0.195 + 0.035 * i, 0.777, 0.15))
		fig.rotation = Vector3(0.35 * sin(a), i * 1.7, -0.35 * cos(a))
		part(RomeFinds.mesh("fig"), Vector3.ZERO, fig)
		_pieces.figs.append(fig)
	for i: int in 14:
		var out := 0.011 * sqrt(i)
		var olive := pivot(Vector3(0.02 + cos(i * 2.4) * out, 0.7415 + 0.2 * out, 0.33 + sin(i * 2.4) * out))
		part(Shapes.sphere(Vector3(0.018, 0.014, 0.014), Blocks.material("#4d5a26 r0.35" if i % 3 else "#2b2030 r0.35"), 8), Vector3.ZERO, olive)
		_pieces.olives.append(olive)
	handle("Tear off some bread", Vector3(0.26, 0.12, 0.26), Vector3(-0.21, 0.77, 0.12), func(_player: Player) -> void: eat("bread"))
	handle("Eat a fig", Vector3(0.2, 0.14, 0.2), Vector3(0.21, 0.77, 0.16), func(_player: Player) -> void: eat("figs"))
	handle("Try an olive", Vector3(0.14, 0.1, 0.12), Vector3(0.02, 0.77, 0.32), func(_player: Player) -> void: eat("olives"))
	remember()
	_show()


func eat(what: String) -> void:
	var left := _pieces[what].size() - eaten[what]
	if left <= (1 if what == "bread" else 0):
		eaten[what] = 0
		Captions.say(self, SAID.bread[2] if what == "bread" else "The dish has been filled again.", 3.6)
		_refill()
		return
	eaten[what] += 1
	sound("rome_caesar_bite", Vector3(0, 0.8, 0.1), -10.0, randf_range(0.9, 1.1))
	var lines: Array = SAID[what]
	if eaten[what] <= 2:
		Captions.say(self, lines[eaten[what] - 1], 3.0)
	elif eaten[what] == 8 and what == "figs":
		Captions.say(self, lines[2], 3.0)
	_show()


func _refill() -> void:
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, Vector3(0, 0.8, 0.15), _show)
	else:
		_show()


func _show() -> void:
	for what: String in _pieces:
		for i: int in _pieces[what].size():
			(_pieces[what][i] as Node3D).visible = i >= eaten[what]


func capture() -> Dictionary:
	return {"eaten": eaten}


func restore(state: Dictionary) -> void:
	var old: Dictionary = state.get("eaten", {})
	for what: String in eaten:
		eaten[what] = clampi(int(old.get(what, 0)), 0, _pieces[what].size())
	_show()


## Cuts a loaf into equal wedges, with crumb on the cut sides. It has to be about as round as it is wide.
static func slices(loaf: Mesh, count: int) -> Array[ArrayMesh]:
	var arrays := loaf.surface_get_arrays(0)
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var spots := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	var order := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	var heart := Vector3(0, loaf.get_aabb().size.y * 0.45, 0)
	var step := TAU / count
	var made: Array[ArrayMesh] = []
	for piece: int in count:
		var crust := SurfaceTool.new()
		var crumb := SurfaceTool.new()
		crust.begin(Mesh.PRIMITIVE_TRIANGLES)
		crumb.begin(Mesh.PRIMITIVE_TRIANGLES)
		# The two cuts, facing out of the wedge.
		var first := piece * step
		var last := first + step
		var cuts: Array[Vector3] = [Vector3(sin(first), 0, -cos(first)), Vector3(-sin(last), 0, cos(last))]
		for t: int in range(0, order.size(), 3):
			var shape: Array[Array] = []
			for k: int in 3:
				var at := order[t + k]
				shape.append([points[at], normals[at], spots[at]])
			for cut: Vector3 in cuts:
				shape = _cut(shape, cut)
			if shape.size() < 3:
				continue
			for k: int in range(1, shape.size() - 1):
				for corner: Array in [shape[0], shape[k], shape[k + 1]] as Array[Array]:
					crust.set_normal(corner[1] as Vector3)
					crust.set_uv(corner[2] as Vector2)
					crust.add_vertex(corner[0] as Vector3)
			for cut: Vector3 in cuts: # Every edge along a cut is joined to the heart of the loaf.
				for k: int in shape.size():
					var a := shape[k][0] as Vector3
					var b := shape[(k + 1) % shape.size()][0] as Vector3
					if absf(a.dot(cut)) > 0.00001 or absf(b.dot(cut)) > 0.00001:
						continue
					var turned := (a - heart).cross(b - heart).dot(cut) > 0.0
					var side: Array[Vector3] = [heart, b if turned else a, a if turned else b]
					for corner: Vector3 in side:
						crumb.set_normal(cut)
						crumb.add_vertex(corner)
		var wedge := crust.commit()
		wedge.surface_set_material(0, loaf.surface_get_material(0))
		crumb.commit(wedge)
		wedge.surface_set_material(1, Blocks.material("#dcc695 r0.95"))
		made.append(wedge)
	return made


## What is left of a shape behind a cut through the middle. Corners are [point, normal, place in the picture].
static func _cut(shape: Array[Array], cut: Vector3) -> Array[Array]:
	var left: Array[Array] = []
	for k: int in shape.size():
		var a := shape[k]
		var b := shape[(k + 1) % shape.size()]
		var da := (a[0] as Vector3).dot(cut)
		var db := (b[0] as Vector3).dot(cut)
		if da <= 0.0:
			left.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			var share := da / (da - db)
			left.append([(a[0] as Vector3).lerp(b[0] as Vector3, share), (a[1] as Vector3).lerp(b[1] as Vector3, share).normalized(), (a[2] as Vector2).lerp(b[2] as Vector2, share)])
	return left
