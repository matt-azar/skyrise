extends Prop
## Cans of film. The one that matters is on top, and another was taken over by the cook.

const TIN := "#a3a7a8 r0.3 m0.8"

var _film_is_here := true
var _pretzels := 9
var _open := [false, false, false]
var _lids: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _reel: MeshInstance3D
var _knots: Array[MeshInstance3D] = []
var _papers: Array[Document] = []


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	for i: int in 3:
		var at := _place(i)
		var can := LabFilesArt.new()
		can.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.03), Vector2(0.146, 0.03), Vector2(0.146, 0.004), Vector2(0.0, 0.004)], Vector3.ZERO, TIN, Vector3.ZERO, 32)
		part(can.build(), at)
		var lid := pivot(at + Vector3(0, 0.031, 0))
		var top := LabFilesArt.new()
		top.lathe([Vector2(0.153, -0.016), Vector2(0.153, 0.004), Vector2(0.12, 0.007), Vector2(0.0, 0.007)], Vector3.ZERO, TIN, Vector3.ZERO, 32)
		top.box(Vector3(0.13, 0.001, 0.07), Vector3(0, 0.0078, 0), "#e6dfc9 r0.9")
		top.text(["FILM NO. 1", "NOT FOR SHOWING", "FILM NO. 3?"][i], 0.016, Vector3(0, 0.0086, -0.012), "#26282a r0.7", "typed", Vector3(-90, 0, 0))
		top.text(["You and the Article", "Outtakes", "Dell"][i], 0.02, Vector3(0, 0.0086, 0.014), "#25356b r0.7", "hand", Vector3(-90, 0, 0))
		part(top.build(), Vector3.ZERO, lid)
		_lids.append(lid)
		var use := handle("Open the can", Vector3(0.27, 0.07, 0.3), at + Vector3(0, 0.03, 0), _use.bind(i))
		use.name = "Can%d" % (i + 1)
		_uses.append(use)
	_reel = part(LabFilesProjector.reel_mesh(), _place(0) + Vector3(0, 0.017, 0))
	_reel.rotation.z = PI / 2
	_reel.visibility_range_end = 0
	for i: int in 9:
		var knot := LabFilesArt.new()
		var path: Array[Vector3] = []
		for k: int in 13:
			var a := lerpf(-0.6, TAU - 2.5, k / 12.0)
			path.append(Vector3(cos(a) * 0.022, 0.004 * (k % 3), sin(a) * 0.018))
		knot.tube(path, 0.0045, "#7a4520 r0.4", 6)
		var turn := i * 2.4
		_knots.append(part(knot.build(), _place(2) + Vector3(cos(turn) * 0.022 * (1 + i % 4), 0.01 + (i / 4) * 0.009, sin(turn) * 0.022 * (1 + i % 4))))
		_knots[-1].rotation.y = turn
	for i: int in 3:
		_papers.append(LabFilesKit.document(["film_label", "outtakes", "lunch_tin"][i], _place(i) + [Vector3(0, 0.006, 0), Vector3(0, 0.006, 0), Vector3(0.05, 0.03, 0.05)][i], self, 0.2 * (i - 1)))
	_papers[0].hide() # It is inside the lid.
	_show()


func _place(i: int) -> Vector3:
	return Vector3(-0.29 + i * 0.29, [1.39, 1.39, 0.95][i], 0.02 + 0.02 * (i % 2))


func capture() -> Variant:
	return {"film": _film_is_here, "open": _open, "pretzels": _pretzels}


func restore(state: Variant) -> void:
	_film_is_here = bool(state.film)
	_pretzels = int(state.pretzels)
	for i: int in 3:
		_open[i] = bool(state.open[i])
	_show()


func _use(player: Player, i: int) -> void:
	if not _open[i]:
		_open[i] = true
		sound("lab_files_tin", _place(i), -7.0, 1.0 + 0.1 * i)
	elif i == 0 and _film_is_here:
		var projector := get_parent().get_node_or_null(^"FilesProjector") as LabFilesProjector
		if projector != null and projector.is_loaded: # It was put down somewhere and came back.
			_film_is_here = false
		else:
			_take(player)
	elif i == 0 and Hands.has(self, LabFilesProjector.FILM):
		Hands.of(player).discard()
		_film_is_here = true
		sound("lab_files_thread", _place(0), -9.0)
	elif i == 2 and _pretzels > 0:
		_pretzels -= 1
		sound("bite", _place(2), -10.0)
		Captions.say(self, ["Salty. Fifteen years old, or this morning's.", "Another.", "They are good pretzels."][_pretzels % 3])
	else:
		_open[i] = false
		sound("lab_files_tin", _place(i), -9.0, 0.85)
		if i == 0 and not _film_is_here: # Nobody can lose the only copy.
			var projector := get_parent().get_node_or_null(^"FilesProjector") as LabFilesProjector
			if projector != null and not projector.is_loaded:
				_film_is_here = true
	_show()


func _take(player: Player) -> void:
	_film_is_here = false
	var art := LabFilesArt.new()
	var film := LabFilesKit.held(LabFilesProjector.FILM, "Film No. 1", art, Vector3(0.28, 0.03, 0.28))
	for child: Node in film.get_children():
		child.queue_free()
	var reel := MeshInstance3D.new()
	reel.mesh = LabFilesProjector.reel_mesh()
	reel.rotation.z = PI / 2
	reel.position.y = 0.015
	film.add_child(reel)
	var wound := MeshInstance3D.new()
	wound.mesh = Blocks.cylinder_mesh(Vector3(0.25, 0.017, 0.25), "#2a2320 r0.3")
	wound.position.y = 0.015
	film.add_child(wound)
	film.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.2, -0.22, -0.5))
	Hands.of(player).take(film)
	sound("lab_files_thread", _place(0), -9.0)


func _show() -> void:
	for i: int in 3:
		_lids[i].position = _place(i) + (Vector3(0.0, 0.1, -0.13) if _open[i] else Vector3(0, 0.031, 0))
		_lids[i].rotation.x = 1.25 if _open[i] else 0.0
		_uses[i].prompt = "Open the can" if not _open[i] else ["Take the film" if _film_is_here else "Close the can", "Close the can", "Take a pretzel" if _pretzels > 0 else "Close the can"][i]
		LabFilesKit.allow(_papers[i], _open[i] and i > 0)
		_papers[i].visible = _open[i] and i > 0
	_reel.visible = _film_is_here
	for i: int in 9:
		_knots[i].visible = i < _pretzels
