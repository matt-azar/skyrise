class_name CasinoKenoReading
extends Document
## A document whose words come from the game, such as today's stable notes. `make` returns the
## page's data in the same form as an entry in data/documents.

var make := Callable()


static func create(id: String, from: Callable) -> CasinoKenoReading:
	var made := CasinoKenoReading.new()
	made.name = id.to_pascal_case()
	made.text = "casino_keno_live/" + id
	made.make = from
	return made


func _ready() -> void:
	if not Document._files.has("casino_keno_live"):
		Document._files["casino_keno_live"] = {}
	Document._files["casino_keno_live"][text.get_slice("/", 1)] = make.call()
	super()


## Writes the page again.
func refresh() -> void:
	data = make.call()
	page = mini(page, (data.pages as Array).size() - 1)
	_draw_page()
