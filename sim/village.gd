## What the sprigs have built at the Hold: palisade posts on the ring and the fuel in the hearth.
## Persistent (save v4). A post is a site until three stalk bundles have been carried to it, then
## it stands: an obstacle stalkers must go round or chew through. The hearth burns at night.
class_name Village
extends RefCounted

const GOAL: int = 3 # stalk bundles to raise a post
const POST_HP: float = 60.0
const SITES: int = 8
const FUEL_PER_BUNDLE: float = 120.0
const FUEL_MAX: float = 480.0
const SAFE_BONUS: float = 2.5 # metres the safe ring widens with a full hearth

## {"pos": Vector3, "progress": int, "built": bool, "hp": float, "ob": int (index in obstacles)}
var posts: Array[Dictionary] = []
var fuel: float = 0.0
var posts_lost_tonight: int = 0


func built_count() -> int:
	var n: int = 0
	for p: Dictionary in posts:
		if bool(p["built"]):
			n += 1
	return n


## The camp's level (1 to 4): a post-ring and a fed hearth. Each level past the first widens the
## safe ring by a metre. Never lost on its own; a chewed post only has to be raised again.
func level() -> int:
	return 1 + built_count() / 3 + (1 if fed() > 0.5 else 0)


## 0..1: how well the hearth is fed.
func fed() -> float:
	return clampf(fuel / (FUEL_MAX * 0.5), 0.0, 1.0)
