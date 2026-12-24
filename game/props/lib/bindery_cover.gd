class_name LibBinderyCover
extends LibBinderyBench
## The left end of the island: what the book will wear. The book lies there in the
## cloth and paper being tried, and is drawn into them for good with a bone.

const AT := Vector3(-0.62, 0.911, 0.12)

var _book: Node3D
var _swatch: MeshInstance3D
var _paper: MeshInstance3D
var _bone: Node3D
var _own := false


func _ready() -> void:
	stage = "cover"
	_bone = pivot(AT)
	part(Ironwork.box(Vector3(0.024, 0.005, 0.16), 0.0024, "#e9e0c8 r0.35"), Vector3(0, 0.004, 0), _bone)
	bench("Choose the cover", Vector3(1.0, 0.24, 0.8), Vector3(-0.62, 0.98, 0.08), AT + Vector3(0.02, 0.5, 0.36), AT + Vector3(0.01, 0, -0.01))
	steps = [
		{"say": "", "pick": _pick, "move": func(_t: float) -> void: pass, "start": _try},
		{"say": "Hold [E]: glue the cloth to the boards", "seconds": 1.8, "beats": 3, "sound": "rub", "move": _rub},
	]


func idle_name() -> String:
	return "the covering bench"


func tell_step() -> void:
	if phase() == 0:
		var paper := "Your marbled sheet" if not String(job().own_paper).is_empty() else String((LibBinderyJob.data().papers as Array)[int(job().paper)].name)
		_station.say_hint("[A] [D]  Back: %s     [W] [S]  Paper: %s     [E]  These" % [LibBinderyJob.CLOTHS[int(job().cloth)][0], paper])
	else:
		super()


## The papers to choose from: Wren's, then the player's own sheets, newest first.
func _pick(x: int, y: int) -> void:
	job().cloth = posmod(int(job().cloth) + x, LibBinderyJob.CLOTHS.size())
	if y != 0:
		var stock: int = (LibBinderyJob.data().papers as Array).size()
		var mine: Array = LibBinderyJob.shop(self).papers
		var now: int = int(job().paper)
		if not String(job().own_paper).is_empty():
			now = stock + maxi(mine.find(job().own_paper), 0)
		now = posmod(now + y, stock + mine.size())
		job().own_paper = String(mine[now - stock]) if now >= stock else ""
		job().paper = now if now < stock else 0
	_try()


## The book as it would look, made by the same code that stands it on a shelf.
func _try() -> void:
	if _book != null:
		_book.queue_free()
		_book = null
	var about := LibBinderyJob.entry(self)
	about.title = ""
	about.mark = ""
	_book = LibVolume.build(about)
	_book.position = AT
	add_child(_book)
	var cloth := LibBinderyJob.cloth(job())
	if _swatch == null:
		_swatch = box(Vector3(0.12, 0.001, 0.3), AT + Vector3(-0.17, 0.001, 0), paint_of(cloth))
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(0.2, 0.27)
		_paper = part(sheet, AT + Vector3(0.22, 0.0012, 0.0))
		_paper.rotation.y = -0.1
	(_swatch.mesh as BoxMesh).material = Blocks.material(paint_of(cloth))
	(_paper.mesh as PlaneMesh).material = LibBinderyPaper.of(LibBinderyJob.paper(job()))
	_swatch.show()
	_paper.show()
	Blocks.light_from_probes(self)


func _rest(standing: int) -> void:
	_bone.transform = Transform3D(Basis(Vector3.UP, -0.4), AT + Vector3(0.37, 0, 0.12))
	if standing == 0:
		_try()
		return
	if _book != null:
		_book.queue_free()
		_book = null
	if _swatch != null:
		_swatch.hide()
		_paper.hide()


func _rub(t: float) -> void:
	if t > 0.0 and t < 1.0 and _book != null:
		var high := float(LibBinderyJob.measure(job())[2])
		_bone.transform = Transform3D(Basis(Vector3.UP, 1.2), AT + Vector3(-0.03 + 0.06 * sin(t * 18.0), high + 0.002, lerpf(-0.08, 0.08, t)))
	else:
		_bone.transform = Transform3D(Basis(Vector3.UP, -0.4), AT + Vector3(0.37, 0, 0.12))
