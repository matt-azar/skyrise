class_name LullBandCircle
extends Prop
## What comes out on the stage while the club hides: books, in the piles a circle of readers
## would leave.

const COVERS: Array[String] = ["#5a2f2a r0.8", "#2f4a45 r0.8", "#7a6238 r0.8", "#31405e r0.8", "#6b4a5a r0.8", "#4a5230 r0.8"]

var _books: Node3D


func _ready() -> void:
	_books = pivot(Vector3.ZERO)
	var y := 0.0
	for pile: int in 2:
		y = 0.0
		for i: int in [6, 4][pile] as int:
			var thick := 0.024 + 0.014 * fposmod(i * 0.41 + pile * 0.3, 1.0)
			var wide := 0.2 - 0.008 * i
			var book := pivot(Vector3(pile * 0.34 - 0.17, y, 0.05 * pile), _books)
			book.rotation.y = 0.3 * sin(i * 2.3 + pile)
			rounded(Vector3(wide, thick, wide * 0.72), 0.004, Vector3(0, thick / 2.0, 0), COVERS[(i + pile * 3) % COVERS.size()], book)
			box(Vector3(wide - 0.008, thick - 0.008, 0.004), Vector3(0.003, thick / 2.0, wide * 0.36), "#e6dcc2 r0.9", book)
			box(Vector3(0.012, thick + 0.0006, wide * 0.7), Vector3(-wide / 2.0 + 0.03, thick / 2.0, 0), "#c79a4a r0.5 m0.6", book)
			y += thick
	var card := pivot(Vector3(0.17, y, 0.05), _books) # A tent card on the smaller pile.
	for side: float in [-1.0, 1.0]:
		var leaf := box(Vector3(0.16, 0.1, 0.0015), Vector3(0, 0.046, side * 0.02), "#efe8d6 r0.8", card)
		leaf.rotation.x = -side * 0.4
	var text := words("Quiet, please.\nChapter Nine.", 0.02, Vector3(0, 0.046, 0.0216), Color("34463a"), "serif", card)
	text.rotation.x = -0.4
	_books.visible = false
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(func(hiding: bool) -> void: _books.visible = hiding)
		_books.visible = club.hiding
