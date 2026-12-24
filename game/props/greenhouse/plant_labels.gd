class_name GreenhousePlantLabels
## What the Society wrote on the plant labels: the common name, a short name for
## watering, the Latin and a few remarks.

const LABELS: Dictionary[String, Array] = {
	"boston_fern": ["Boston fern", "fern", "Nephrolepis exaltata", "Not from Boston.", "Drops a leaf when company leaves."],
	"maidenhair": ["Maidenhair fern", "fern", "Adiantum capillus-veneris", "Easily hurt.", "Do not breathe on it with intent."],
	"birdsnest_fern": ["Bird's-nest fern", "fern", "Asplenium nidus", "Vacant.", "The birds were consulted."],
	"tree_fern": ["Soft tree fern", "tree fern", "Dicksonia antarctica", "Grows an inch a year. It is in no hurry.", "Older than the building."],
	"ghost_fern": ["Ghost fern", "fern", "Athyrium niponicum", "Brighter after dark.", "Counted twice. Different totals."],
	"monstera": ["Swiss cheese plant", "monstera", "Monstera deliciosa", "The holes are for the wind.", "Leaves no crumbs."],
	"calathea": ["Rattlesnake plant", "calathea", "Goeppertia insignis", "Folds up at night. Privately.", "Painted by nobody."],
	"hosta": ["Plantain lily", "hosta", "Hosta undulata", "Slugs respectfully declined.", "Happiest when overlooked."],
	"philodendron": ["Blushing philodendron", "philodendron", "Philodendron erubescens", "It heard what you said.", "Climbs when unattended."],
	"banana": ["Dwarf banana", "banana", "Musa acuminata", "Not a tree. Do not tell it.", "Bananas by appointment."],
	"bird_of_paradise": ["Bird of paradise", "bird of paradise", "Strelitzia reginae", "Facing the exit, as always.", "Does not migrate."],
	"anthurium": ["Flamingo flower", "anthurium", "Anthurium andraeanum", "The shine is its own.", "Never dusted. Never dusty."],
	"bromeliad": ["Urn plant", "bromeliad", "Aechmea fasciata", "Water the middle.", "Keeps a small pond. Members only."],
	"croton": ["Joseph's coat", "croton", "Codiaeum variegatum", "Dressed for a party in 1911.", "No two leaves agree."],
	"moth_orchid": ["Moth orchid", "orchid", "Phalaenopsis amabilis", "Turn off lamps at night. It drifts.", "In flower since the last inspection."],
	"slipper_orchid": ["Slipper orchid", "orchid", "Paphiopedilum insigne", "One slipper only. The other is sought.", "Size 4."],
	"begonia": ["Polka dot begonia", "begonia", "Begonia maculata", "Spots counted annually.", "Red underneath, like the ledger."],
	"hydrangea": ["Mophead hydrangea", "hydrangea", "Hydrangea macrophylla", "Changes color with the soil, or the subject.", "Thirsty. It says."],
	"foxglove": ["Foxglove", "foxglove", "Digitalis purpurea", "Not for the tea room.", "Foxes supplied their own sizes."],
	"lily": ["Turk's cap lily", "lily", "Lilium martagon", "Bows first.", "The pollen does not come out."],
	"iris": ["Bearded iris", "iris", "Iris germanica", "Shaves on Sundays.", "Named for a messenger. No messages."],
	"papyrus": ["Paper reed", "papyrus", "Cyperus papyrus", "Enough here for one short letter.", "Keep its feet wet."],
	"grass": ["Tufted hair grass", "grass", "Deschampsia cespitosa", "Yes, it is meant to be here.", "Please keep off."],
	"moss": ["Haircap moss", "moss", "Polytrichum commune", "Rolling stones, please note.", "Sat on once. Has forgiven."],
	"liverwort": ["Umbrella liverwort", "liverwort", "Marchantia polymorpha", "Rain expected, evidently.", "Good for nothing. Good."],
	"barrel_cactus": ["Golden barrel cactus", "cactus", "Echinocactus grusonii", "Hugged once, in 1926.", "Nearly spherical. Working on it."],
	"column_cactus": ["Torch cactus", "cactus", "Echinopsis spachiana", "One flower. One night. You missed it.", "Points up, to be helpful."],
	"prickly_pear": ["Prickly pear", "prickly pear", "Opuntia ficus-indica", "The fruit is worth it. Nobody agrees when.", "Loose spines are yours to keep."],
	"agave": ["Century plant", "agave", "Agave americana", "Blooms at 100. Now 99.", "Mind the points. It has several."],
	"aloe": ["Torch aloe", "aloe", "Aloe arborescens", "For burns, and burnt pride.", "Always in bloom by the time you ask."],
	"echeveria": ["Hen and chicks", "echeveria", "Echeveria elegans", "Three chicks at last count.", "Wears its own frost."],
	"euphorbia": ["Candelabra spurge", "euphorbia", "Euphorbia ingens", "Not a cactus. Gets that a lot.", "Do not light."],
	"living_stones": ["Living stones", "stones", "Lithops karasmontana", "Some are stones. Good luck.", "Eleven planted. Fourteen now."],
	"air_plant": ["Air plant", "air plant", "Tillandsia ionantha", "Lives on air and attention.", "Unattached."],
	"pitcher_plant": ["Trumpet pitcher", "pitcher plant", "Sarracenia flava", "Feeds itself, thank you.", "No flies since spring."],
	"pothos": ["Devil's ivy", "pothos", "Epipremnum aureum", "Not the same Ivy.", "Cannot be discouraged."],
	"spider_plant": ["Spider plant", "spider plant", "Chlorophytum comosum", "Young free to good homes.", "Eight-legged by coincidence."],
	"jasmine": ["Poet's jasmine", "jasmine", "Jasminum officinale", "Strongest at the hour you came in.", "Trained. Mostly obeys."],
	"dusty_miller": ["Dusty miller", "dusty miller", "Jacobaea maritima", "The dust is original.", "Do not polish."],
	"lambs_ear": ["Lamb's ear", "lamb's ear", "Stachys byzantina", "Go on, then.", "It is listening."],
	"gentian": ["Spring gentian", "gentian", "Gentiana verna", "The bluest thing on this floor.", "Brought down from a height. Kept at one."],
	"saxifrage": ["Rock foil", "saxifrage", "Saxifraga paniculata", "Breaks stones. Has all day.", "Neat by nature."],
}

## Now and then a label says one of these instead.
const ODD: Array[String] = [
	"Planted: tomorrow.", "Last watered: today.", "Donor: the plant.", "On loan. Lender unknown.", "This label is older than the plant.",
	"See other side. There is no other side.", "Please do not wake.", "Moved here by itself.", "Replaced yearly with the same one.",
	"If wilted, look away and back.", "Gift of I. V.", "Specimen 1 of 1 of 2.",
]


static func title(kind: String) -> String:
	return LABELS[kind][0]


## What to call it when watering: "fern".
static func short(kind: String) -> String:
	return LABELS[kind][1]


## The whole label, in two lines. About one in eight is odd.
static func text(kind: String, number: int) -> String:
	var words: Array = LABELS[kind]
	var remark: String = ODD[posmod(number * 5 + hash(kind), ODD.size())] if posmod(number * 31 + hash(kind), 8) == 0 else words[3 + posmod(number, words.size() - 3)]
	return "%s. %s.\n%s" % [words[0], words[2], remark]
