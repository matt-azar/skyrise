class_name DinerShowBoard
extends Prop
## Tonight's program on the wall of the booth, one lit line for each reel. Use a line and
## that film goes on at once. The switch below stops the show and starts it again.

const WIDE := 0.78
const TOP := 0.80
const ROW := 0.052

var _show: DinerShow
var _rows: Dictionary[String, Interactable] = {}
var _titles: Dictionary[String, Label3D] = {}
var _pilot: MeshInstance3D
var _switch: Interactable
var _arm: Node3D


func _ready() -> void:
	words("Tonight", 0.085, Vector3(0, TOP + 0.075, 0.03), Color("c4202b"), "script")
	var i := 0
	for id: String in DinerShow.evening():
		var about := DinerShow.about(id)
		var y := TOP - i * ROW
		var row := handle("Show " + DinerShow.title_of(id), Vector3(WIDE, ROW * 0.96, 0.03), Vector3(0, y, 0.035), func(_player: Player) -> void: _choose(id))
		row.name = "Row_" + id
		_rows[id] = row
		var title := words(DinerShow.title_of(id), 0.03, Vector3(-WIDE / 2.0 + 0.07, y, 0.026), Color("24282c"), "typed")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_titles[id] = title
		var minutes := maxi(1, roundi(float(about.seconds) / 60.0))
		var kind := words("%s  %d min" % [about.kind, minutes] if about.kind != "card" else "", 0.021, Vector3(WIDE / 2.0 - 0.02, y, 0.026), Color("7a5a48"), "typed")
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for label: Label3D in [title, kind]:
			label.visibility_range_end = 5.0
		i += 1
	_pilot = ball(0.011, Vector3(-WIDE / 2.0 + 0.035, TOP, 0.03), "#ff5a3a r0.3 g3")
	_arm = pivot(Vector3(0, 0.075, 0.035))
	rounded(Vector3(0.028, 0.075, 0.022), 0.008, Vector3(0, 0.03, 0.012), "#c4202b r0.3", _arm)
	_switch = handle("Stop the show", Vector3(0.16, 0.15, 0.09), Vector3(0, 0.09, 0.05), _use_switch)
	_switch.name = "Switch"
	words("SHOW", 0.022, Vector3(-0.1, 0.09, 0.026), Color("24282c"), "sign")
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_setup)


func _setup() -> void:
	_show = DinerShow.of(self)
	if _show != null:
		_show.changed.connect(_update)
		_update()


func row(id: String) -> Interactable:
	return _rows.get(id)


func _choose(id: String) -> void:
	if _show != null:
		_show.choose(id)


func _use_switch(_player: Player) -> void:
	if _show == null:
		return
	sound("greenhouse_knife_switch", Vector3(0, 0.1, 0.05), -10.0)
	_show.set_running(not _show.is_playing())


func _update() -> void:
	var on := _show.reels[_show.active]
	_pilot.visible = _show.is_playing() and _rows.has(on)
	if _rows.has(on):
		_pilot.position.y = _rows[on].position.y
	for id: String in _titles:
		_titles[id].modulate = Color("c4202b") if id == on else Color("24282c")
	_arm.rotation.x = -0.35 if _show.is_playing() else 0.75
	_switch.prompt = "Stop the show" if _show.is_playing() else "Start the show"
