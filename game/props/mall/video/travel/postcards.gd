extends "res://game/props/mall/video/shop.gd"
## A rack of postcards that turns. Every card has already been written.

const Places := preload("res://game/props/mall/video/travel/places.gd")
const SIDES := 4
const DOWN := 5

var _rack: Node3D
var _speed := 0.0
var _took := 0


func _ready() -> void:
	_rack = pivot(Vector3.ZERO)
	var list := []
	var wires := [[Vector3(0.03, 1.5, 0.03), Vector3(0, 0.85, 0), "chrome"]]
	var count := Places.all().size()
	for side: int in SIDES:
		var turn := Basis(Vector3.UP, TAU * side / SIDES)
		for row: int in DOWN:
			for column: int in 2:
				var number := (side * 5 + row * 3 + column * 7) % count
				var at := turn * Vector3((column - 0.5) * 0.13, 0.5 + row * 0.23, 0.15)
				var uv := Art.cell(number, Places.COLUMNS, Places.ROWS)
				list.append([uv, Vector2(0.112, 0.168), Transform3D(turn * Basis(Vector3.RIGHT, -0.15), at)])
				wires.append([Vector3(0.12, 0.006, 0.02), at + turn * Vector3(0, -0.088, 0.004), "chrome", turn])
	boxes(wires, _rack)
	part(cards(list, paper("travel_posters", 0.14, 0.3)), Vector3.ZERO, _rack)
	cylinder(0.2, 0.03, Vector3(0, 0.015, 0), "#1d1f24 r0.4 m0.4")
	words("POSTCARDS", 0.07, Vector3(0, 1.7, 0), Color("c84a78"), "round").billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	handle("Take a postcard", Vector3(0.36, 0.72, 0.36), Vector3(0, 1.05, 0), _take)
	handle("Spin the rack", Vector3(0.4, 0.34, 0.4), Vector3(0, 0.5, 0), func(_player: Player) -> void:
		_speed = 5.0
		sound("mall_v_rack", Vector3(0, 0.8, 0), -10.0)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_rack.rotation.y += _speed * delta
	_speed = maxf(_speed - delta * 1.6, 0.0)
	if _speed <= 0.0:
		set_process(false)


func _take(player: Player) -> void:
	_took += 1
	var number := (_took * 5 + randi() % 3) % Places.all().size()
	var place: Dictionary = Places.all()[number]
	var card := Held.new(StringName("postcard:" + String(place.id)), "Postcard", Vector3(0.112, 0.003, 0.168))
	Blocks.add_mesh(card, "Card", Blocks.box_mesh(Vector3(0.112, 0.001, 0.168), "#f6ecd4 r0.7"), Vector3(0, 0.001, 0))
	Blocks.add_mesh(card, "Front", cards([[Art.cell(number, Places.COLUMNS, Places.ROWS), Vector2(0.112, 0.168), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0017, 0))]], paper("travel_posters", 0.14, 0.3)), Vector3.ZERO)
	canvas(Vector2i(672, 448), Vector2(0.168, 0.112), Vector3(0, -0.0002, 0), func(on: CanvasItem) -> void:
		on.draw_rect(Rect2(0, 0, 672, 448), Color("f6ecd4"))
		on.draw_line(Vector2(400, 40), Vector2(400, 410), Color("b8a890"), 2.0)
		Art.paragraph(on, place.back, "hand", 46, Rect2(28, 60, 350, 340), Color("25356b"), false)
		on.draw_rect(Rect2(560, 30, 84, 104), Color("c84a78"))
		Art.star(on, "face_moon", Vector2(602, 82), 34, Art.look("candy"))
		for i: int in 3:
			on.draw_line(Vector2(430, 250 + i * 50), Vector2(640, 250 + i * 50), Color("b8a890"), 2.0)
		Art.write(on, "whoever is there", "hand", 40, Vector2(530, 230), Color("25356b"), 210)
		Art.write(on, "Skyrise, Level 17", "hand", 36, Vector2(530, 282), Color("25356b"), 210), 0.25, card)
	(card.get_node(^"Sheet") as Node3D).basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	card.pose = Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, 1.4), Vector3(0.14, -0.13, -0.36))
	card.verb = "Read the back"
	card.on_use = func(by: Player) -> void:
		var back := card.verb == "Read the back"
		card.verb = "Look at the front" if back else "Read the back"
		card.pose = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0, -0.02, -0.24)) if back \
				else Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, 1.4), Vector3(0.14, -0.13, -0.36))
		card.transform = card.pose
		Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -14.0, 1.2)
		Hands.of(by).describe()
	sound("page", Vector3(0, 1.1, 0.1), -10.0, 1.2)
	Hands.of(player).take(card)
