class_name CasinoPoolChip
extends Prop
## The gold chip on the heart of the comet, at the bottom of the pool. Dive, take it and come up
## with it. Later, when nobody is looking, there is one lying there again.

const PAYS := 100
const AWAY := 45.0 # Seconds before it may come back.
const HELD := &"casino_pool_chip"

var _chip: Node3D
var _handle: Interactable
var _gone_for := -1.0 # Seconds since it was taken, or below 0 while it lies here.
var _fetched := 0


func _ready() -> void:
	var paint := CasinoPoolWet.new()
	paint.put(Shapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.08, 0.004), Vector2(0.08, 0.016), Vector2(0.075, 0.02), Vector2(0, 0.02)]), null, 24), Color("ffc23a"), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.012, 0)), 0.32)
	for i: int in 8:
		var turn := Basis(Vector3.UP, TAU * i / 8)
		paint.box(Vector3(0.02, 0.021, 0.016), Basis(Vector3.RIGHT, 0.12) * (turn * Vector3(0, 0.0105, 0.072)) + Vector3(0, 0.012, 0), Color("fff0c8"), Basis(Vector3.RIGHT, 0.12) * turn, 0.35)
	_chip = paint.done(self)
	_handle = handle("Take the gold chip", Vector3(0.5, 0.35, 0.5), Vector3(0, 0.17, 0), _take)
	remember()
	set_physics_process(false)


func _take(player: Player) -> void:
	var held := Held.new(HELD, "The gold chip", Vector3(0.12, 0.02, 0.12))
	var look := lathe([Vector2(0.05, 0), Vector2(0.055, 0.003), Vector2(0.055, 0.011), Vector2(0.05, 0.014), Vector2(0, 0.014)] as Array[Vector2], Vector3.ZERO, "#ffc23a r0.25 m0.7 g0.25", held)
	look.rotation.x = 1.0
	Hands.of(player).take(held)
	_chip.hide()
	_handle.enabled = false
	_gone_for = 0.0
	sound("hotel_chips", Vector3.ZERO, -8.0, 0.8)
	Captions.say(self, "Heavier than it looks. Take it up.", 3.0)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_gone_for += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	if Hands.has(self, HELD):
		if not player.is_under_water():
			_surface(player)
		return
	if _gone_for > AWAY and not _seen_by(player):
		_gone_for = -1.0
		_chip.show()
		_handle.enabled = true
		set_physics_process(false)


func _seen_by(player: Player) -> bool:
	# Through the bar's glass too, so the frame of the picture is enough.
	return player.global_position.distance_to(global_position) < 16.0 and player.camera.is_position_in_frustum(global_position)


func _surface(player: Player) -> void:
	Hands.of(player).discard()
	_gone_for = 0.0
	_fetched += 1
	sound("casino_pool_chip", to_local(player.camera.global_position), -4.0)
	var first := not Casino.has_star(self, "pool")
	Casino.pay(self, PAYS)
	Casino.win(self, "pool", PAYS)
	Captions.say(self, "Up, with a breath to spare. The gold chip is good for %d.  +%d" % [PAYS, PAYS] if first
			else "The gold chip again. The house pays for it again.  +%d" % PAYS, 5.0)


func capture() -> Dictionary:
	return {"fetched": _fetched}


func restore(state: Dictionary) -> void:
	_fetched = int(state.get("fetched", _fetched))
