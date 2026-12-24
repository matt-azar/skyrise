extends Prop
## Prints on a string, still a little wet. They are new every visit.

const PRINTS := 5
const APART := 0.36
const LINE := 1.92 # How high the string is.

var net: SecurityNet


func _ready() -> void:
	net = SecurityNet.of(self)
	if net.is_loaded:
		_print()
	else:
		net.loaded.connect(_print, CONNECT_ONE_SHOT)


func _print() -> void:
	var chosen: Array[int] = []
	for i: int in PRINTS:
		chosen.append(randi() % net.cameras.size())
	net.in_background(_make.bind(net, chosen), _hang)


static func _make(from: SecurityNet, chosen: Array[int]) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for index: int in chosen:
		made.append(SecurityPrintout.of_camera(from, index))
	return made


## One in each frame.
func _hang(prints: Array[Dictionary]) -> void:
	for i: int in prints.size():
		var data := prints[i]
		if data.is_empty():
			continue
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var x := (i - (PRINTS - 1) / 2.0) * APART
		var hung := pivot(Vector3(x, LINE - 0.025 + 0.022 * absf(x), 0))
		var sheet := SecurityPrintout.sheet(data)
		sheet.position = Vector3(0, -0.075, 0.006)
		sheet.rotation.z = randf_range(-0.05, 0.05)
		hung.add_child(sheet)
		box(Vector3(0.012, 0.05, 0.014), Vector3.ZERO, "#b08a58 r0.8", hung)
		handle("Take the print", Vector3(0.22, 0.2, 0.08), Vector3(0, -0.075, 0), _take.bind(data, hung), hung)
		hung.rotation.x = 0.03


func _take(player: Player, data: Dictionary, hung: Node3D) -> void:
	sound("security_watch_paper", hung.position, -4.0)
	hung.queue_free()
	Hands.of(player).take(SecurityPrintout.from_data(data))
