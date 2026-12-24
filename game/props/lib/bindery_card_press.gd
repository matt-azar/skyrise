class_name LibBinderyCardPress
extends Prop
## A table-top press for cards and bookplates. Its lever sends the rollers down over the
## type, turns the ink disk a little and closes the card against it.

const BASE := Vector3(0, 0.9, 0)
const LEAN := -0.32

var about: Dictionary = {}
var step := 0 ## 0: nothing in it. 1: to be inked. 2: to be printed.
var along := 0.0
var order: LibBinderyOrder

var _station: PropStation
var _view: SubViewport
var _type: ShaderMaterial
var _platen: Node3D
var _blank: MeshInstance3D
var _printed: ShaderMaterial
var _rollers: Node3D
var _disk: MeshInstance3D
var _lever: Node3D
var _fresh := false


func _ready() -> void:
	remember()
	_view = LibBinderyPage.picture({"line_1": " ", "line_2": " "})
	add_child(_view)
	_build()
	_station = station("Print a card", "", Vector3(0.6, 0.6, 0.5), BASE + Vector3(0.02, 0.3, 0.05), BASE + Vector3(0.1, 0.68, 0.62), BASE + Vector3(0.02, 0.24, 0.0))
	_station.field_of_view = 52.0
	_station.wants_mouse = true
	_station.began.connect(_open)
	_station.finished.connect(func() -> void:
		_close_order()
		set_process(false))
	set_process(false)
	_show()


func _build() -> void:
	var iron := "#24303e r0.38 m0.3"
	var bed := pivot(BASE + Vector3(0, 0.25, -0.02))
	bed.rotation.x = LEAN
	part(Ironwork.box(Vector3(0.19, 0.14, 0.014), 0.004, iron), Vector3(0, 0, -0.012), bed)
	part(Ironwork.box(Vector3(0.15, 0.106, 0.016), 0.001, "#4a3220 r0.65"), Vector3(0, 0, 0.0), bed)
	_type = LibBinderyPage.on(_view, true)
	var face := QuadMesh.new()
	face.size = LibBinderyCard.WIDE
	face.material = _type
	part(face, Vector3(0, 0, 0.0095), bed)
	_disk = part(Ironwork.spun([Vector2(0, 0), Vector2(0.082, 0), Vector2(0.086, 0.006), Vector2(0.084, 0.012), Vector2(0, 0.012)], "#17161a r0.18 m0.2", 28), Vector3(0, 0.165, -0.008), bed)
	_disk.rotation.x = PI / 2.0
	_rollers = pivot(Vector3.ZERO, bed)
	for i: int in 2:
		var roller := cylinder(0.011, 0.16, Vector3(0, i * 0.03, 0.021), "#101013 r0.3", _rollers)
		roller.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.092, 0.015, 0.021), Vector3(side * 0.098, -0.02, 0.0), Vector3(side * 0.1, -0.15, -0.02)], 0.005, "#8f9498 r0.32 m0.85", _rollers)
	_platen = pivot(BASE + Vector3(0, 0.16, 0.045))
	part(Ironwork.box(Vector3(0.19, 0.14, 0.012), 0.004, iron), Vector3(0, 0.08, 0.008), _platen)
	for side: float in [-1.0, 1.0]:
		part(Ironwork.box(Vector3(0.004, 0.1, 0.003), 0.001, "lib_brass_loose"), Vector3(side * 0.045, 0.045, -0.0005), _platen)
	_printed = LibBinderyPage.on(_view)
	var sheet := QuadMesh.new()
	sheet.size = LibBinderyCard.WIDE
	sheet.material = _printed
	_blank = part(sheet, Vector3(0, 0.08, 0.0012), _platen)
	_blank.rotation.y = PI
	_lever = pivot(BASE + Vector3(0.2, 0.17, 0.0))
	part(Ironwork.join([
		[Ironwork.rod(Vector3.ZERO, Vector3(0.02, 0.3, 0), 0.01, "#8f9498 r0.32 m0.85"), Vector3.ZERO], [Ironwork.spun([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.017, 0.03), Vector2(0.013, 0.1), Vector2(0, 0.11)], "lib_oak_loose", 14), Vector3(0.02, 0.29, 0)],
		[Ironwork.spun([Vector2(0, -0.02), Vector2(0.026, -0.02), Vector2(0.026, 0.02), Vector2(0, 0.02)], iron), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)],
	] as Array[Array]), Vector3.ZERO, _lever)


func _show() -> void:
	if not about.is_empty():
		LibBinderyPage.change(_view, about)
	_blank.visible = step > 0
	_printed.set_shader_parameter(&"ink", 0.0)
	_type.set_shader_parameter(&"ink", 1.0 if step == 2 else 0.0)
	_work(along)


## Puts the parts where they are partway through a pull of the lever.
func _work(t: float) -> void:
	var down := sin(clampf(t, 0.0, 1.0) * PI * (3.0 if step == 1 else 1.0))
	if step == 1:
		down = absf(down)
		_type.set_shader_parameter(&"ink", clampf(t * 1.4, 0.0, 1.0))
	_rollers.position.y = lerpf(0.13, -0.075, down)
	_disk.rotation.y = t * 1.2
	_lever.rotation.x = down * 1.05
	var shut := down if step == 2 else 0.0
	_platen.rotation.x = lerpf(0.75, LEAN, smoothstep(0.2, 1.0, shut))
	if step == 2:
		_rollers.position.y = 0.13
		_printed.set_shader_parameter(&"ink", 1.0 if t >= 0.5 else 0.0)


func _open() -> void:
	_fresh = false
	set_process(true)
	if step > 0:
		_tell()
		return
	var lines: Array = LibBinderyJob.data().card_lines
	var first: Array = lines[randi() % lines.size()]
	var name_on_ticket := LibBinderyJob.reader_name(self)
	about = {"plate": true, "face": int(about.get("face", 0)), "ornament": int(about.get("ornament", 0)), "line_1": first[0], "line_2": first[1]}
	if not name_on_ticket.is_empty():
		about.line_1 = name_on_ticket
	order = LibBinderyOrder.new(about)
	add_child(order)
	order.typed.connect(func() -> void: sound("hotel_lib_key_%d" % (randi() % 3), BASE, -14.0))
	order.ordered.connect(func() -> void:
		_close_order()
		step = 1
		along = 0.0
		_show()
		_tell())


func _close_order() -> void:
	if order != null:
		order.queue_free()
		order = null


func _tell() -> void:
	_station.say_hint("Hold [E]: work the lever to ink it     [Esc]  Leave it for later" if step == 1 else "Hold [E]: pull, and print     [Esc]  Leave it for later")


func _process(delta: float) -> void:
	if not _station.in_use() or step == 0:
		return
	var held := _station.is_held()
	if not held:
		_fresh = true
		return
	if _fresh:
		work(delta / (1.8 if step == 1 else 1.1))


func work(amount: float) -> void:
	if along == 0.0:
		sound("lib_bindery_roll" if step == 1 else "lib_bindery_lever", BASE, -6.0)
	along = minf(along + amount, 1.0)
	_work(along)
	if along < 1.0:
		return
	along = 0.0
	_fresh = false
	if step == 1:
		step = 2
		_show()
		_tell()
		return
	step = 0
	var player := _station.player
	_show()
	_station.leave()
	Lanthorn.stamp(self, "printed")
	sound("lib_bindery_sheet", BASE, -8.0, 1.3)
	if player != null:
		Hands.of(player).take(LibBinderyCard.new(about.duplicate()))


func capture() -> Dictionary:
	return {"about": about, "step": step, "along": along}


func restore(state: Dictionary) -> void:
	about = (state.get("about", {}) as Dictionary).duplicate()
	step = int(state.get("step", 0)) if not about.is_empty() else 0
	along = float(state.get("along", 0.0))
	_show()
