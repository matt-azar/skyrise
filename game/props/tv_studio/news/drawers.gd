extends Prop
## Drawers that slide out, in a desk or a filing cabinet. Papers named in `files`
## lie in them and can be read.

const LAYOUTS: Dictionary[String, Array] = {
	# Each drawer: middle of its front, and width, height, depth.
	"cabinet": [[Vector3(0, 1.16, 0.3), Vector3(0.42, 0.28, 0.5)], [Vector3(0, 0.85, 0.3), Vector3(0.42, 0.28, 0.5)],
		[Vector3(0, 0.54, 0.3), Vector3(0.42, 0.28, 0.5)], [Vector3(0, 0.23, 0.3), Vector3(0.42, 0.28, 0.5)]],
	"desk": [[Vector3(0.52, 0.61, 0.33), Vector3(0.36, 0.13, 0.5)], [Vector3(0.52, 0.42, 0.33), Vector3(0.36, 0.2, 0.5)]],
}

@export_enum("cabinet", "desk") var layout := "cabinet"
## A document for each drawer from the top, or "" for the usual clutter.
@export var files: Array = []
@export var tags: Array = []
@export var front := "#a79f8d r0.45"

var _open: Array[bool] = []
var _slides: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _papers: Array[Document] = []


func _ready() -> void:
	remember()
	var is_cabinet := layout == "cabinet"
	for i: int in LAYOUTS[layout].size():
		var at: Vector3 = LAYOUTS[layout][i][0]
		var size: Vector3 = LAYOUTS[layout][i][1]
		var slide := pivot(at)
		_slides.append(slide)
		_open.append(false)
		rounded(Vector3(size.x, size.y, 0.018), 0.005, Vector3.ZERO, front, slide)
		var pull := rounded(Vector3(0.12, 0.014, 0.022), 0.006, Vector3(0, size.y * (0.12 if is_cabinet else 0.0), 0.02), "#b08a45 r0.3 m1", slide)
		pull.name = "Pull"
		if is_cabinet:
			box(Vector3(0.085, 0.04, 0.004), Vector3(0, size.y * 0.31, 0.01), "#efe8d6 r0.8", slide)
			var tag := words(tags[i] if i < tags.size() else "", 0.02, Vector3(0, size.y * 0.31, 0.0125), Color("26241f"), "typed", slide)
			tag.visibility_range_end = 5.0
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, size.y * 0.7, size.z), Vector3(side * (size.x / 2.0 - 0.014), -size.y * 0.1, -size.z / 2.0), "#5b5e63 r0.5", slide)
		box(Vector3(size.x - 0.03, 0.006, size.z), Vector3(0, -size.y * 0.44, -size.z / 2.0), "#5b5e63 r0.5", slide)
		var level := -size.y * 0.4
		if is_cabinet: # A row of folders.
			for n: int in 9:
				box(Vector3(size.x - 0.05, size.y * 0.62, 0.006), Vector3(0, -size.y * 0.1, -0.16 - n * 0.036), ["#c79a3a r0.9", "#d9cfb8 r0.9", "#c9652a r0.9"][(n + i) % 3], slide)
			level = -size.y * 0.02
		else:
			rounded(Vector3(0.12, 0.02, 0.09), 0.004, Vector3(-0.08, level + 0.012, -0.34), "#2f6f73 r0.6", slide)
			for n: int in 3:
				tube([Vector3(0.05 + n * 0.02, level + 0.006, -0.28), Vector3(0.06 + n * 0.02, level + 0.006, -0.42)], 0.004, ["#c79a3a r0.6", "#c9652a r0.6", "#14213d r0.5"][n], slide)
		var paper: Document = null
		if i < files.size() and not String(files[i]).is_empty():
			paper = Document.new()
			paper.text = files[i]
			paper.enabled = false
			paper.position = Vector3(0, size.y * 0.23 if is_cabinet else level + 0.03, -0.16 if not is_cabinet else -0.2)
			slide.add_child(paper)
		_papers.append(paper)
		var number := i
		_handles.append(handle("", Vector3(size.x, size.y, 0.06), Vector3(0, 0, 0.01), func(_player: Player) -> void: pull_out(number, not _open[number]), slide))
		_label(i)


func pull_out(which: int, now: bool, instant := false) -> void:
	_open[which] = now
	_label(which)
	if _papers[which] != null:
		_papers[which].enabled = now
	var size: Vector3 = LAYOUTS[layout][which][1]
	var to: float = LAYOUTS[layout][which][0].z + (size.z * 0.74 if now else 0.0)
	if instant:
		_slides[which].position.z = to
		return
	sound("tv_drawer", _slides[which].position, -9.0, randf_range(0.95, 1.05) * (1.0 if layout == "cabinet" else 1.25))
	create_tween().tween_property(_slides[which], "position:z", to, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in mini(_open.size(), (state as Array).size()):
		pull_out(i, bool(state[i]), true)


func _label(which: int) -> void:
	_handles[which].prompt = ("Close" if _open[which] else "Open") + " the drawer"
