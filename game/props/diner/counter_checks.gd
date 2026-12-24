extends Prop
## A pad of guest checks to write on, and the spike that finished ones go on.

const PAD := Vector3(0.05, 0, 0.0)
const SPIKE := Vector3(-0.12, 0, 0)
const MOST := 8
const CHECK := &"diner_check"

var written: Array = []
var spiked := 3

var _station: PropStation
var _ids: Array = []
var _chosen := 0
var _lines: Label3D
var _sums: Label3D
var _papers: Node3D
var _stab: Interactable
var _read: Document


func _ready() -> void:
	remember()
	_ids = Diner.menu().keys()
	part(DinerCounterMesh.once("check pad", func(mesh: DinerCounterMesh) -> void:
		mesh.box(Vector3(0.096, 0.014, 0.16), Vector3(0, 0.007, 0), "#e8eedd r0.9")
		mesh.box(Vector3(0.098, 0.003, 0.162), Vector3(0, 0.0015, 0), "#6b5236 r0.9")
		mesh.box(Vector3(0.096, 0.004, 0.01), Vector3(0, 0.0155, -0.076), "#c4202b r0.6")
		mesh.label("check", Vector2(0.094, 0.157), Vector3(0, 0.0146, 0), Vector3(-90, 0, 0))
		mesh.cylinder(0.0034, 0.13, Vector3(0.068, 0.004, 0.01), "#f0c63a r0.5", Vector3(90, 14, 0), 7)
		mesh.cylinder(0.0036, 0.012, Vector3(0.083, 0.004, 0.073), "#e58f8f r0.8", Vector3(90, 14, 0), 7)), PAD)
	part(DinerCounterMesh.once("check spike", func(mesh: DinerCounterMesh) -> void:
		mesh.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.047, 0.004), Vector2(0.035, 0.012), Vector2(0.006, 0.018), Vector2(0.002, 0.024), Vector2(0.0018, 0.15), Vector2(0, 0.162)], Vector3.ZERO, "#17191d r0.4 m0.5", Vector3.ZERO, 20)), SPIKE)
	_papers = pivot(SPIKE)
	_lines = _ink(HORIZONTAL_ALIGNMENT_LEFT, -0.041)
	_sums = _ink(HORIZONTAL_ALIGNMENT_RIGHT, 0.043)
	_station = station("Write a check", "W S  Choose     Space  Write it down     Q  Tear it off", Vector3(0.13, 0.06, 0.18), PAD + Vector3(0, 0.03, 0), PAD + Vector3(0, 0.3, 0.12), PAD + Vector3(0, 0.0, 0.006))
	_station.field_of_view = 42.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_write)
	_station.finished.connect(_write)
	_stab = handle("", Vector3(0.12, 0.18, 0.12), SPIKE + Vector3(0, 0.09, 0), _spike)
	_read = Document.new()
	_read.text = "diner_counter/spike"
	add_child(_read)
	_read.position = SPIKE + Vector3(0.0, 0.0605, 0.0)
	_read.visible = true
	DinerHopNear.watch(self, 2.5, _describe)
	_describe(null)
	_show_papers()
	_write()


func _ink(align: HorizontalAlignment, x: float) -> Label3D:
	var made := words("", 0.0128, PAD + Vector3(x, 0.0152, -0.0385), Color("25356b"), "hand")
	made.rotation.x = -PI / 2.0
	made.horizontal_alignment = align
	made.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	made.line_spacing = -20.5
	made.visibility_range_end = 4.0
	return made


func capture() -> Dictionary:
	return {"written": written.duplicate(), "spiked": spiked}


func restore(state: Variant) -> void:
	written = ((state as Dictionary).get("written", []) as Array).duplicate()
	spiked = int((state as Dictionary).get("spiked", 3))
	_show_papers()
	_write()


func _describe(player: Player) -> void:
	var held := Hands.of(player).item if player != null else null
	DinerHopStand.enable(_stab, "Put the check on the spike" if held != null and held.id == CHECK else "")


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")) + 5 * (int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")))
	if step != 0:
		_chosen = posmod(_chosen + step, _ids.size())
		_write()
	elif event.is_action_pressed(&"fire") and written.size() < MOST:
		written.append(_ids[_chosen])
		sound("diner_counter_pencil", PAD, -8.0, randf_range(0.9, 1.1))
		_write()
	elif event.is_action_pressed(&"extra") and not written.is_empty():
		var player := _station.player
		var check := _tear()
		_station.leave()
		Hands.of(player).take(check)


func _tear() -> Held:
	var lines: Array[String] = []
	var sum := 0
	for id: String in written:
		lines.append(String(Diner.item(id).title))
		sum += int(Diner.item(id).price)
	var check := DinerCounterMesh.item(CHECK, "Check for " + Diner.money(sum), Vector3(0.08, 0.01, 0.13), DinerCounterMesh.once("check", DinerCounterPlace._build_check))
	check.pose = Transform3D(Basis.from_euler(Vector3(0.9, -0.15, 0)), Vector3(0.13, -0.17, -0.36))
	check.verb = "Read it"
	check.on_use = func(player: Player) -> void: Captions.say(player, "%s. %s. Thank you, call again." % [", ".join(lines), Diner.money(sum)])
	written.clear()
	sound("diner_counter_tear", PAD, -8.0)
	_write()
	return check


func _write() -> void:
	var names: Array[String] = []
	var prices: Array[String] = []
	var sum := 0
	for id: String in written:
		names.append(String(Diner.item(id).title))
		prices.append(str(int(Diner.item(id).price)))
		sum += int(Diner.item(id).price)
	if _station.in_use() and written.size() < MOST:
		names.append(String(Diner.item(_ids[_chosen]).title) + " ?")
		prices.append("")
	elif sum > 0:
		names.append("")
		prices.append(Diner.money(sum))
	_lines.text = "\n".join(names)
	_sums.text = "\n".join(prices)


func _spike(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != CHECK:
		return
	Hands.of(player).discard()
	spiked += 1
	sound("diner_counter_spike", SPIKE, -6.0)
	_show_papers()


func _show_papers() -> void:
	for child: Node in _papers.get_children():
		_papers.remove_child(child)
		child.queue_free()
	for i: int in mini(spiked, 9):
		var paper := part(DinerCounterMesh.once("check", DinerCounterPlace._build_check), Vector3(0.004 * sin(i * 2.1), 0.03 + i * 0.0045, 0.006 * cos(i * 1.7)), _papers)
		paper.rotation = Vector3(0.05 * sin(i * 3.0), i * 0.7, 0.05 * cos(i * 2.0))
	_read.position.y = 0.036 + mini(spiked, 9) * 0.0045
