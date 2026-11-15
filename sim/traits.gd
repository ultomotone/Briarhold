## Sprig personalities: one fixed trait each, a small deterministic edge. Never a roll.
class_name Traits
extends RefCounted

const IDS: PackedStringArray = ["brave", "keen", "sturdy", "cheery"]

const NAMES: Dictionary = {"brave": "Brave", "keen": "Keen", "sturdy": "Sturdy", "cheery": "Cheery"}
const LINES: Dictionary = {
	"brave": "hits 15% harder",
	"keen": "carries 12% faster",
	"sturdy": "survives the first deadly blow",
	"cheery": "walks 6% faster",
}


static func damage_mult(s: Entities.Sprig) -> float:
	return 1.15 if s.trait_id == "brave" else 1.0


static func carry_mult(s: Entities.Sprig) -> float:
	return 1.12 if s.trait_id == "keen" else 1.0


static func walk_mult(s: Entities.Sprig) -> float:
	return 1.06 if s.trait_id == "cheery" else 1.0
