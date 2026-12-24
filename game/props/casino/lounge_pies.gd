extends Prop
## The pie case: four glass shelves that turn, all night, for nobody in particular.

const SLOTS := 5

var speed := 0.35

var _turn: Node3D


func _ready() -> void:
	_turn = pivot(Vector3(0, 0, 0))
	for shelf: int in 4:
		cylinder(0.25, 0.006, Vector3(0, 0.1 + shelf * 0.24, 0), "#cfe6e4 r0.05 a0.35", _turn)
		for i: int in SLOTS:
			var way := TAU * (i + 0.3 * shelf) / SLOTS
			var slot := pivot(Vector3(cos(way) * 0.15, 0.105 + shelf * 0.24, sin(way) * 0.15), _turn)
			slot.rotation.y = -way
			HotelFood.turned(slot, [0.0, 0.0, 0.05, 0.0, 0.078, 0.008, 0.076, 0.01, 0.0, 0.003], Vector3.ZERO, "#ecdcb6 r0.25", 14)
			_slice(slot, (shelf + i) % 3)
	cylinder(0.012, 0.98, Vector3(0, 0.53, 0), "chrome", _turn)
	CasinoLoungeJoin.join(_turn, 16.0)
	handle("Take a slice of pie", Vector3(0.6, 0.9, 0.6), Vector3(0, 0.55, 0), func(player: Player) -> void:
		sound("freight_glass", Vector3(0, 0.5, 0.3), -14.0)
		if CasinoLoungePlate.in_hand(player) != null:
			CasinoLoungePlate.add(player, "pie", self)
		else:
			_give(player))
	Blocks.light_from_probes(self)
	HotelFood.rest_when_far(self, 9.0)


func _process(delta: float) -> void:
	_turn.rotate_y(speed * delta)


static func _slice(to: Node3D, kind: int) -> void:
	CasinoLoungePlate._wedge(to, 0.115, 0.032, ["#a81c2a r0.3", "#f0c83a r0.35", "#4a1c4a r0.35"][kind], ["#d8a050 r0.85", "#fff4e0 r0.7", "#d8a050 r0.85"][kind])


static func _give(player: Player) -> void:
	var kind := randi_range(0, 2)
	var name: String = ["Cherry", "Lemon", "Blackberry"][kind]
	var held := Held.new(&"pie", name + " pie", Vector3(0.16, 0.05, 0.16))
	HotelFood.turned(held, [0.0, 0.0, 0.05, 0.0, 0.078, 0.008, 0.076, 0.01, 0.0, 0.003], Vector3.ZERO, "#ecdcb6 r0.25", 18)
	var food := Node3D.new()
	food.position.y = 0.005
	held.add_child(food)
	_slice(food, kind)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0.5, 0)), Vector3(0.15, -0.25, -0.44))
	held.verb = "Eat"
	held.data = {"left": 3}
	held.on_use = func(by: Player) -> void:
		held.data.left = int(held.data.left) - 1
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -10.0)
		food.scale.x = float(held.data.left) / 3.0
		if int(held.data.left) == 2:
			Captions.say(by, ["Cherry. The kind that stains a shirt and is forgiven.", "Lemon, under two inches of weather.", "Blackberry. Somebody picked these. In a desert."][kind])
		if int(held.data.left) <= 0:
			Hands.of(by).discard()
			Captions.say(by, "Gone, and the case has already turned.")
	Hands.of(player).take(held)
