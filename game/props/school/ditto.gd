extends Prop
## The ditto machine in the lounge. Each turn of the crank makes a worksheet,
## warm and purple.

const SHEETS: Array[String] = ["school/ditto_1", "school/ditto_2", "school/ditto_3"]
const TRAY := Vector3(0.33, 0.045, 0)

var made := 0

var _drum: Node3D
var _crank: Node3D
var _paper: Document
var _slip: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	_drum = pivot(Vector3(0, 0.2, 0))
	cylinder(0.095, 0.26, Vector3.ZERO, SchoolKit.CHROME, _drum).rotation.x = PI / 2.0
	box(Vector3(0.1, 0.0015, 0.22), Vector3(0, 0.0955, 0), "#8a74b0 r0.8", _drum)
	_crank = pivot(Vector3(0, 0.2, 0.17))
	box(Vector3(0.022, 0.12, 0.01), Vector3(0, 0.05, 0), SchoolKit.STEEL, _crank)
	cylinder(0.013, 0.07, Vector3(0, 0.1, 0.035), "maple", _crank).rotation.x = PI / 2.0
	handle("Turn the crank", Vector3(0.4, 0.38, 0.16), Vector3(-0.02, 0.2, 0.15), func(_player: Player) -> void: crank())
	_slip = part(Blocks.box_mesh(Vector3(0.21, 0.001, 0.27), "#f4f1ea r0.9"), TRAY)
	_slip.visible = false
	_show()


func capture() -> Variant:
	return made


func restore(state: Variant) -> void:
	made = int(state)
	_show()


func crank() -> void:
	if _busy:
		return
	_busy = true
	made += 1
	sound("school_ditto_crank", Vector3(0, 0.2, 0), -7.0)
	fact("school_ditto")
	_slip.visible = true
	_slip.position = Vector3(0.05, 0.1, 0)
	var turn := create_tween().set_parallel()
	turn.tween_property(_crank, "rotation:z", _crank.rotation.z - TAU, 0.9)
	turn.tween_property(_drum, "rotation:z", _drum.rotation.z - TAU, 0.9)
	turn.tween_property(_slip, "position", TRAY + Vector3(0, 0.008, 0), 0.6).set_delay(0.3)
	turn.chain().tween_callback(func() -> void:
		_busy = false
		_slip.visible = false
		_show()
		if made % 9 == 0:
			Captions.say(self, "The counter says 27."))


## The top sheet in the tray.
func _show() -> void:
	if made == 0:
		return
	var id := SHEETS[(made - 1) % SHEETS.size()]
	if _paper == null:
		_paper = Document.new()
		_paper.name = "Sheet"
		_paper.text = id
		_paper.position = TRAY
		add_child(_paper)
		return
	_paper.data = Document.find(id)
	_paper.page = 0
	_paper.call(&"_draw_page")
