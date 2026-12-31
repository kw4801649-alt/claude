class_name Character
extends RefCounted

const SKILLS: Array[String] = ["diplomacy", "war", "stewardship", "intrigue", "learning"]
const FIELDS: Array[String] = ["id", "name", "epithet", "sex", "birth", "death", "father",
	"mother", "spouse", "former_spouses", "children", "dynasty", "house", "culture", "faith",
	"traits", "skills", "health", "fertility", "stress", "gold", "prestige", "piety", "claims",
	"provenance", "friend", "ill", "adult", "landed", "pregnant", "focus", "xp", "perks", "court", "renown"]

var id: int = 0
var name: String = ""
var epithet: String = ""
var sex: String = "m"
var birth: int = 0
var death: int = 0
var father: int = 0
var mother: int = 0
var spouse: int = 0
var former_spouses: Array = []
var children: Array = []
var dynasty: int = 0
var house: int = 0
var culture: String = ""
var faith: String = ""
var traits: Array = []
var skills: Dictionary = {"diplomacy": 5, "war": 5, "stewardship": 5, "intrigue": 5, "learning": 5}
var health: int = 1000
var fertility: int = 1000
var stress: int = 0
var gold: int = 0
var prestige: int = 0
var piety: int = 0
var claims: Array = []
var provenance: String = "generated"
var friend: int = 0
var ill: bool = false
var adult: bool = false
var landed: bool = false
var pregnant: bool = false
var focus: String = ""
var xp: int = 0
var perks: Array = []
var court: int = 0
var renown: int = 0

func is_alive() -> bool:
	return death == 0

func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for field in FIELDS:
		out[field] = get(field)
	return out
