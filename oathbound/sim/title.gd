class_name Title
extends RefCounted

const BARONY := 0
const COUNTY := 1
const DUCHY := 2
const KINGDOM := 3
const EMPIRE := 4

const FIELDS: Array[String] = ["id", "name", "tier", "holder", "dejure_parent", "liege", "law",
	"history", "regent", "nomination", "province", "colour", "playable", "development", "buildings",
	"people", "food", "order", "damage", "spent", "growth", "plague"]

var id: int = 0
var name: String = ""
var tier: int = COUNTY
var holder: int = 0
var dejure_parent: int = 0
var liege: int = 0
var law: String = "male_preference_primogeniture"
var history: Array = []
var regent: int = 0
var nomination: int = 0
var province: int = 0
var colour: String = ""
var playable: bool = false
var development: int = 0
var buildings: Array = []  # one entry for each level built
var people: int = 0
var food: int = 0
var order: int = 70
var damage: int = 0
var spent: int = 0
var growth: int = 0
var plague: int = 0

func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for field in FIELDS:
		out[field] = get(field)
	return out
