class_name CasinoKenoPaddock
extends Prop
## The paint bench: a large pattern of each derby horse on a turntable, and enamel to change
## its coat, its silks and its cap. The little one on the table changes with it. The oil can
## for the table's slots lives here too.

const AT := Vector3(0.12, 1.0, 0.06)
const BIG := 2.6

var horse := 2

var _model: CasinoKenoHorse
var _table: Node3D
var _station: PropStation
var _can: Node3D
var _taking: Interactable


func _ready() -> void:
	_table = pivot(AT)
	cylinder(0.19, 0.02, Vector3(0, 0.01, 0), "pent_brass", _table)
	_station = station("Paint a horse", "[A] [D]  Horse      [W] [S]  Turn it      [Esc]  Leave", Vector3(0.6, 0.55, 0.4), AT + Vector3(0, 0.26, 0.04), Vector3(0.12, 1.5, 1.02), AT + Vector3(0, 0.2, 0))
	_station.field_of_view = 48.0
	_station.began.connect(_show)
	_station.finished.connect(func() -> void:
		Captions.offer(self, [])
		set_process(false))
	_station.pressed.connect(_on_pressed)
	_can = pivot(Vector3(-0.42, 1.0, 0.12))
	add_can(_can)
	_taking = handle("Take the oil can", Vector3(0.18, 0.24, 0.18), Vector3(-0.42, 1.1, 0.12), func(player: Player) -> void:
		var held := Held.new(&"casino_keno_oil", "Oil can", Vector3(0.1, 0.18, 0.1))
		held.pose = Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.2, -0.27, -0.42))
		held.verb = "Try the spout"
		held.on_use = func(by: Player) -> void: Captions.say(by, "It is full. The derby table has a brass cup for each slot, along the far side.", 4.0)
		add_can(held)
		Hands.of(player).take(held)
		sound("plant_oil", _can.position, -14.0, 1.3))
	set_process(false)
	FloorManager.when_complete(func() -> void:
		if CasinoKenoDerby.find(self) != null:
			_make_model())


static func add_can(parent: Node3D) -> void:
	var body := MeshInstance3D.new()
	body.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0), Vector2(0.045, 0), Vector2(0.045, 0.035), Vector2(0.018, 0.085), Vector2(0.008, 0.1), Vector2(0.0001, 0.1)]), Blocks.material("#c8452f r0.35 m0.3"), 16)
	var spout := MeshInstance3D.new()
	spout.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0.095, 0), Vector3(0.01, 0.14, 0), Vector3(0.07, 0.2, 0)]), 0.004, Blocks.material("pent_brass"), 8)
	parent.add_child(body)
	parent.add_child(spout)
	Blocks.light_from_probes(parent)


func _make_model() -> void:
	if _model != null:
		_model.queue_free()
	var derby := CasinoKenoDerby.find(self)
	horse = posmod(horse, derby.looks.size())
	_model = CasinoKenoHorse.new(horse + 1)
	_model.look = derby.looks[horse].duplicate()
	_model.scale = Vector3.ONE * BIG
	_model.position.y = 0.02
	_table.add_child(_model)


func _show() -> void:
	var derby := CasinoKenoDerby.find(self)
	if derby == null:
		return
	var look := derby.looks[horse]
	var title := CasinoKenoDerby.NAMES[horse] if horse < CasinoKenoDerby.NAMES.size() else CasinoKenoDerby.PATIENCE
	Captions.say(self, "%d  %s" % [horse + 1, title], 3.0)
	Captions.offer(self, ["Coat: %s" % CasinoKenoHorse.COAT_NAMES[int(look.coat)], "Silks: %s" % (CasinoKenoHorse.SILK_NAMES[int(look.silks)] if int(look.silks) >= 0 else "none"), "Cap: %s" % (CasinoKenoHorse.SILK_NAMES[int(look.cap)] if int(look.cap) >= 0 else "none")])
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	var across := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if across != 0:
		var derby := CasinoKenoDerby.find(self)
		horse = posmod(horse + across, derby.looks.size())
		_make_model()
		sound("click", AT, -16.0)
		_show()
	elif Captions.picked(event) in [0, 1, 2]:
		paint(["coat", "silks", "cap"][Captions.picked(event)])


func paint(what: String) -> void:
	var derby := CasinoKenoDerby.find(self)
	var look: Dictionary = derby.looks[horse].duplicate()
	look[what] = (int(look[what]) + 1) % (CasinoKenoHorse.COATS.size() if what == "coat" else CasinoKenoHorse.SILKS.size())
	derby.dress(horse, look)
	_model.dress(look.duplicate())
	sound("bowling_brush", AT, -8.0, 1.3)
	_show()


func _process(delta: float) -> void:
	_table.rotation.y += _station.stick().y * delta * 2.4
