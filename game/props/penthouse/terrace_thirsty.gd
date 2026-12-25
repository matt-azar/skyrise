extends PenthouseTerraceProp
## Plants that remember being watered. The ivy has wilted and perks up, the orchid
## opens, and the seedling grows a little each time.

const CAN := preload("res://game/props/penthouse/terrace_can.gd")

@export_enum("ivy", "orchid", "seedling", "fern") var plant := "ivy"

var waterings := 0

var _dry: Node3D
var _well: Node3D
var _handle: Interactable
var _soil: MeshInstance3D


func _ready() -> void:
	remember()
	var tall: float = {"ivy": 0.17, "orchid": 0.15, "seedling": 0.12, "fern": 0.15}[plant]
	var wide: float = {"ivy": 0.1, "orchid": 0.075, "seedling": 0.065, "fern": 0.095}[plant]
	lathe([Vector2(0, 0), Vector2(wide * 0.72, 0), Vector2(wide * 0.95, tall * 0.82), Vector2(wide * 1.08, tall * 0.84), Vector2(wide * 1.1, tall), Vector2(wide * 0.96, tall), Vector2(wide * 0.94, tall * 0.9)],
			Vector3.ZERO, "#20433a r0.25" if plant != "seedling" else "#8a5a40 r0.8")
	_soil = cylinder(wide * 0.95, 0.004, Vector3(0, tall * 0.9, 0), "#33261b r1")
	var top := Vector3(0, tall * 0.9, 0)
	_dry = pivot(top)
	_well = pivot(top)
	match plant:
		"ivy":
			part(PenthouseGreens.grow("trail_dry", 2, 0.05), Vector3.ZERO, _dry)
			part(PenthouseGreens.grow("trail", 2, 0.1), Vector3.ZERO, _well)
			_tag("Water on\nThursdays", wide)
		"orchid":
			part(PenthouseGreens.grow("orchid_bud", 3, 0.05), Vector3.ZERO, _dry)
			part(PenthouseGreens.grow("orchid", 3, 0.05), Vector3.ZERO, _well)
		"seedling":
			part(PenthouseGreens.grow("sprout", 4, 0.05), Vector3.ZERO, _well)
		"fern":
			model("fern_02", Vector3(0, 0, -1), _well, "fern_02_a").rotation.y = 0.0
	_handle = handle("Look at the plant", Vector3(wide * 3.0, 0.5, wide * 3.0), Vector3(0, 0.24, 0), func(_player: Player) -> void: _use())
	_grow(true)


func capture() -> Variant:
	return waterings


func restore(state: Variant) -> void:
	waterings = int(state)
	_grow(true)


func _use() -> void:
	if CAN.pour(self, Vector3(0, 0.2, 0)):
		waterings += 1
		fact("terrace_watered_" + plant)
		await get_tree().create_timer(1.4, false).timeout
		_grow()
		var line: String = {"ivy": "The leaves stand up again.", "orchid": "The buds have opened.", "seedling": "", "fern": ""}[plant] if waterings == 1 else ""
		if not line.is_empty():
			Captions.say(self, line)
	elif not Hands.has(self, "watering_can"):
		Captions.say(self, {"ivy": "The soil is dry." if waterings == 0 else "It has new leaves.", "orchid": "The buds are closed. The soil is dry." if waterings == 0 else "It is in flower.",
				"seedling": "The label says lemon.", "fern": "The soil is damp."}[plant])


func _grow(instant := false) -> void:
	var awake := waterings > 0
	_soil.material_override = Blocks.material("#1a130d r0.7") if awake else null
	var size := 1.0
	if plant == "seedling":
		size = minf(0.55 + waterings * 0.22, 3.0)
	if plant in ["seedling", "fern"]:
		if instant:
			_well.scale = Vector3.ONE * size
		else:
			create_tween().tween_property(_well, "scale", Vector3.ONE * size, 2.5).set_trans(Tween.TRANS_SINE)
		return
	_well.visible = awake
	if instant or not awake:
		_dry.visible = not awake
		_well.scale = Vector3.ONE
		return
	if not _dry.visible: # Already well.
		return
	_well.scale = Vector3(0.75, 0.35, 0.75)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dry, "scale", Vector3(0.7, 0.4, 0.7), 1.2)
	tween.parallel().tween_property(_well, "scale", Vector3.ONE, 3.2)
	tween.tween_callback(_dry.hide)


func _tag(text: String, wide: float) -> void:
	var stick := pivot(Vector3(wide * 0.62, 0.17, wide * 0.62))
	stick.rotation = Vector3(-0.15, 0.25, 0)
	box(Vector3(0.055, 0.045, 0.002), Vector3(0, 0.045, 0), "#efe6d0 r0.8", stick)
	box(Vector3(0.006, 0.07, 0.002), Vector3(0, 0, -0.001), "#8a7048 r0.8", stick)
	var label := words(text, 0.014, Vector3(0, 0.045, 0.0016), Color("2a2622"), "hand", stick)
	label.line_spacing = -8


func _process(_delta: float) -> void:
	if near(3.0):
		_handle.prompt = "Water the " + plant if Hands.has(self, "watering_can") else "Look at the " + plant
