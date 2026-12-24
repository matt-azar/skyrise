class_name HotelCardLedger
extends Document
## The house book of the card room. It keeps the player's score, and somebody
## else's a little above it.


func _init() -> void:
	super()
	text = "hotel_ballroom/ledger"


func use(by: Player) -> void:
	var notes := HotelChipStack.book(self)
	data = data.duplicate(true)
	var rows: Array = data.pages[1][2].columns
	rows[1] = ["Ivy, 2405", str(int(notes.best) + 5), "-"]
	rows[2] = ["You", str(int(notes.best)), str(int(notes.chips))]
	data.pages[1][4].text = "Hands played %d. Hands won %d. Spins %d. Stacks lent %d." % [notes.hands, notes.won, notes.spins, notes.stakes]
	page = 0 if int(notes.hands) + int(notes.spins) == 0 else 1
	_draw_page()
	super(by)
