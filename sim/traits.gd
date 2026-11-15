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


const XP_PER_LEVEL: int = 25
const MAX_LEVEL: int = 5


static func level(s: Entities.Sprig) -> int:
	return mini(MAX_LEVEL, 1 + s.xp / XP_PER_LEVEL)


## A sprig earns experience by doing: each slap and each load it helps bring home.
static func earn(w: SimWorld, s: Entities.Sprig, amount: int) -> void:
	var before: int = level(s)
	s.xp += amount
	if level(s) > before:
		w.events.push("sprig_level", {"pos": s.pos, "type": s.type_id, "level": level(s)})


static func damage_mult(s: Entities.Sprig) -> float:
	return (1.15 if s.trait_id == "brave" else 1.0) * (1.0 + 0.04 * float(level(s) - 1))


static func carry_mult(s: Entities.Sprig) -> float:
	return (1.12 if s.trait_id == "keen" else 1.0) * (1.0 + 0.04 * float(level(s) - 1))


static func walk_mult(s: Entities.Sprig) -> float:
	return 1.06 if s.trait_id == "cheery" else 1.0
