class_name Stuff
## What the things the player carries are made of: how they sound when they land,
## how far they bounce, whether they roll and whether they break.
##
## The kind comes from an item's name, so nothing needs to be set. A `Held` can
## name its own in `made_of`.

## `sound` is a file in art/sounds. `bounce` runs from 0 to 1.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"glass": {"sound": "land_glass", "bounce": 0.1, "breaks": true},
	&"metal": {"sound": "land_metal", "bounce": 0.25},
	&"wood": {"sound": "land_wood", "bounce": 0.25},
	&"paper": {"sound": "land_paper", "bounce": 0.0},
	&"soft": {"sound": "land_soft", "bounce": 0.05},
	&"rubber": {"sound": "land_ball", "bounce": 0.72, "round": true},
	&"stone": {"sound": "land_stone", "bounce": 0.15},
	&"plain": {"sound": "land_wood", "bounce": 0.15},
}
## The first kind with a word in the item's name is taken, so a paper cup is paper.
const WORDS: Dictionary[StringName, String] = {
	&"paper": "paper|card|cards|ticket|tickets|page|photograph|photo|print|note|letter|envelope|form|receipt|book|magazine|map|postcard|slip|menu|program|playbill|folder|stub|pass|certificate|label|tag|chart|poster|sheet|napkin|tissue|script|carton|fortune|message|wrapper|bookmark|money|dollars",
	&"rubber": "tennis ball|rubber ball|golf ball|red ball|playground ball|polo ball|answer ball|basketball|gumball|balloon|rubber duck|rubber chicken",
	&"plain": "plastic|spray bottle|coin cup|puzzle jar|jar lid|snow globe|spectacles|magnifying|looking|light bulb|disk pack|record",
	&"soft": "hot-water bottle|towel|cloth|coat|hat|cap|glove|gloves|mitten|scarf|scarves|pillow|blanket|shirt|gown|jacket|robe|plush|bear|handkerchief|bandage|sponge|laundry|apron|sandbag|bag|flower|flowers|lily|carnation|bouquet|wreath|bread|loaf|cake|sandwich|marshmallow|popcorn|croissant|doughnut|foam|toast|shavings|hay|costume|dress|quilt|socks|rope|snowball|egg|taffy|butter",
	&"glass": "glass|cup|mug|teacup|saucer|plate|tumbler|goblet|coupe|bottle|vase|jar|carafe|champagne|decanter",
	&"stone": "stone|rock|pebble|brick|tile|coal|marble|boulder|hailstone|ice",
	&"metal": "key|keys|coin|coins|cent|nickel|quarter|token|wrench|can|tin|kettle|bucket|lantern|flashlight|bell|hammer|crowbar|horseshoe|trophy|pot|pan|tray|extinguisher|dagger|sword|scissors|snips|whistle|watch|clock|fuse|cartridge|spoon|fork|knife|ladle|shovel|trowel|badge|medal|gold|brass|silver|iron|steel|geiger|lb plate|reel",
	&"wood": "wooden|wood|stick|cane|broom|mop|pencil|chalk|box|pin|bat|paddle|cue|baton|pipe|mallet|brush|umbrella|bow|crate|ruler|yardstick",
}
const ROUND := "ball|orange|apple|lemon|egg|olive|marble|gumball|snowball|orb|tomato|onion"

static var _known: Dictionary[String, StringName] = {}


static func kind_of(item: Held) -> StringName:
	if item.made_of != &"":
		return item.made_of
	var title := item.title.to_lower()
	if not _known.has(title):
		_known[title] = _guess(title)
	return _known[title]


static func of(item: Held) -> Dictionary:
	return KINDS[kind_of(item)]


static func is_round(item: Held) -> bool:
	return of(item).get("round", false) or _names(item.title.to_lower(), ROUND)


## Only what is meant to be replaced: a cup or a glass, never the one of its kind.
static func breaks(item: Held) -> bool:
	return of(item).get("breaks", false) and not item.precious


static func _guess(title: String) -> StringName:
	for kind: StringName in WORDS:
		if _names(title, WORDS[kind]):
			return kind
	return &"plain"


static func _names(title: String, any: String) -> bool:
	return RegEx.create_from_string("\\b(?:%s)\\b" % any).search(title) != null
