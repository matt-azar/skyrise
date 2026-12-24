class_name HauntedPlant
extends Prop
## A dead plant in a pot. Water it, look away, and it has thought better of it.

const TOP := 0.3
const GROWS := 6.0

## What it turns out to be: fern, tree, calathea, lily or shrub.
@export var looks := "fern"

var state_now := &"dead" ## Then watered, then alive.

var _dead: Node3D
var _alive: Node3D
var _handle: Interactable
var _wet: MeshInstance3D
var _size := 1.0


func _ready() -> void:
	remember()
	_size = 1.35 if looks in ["tree", "shrub"] else 1.0
	_dead = pivot(Vector3(0, TOP * _size, 0))
	for i: int in 8:
		var way := i * 2.4
		var out := Vector3(cos(way), 0, sin(way))
		var high := (0.42 + 0.09 * (i % 3)) * _size
		var path: Array[Vector3] = [out * 0.02, out * 0.06 + Vector3(0, high * 0.7, 0), out * 0.16 + Vector3(0, high, 0), out * 0.27 + Vector3(0, high * 0.75, 0)]
		HotelFood.bar(_dead, path, 0.004, "#4a3a26 r1")
		var leaf := part(HauntedShapes.sphere(Vector3(0.05, 0.12, 0.01), Blocks.material("#5a4428 r1"), 8), out * 0.28 + Vector3(0, high * 0.62, 0), _dead)
		leaf.rotation = Vector3(0.2, -way, 0.3)
	_alive = pivot(Vector3(0, TOP * _size, 0))
	_wet = cylinder(0.172 * _size, 0.003, Vector3(0, (TOP + 0.012) * _size, 0), "#14100c r0.15")
	_handle = handle("", Vector3(0.44, 0.9, 0.44) * _size, Vector3(0, 0.45, 0) * _size, _use)
	HauntedHouse.behind_back(self, GROWS, Vector3(0, 0.6, 0), func() -> void:
		if state_now == &"watered":
			_become(&"alive")
			sound("greenhouse_bloom", Vector3(0, 0.6, 0), -14.0)
			HauntedSupper.tell(self, &"table_plant_alive", {"looks": looks}))
	_become(&"dead")


func capture() -> Variant:
	return String(state_now)


func restore(state: Variant) -> void:
	_become(StringName(state))


func water() -> void:
	_become(&"watered")


func _use(_by: Player) -> void:
	var held := Hands.carried(self)
	if held != null and held.id == &"watering_can":
		if float(held.data.water) < 0.1:
			Captions.say(self, "The can is empty. The rain barrel is under the pipe.")
			return
		sound("greenhouse_pour", Vector3(0, 0.6, 0), -8.0)
		if state_now == &"dead":
			water()
			Captions.say(self, "The soil drinks it, and thinks. Don't stare.")
		else:
			Captions.say(self, "It has had enough, thank you.")
		return
	Captions.say(self, "Quite dead. Or very tired. It wants water." if state_now == &"dead" else "Any moment, once you stop looking." if state_now == &"watered" else "Green to the tips. It leans on your hand.")


func _process(_delta: float) -> void:
	_handle.prompt = "Water it" if Hands.has(self, "watering_can") else "Dead plant" if state_now != &"alive" else "Living plant"


func _become(to: StringName) -> void:
	state_now = to
	_dead.visible = to != &"alive"
	_alive.visible = to == &"alive"
	_wet.visible = to != &"dead"
	if to == &"alive" and _alive.get_child_count() == 0:
		_grow()


func _grow() -> void:
	match looks:
		"fern":
			HotelFood.model(_alive, "fern_02", Vector3(0.03, 0, -0.02), ["fern_02_b"])
			_flowers(6, "#c8d8f0 r0.6 g0.2", 0.3)
		"tree":
			HotelFood.model(_alive, "pachira_aquatica_01", Vector3(-4.05, 0, 0.1), ["pachira_aquatica_01_bark_d", "pachira_aquatica_01_leaves_d"])
		"calathea":
			HotelFood.model(_alive, "calathea_orbifolia_01", Vector3(0.98, 0, 0.05), ["calathea_orbifolia_01_a"])
			_flowers(5, "#e0b0c0 r0.6 g0.15", 0.34)
		"shrub":
			for i: int in 5:
				var twig := HotelFood.model(_alive, "shrub_03", Vector3.ZERO, ["shrub_03_a"])
				twig.scale = Vector3.ONE * 1.5
				twig.rotation = Vector3(0.25 * sin(i * 1.26), i * 1.26, 0.25)
		_:
			var petal := HauntedShapes.sphere(Vector3(0.045, 0.006, 0.13), Blocks.material("#e8e4dc r0.6"), 8)
			for i: int in 5:
				var stem := pivot(Vector3(cos(i * 1.26), 0, sin(i * 1.26)) * 0.05, _alive)
				stem.rotation = Vector3(sin(i * 1.26) * 0.25, 0, -cos(i * 1.26) * 0.25)
				HotelFood.bar(stem, [Vector3.ZERO, Vector3(0, 0.5 + 0.06 * (i % 3), 0)], 0.006, "#2c4422 r0.7")
				var bloom := pivot(Vector3(0, 0.5 + 0.06 * (i % 3), 0), stem)
				for k: int in 6:
					var hinge := pivot(Vector3.ZERO, bloom)
					hinge.rotation.y = TAU * k / 6.0
					part(petal, Vector3(0, 0.05, 0.04), hinge).rotation.x = -0.9
				for k: int in 3:
					var leaf := part(HauntedShapes.sphere(Vector3(0.05, 0.34, 0.008), Blocks.material("#2c4422 r0.7"), 8), Vector3(cos(k * 2.1) * 0.04, 0.16, sin(k * 2.1) * 0.04), stem)
					leaf.rotation = Vector3(sin(k * 2.1) * 0.3, -k * 2.1, -cos(k * 2.1) * 0.3)


func _flowers(count: int, paint: String, high: float) -> void:
	for i: int in count:
		var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.08 + 0.025 * i)
		HotelFood.bar(_alive, [out * 0.3, out + Vector3(0, high + 0.03 * (i % 3), 0)], 0.003, "#2c4422 r0.7")
		for k: int in 5:
			var petal := part(HauntedShapes.sphere(Vector3(0.03, 0.008, 0.022), Blocks.material(paint), 8), out + Vector3(cos(k * TAU / 5.0) * 0.018, high + 0.03 * (i % 3), sin(k * TAU / 5.0) * 0.018), _alive)
			petal.rotation.y = -k * TAU / 5.0
