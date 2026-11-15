## The village: stalk bundles appear near the Hold, idle sprigs carry them to a post site (or, with
## every site built or none open, to the hearth as kindling). Built posts hold stalkers off until
## they are chewed through; the hearth burns down at night and widens the safe ring while it lasts.
class_name VillageSystem
extends RefCounted

const BUNDLE_EVERY: float = 40.0
const MAX_LOOSE: int = 3
const CHEW_REACH: float = 1.3
const CHEW_PER_SEC: float = 9.0


static func step(w: SimWorld, dt: float) -> void:
	var v: Village = w.village
	_ensure_sites(w)
	# the hearth burns while it is dark; fed, it widens the safe ring
	if w.clock.is_night() and v.fuel > 0.0:
		v.fuel = maxf(0.0, v.fuel - dt)
	w.hold.safe_bonus = Village.SAFE_BONUS * v.fed() + float(v.level() - 1)
	_mend(w, dt)
	# stalk bundles come to the Hold on a slow clock, a few at a time
	w.bundle_timer += dt
	if w.bundle_timer >= BUNDLE_EVERY:
		w.bundle_timer = 0.0
		var loose: int = 0
		for o: Entities.WorldObject in w.objects:
			if o.kind == "stalk" and not o.taken:
				loose += 1
		if loose < MAX_LOOSE and w.content.object("stalk_bundle") != null:
			var n: int = w.tick + w.clock.day * 7
			var ang: float = float(n) * 2.399963
			var p: Vector3 = w.hold.pos + Vector3(sin(ang), 0.0, cos(ang)) * (w.hold.radius * 0.55 + float(n % 3))
			w.spawn_object("stalk_bundle", w.push_out(p, 0.5))


## Eight sites round the Hold's ring, once per place the Hold has stood.
static func _ensure_sites(w: SimWorld) -> void:
	var v: Village = w.village
	for p: Dictionary in v.posts:
		if SimWorld.flat_dist(p["pos"], w.hold.pos) <= w.hold.safe_radius + 4.0:
			return
	for i: int in Village.SITES:
		var ang: float = float(i) / float(Village.SITES) * TAU + 0.3
		var at: Vector3 = w.ground(w.hold.pos + Vector3(sin(ang), 0.0, cos(ang)) * (w.hold.safe_radius - 1.2))
		v.posts.append({"pos": at, "progress": 0, "built": false, "hp": 0.0, "ob": -1})


## Where a stalk bundle goes: the open site nearest it, else the hearth.
static func site_for(w: SimWorld, from: Vector3) -> int:
	var best: int = -1
	var best_d: float = 1e9
	for i: int in w.village.posts.size():
		var p: Dictionary = w.village.posts[i]
		if bool(p["built"]) or SimWorld.flat_dist(p["pos"], w.hold.pos) > w.hold.safe_radius + 4.0:
			continue
		var d: float = SimWorld.flat_dist(p["pos"], from)
		if d < best_d:
			best_d = d
			best = i
	return best


## A bundle has arrived (CarrySystem._finish): it raises a post a third, or feeds the hearth.
static func deliver(w: SimWorld, o: Entities.WorldObject) -> String:
	var v: Village = w.village
	var i: int = site_for(w, o.pos)
	if i < 0:
		v.fuel = minf(Village.FUEL_MAX, v.fuel + Village.FUEL_PER_BUNDLE)
		w.events.push("hearth_fed", {"pos": w.hold.pos, "fed": v.fed()})
		return "Kindling: the hearth burns brighter"
	var p: Dictionary = v.posts[i]
	p["progress"] = int(p["progress"]) + 1
	if int(p["progress"]) >= Village.GOAL:
		_raise(w, p)
		return "Post raised (%d of %d)" % [v.built_count(), Village.SITES]
	w.events.push("post_progress", {"pos": p["pos"], "progress": int(p["progress"])})
	return "Post: %d of %d bundles" % [int(p["progress"]), Village.GOAL]


static func _raise(w: SimWorld, p: Dictionary) -> void:
	KnightSystem.grant_xp(w, 6)
	p["built"] = true
	p["hp"] = Village.POST_HP
	p["ob"] = w.obstacles.size()
	w.obstacles.append({"pos": p["pos"], "r": 0.5, "h": 1.6, "kind": "post"})
	w.nav_dirty = true
	if w.paths != null:
		w.paths.generation += 1
	w.events.push("post_built", {"pos": p["pos"]})


## Idle sprigs beside a hurt post mend it (4 health a second each).
static func _mend(w: SimWorld, dt: float) -> void:
	for p: Dictionary in w.village.posts:
		if not bool(p["built"]) or float(p["hp"]) >= Village.POST_HP:
			continue
		var hands: int = 0
		for s: Entities.Sprig in w.sprigs:
			if s.state == Entities.Sprig.State.IDLE and SimWorld.flat_dist(s.pos, p["pos"]) < 3.0:
				hands += 1
		if hands > 0:
			p["hp"] = minf(Village.POST_HP, float(p["hp"]) + 4.0 * float(hands) * dt)


## A stalker at a post chews it. Called for every night enemy each tick.
static func chew(w: SimWorld, e: Entities.Enemy, dt: float) -> void:
	for p: Dictionary in w.village.posts:
		if not bool(p["built"]):
			continue
		if SimWorld.flat_dist(e.pos, p["pos"]) > CHEW_REACH + 0.5:
			continue
		p["hp"] = float(p["hp"]) - CHEW_PER_SEC * w.enemy_type(e).post_chew * dt
		if float(p["hp"]) <= 0.0:
			p["built"] = false
			p["progress"] = 0
			p["hp"] = 0.0
			var ob: Dictionary = w.obstacles[int(p["ob"])]
			ob["r"] = -2.0 # the stone list only ever grows: a chewed post becomes a hole in it (no body is that thin)
			w.nav_dirty = true
			if w.paths != null:
				w.paths.generation += 1
			w.village.posts_lost_tonight += 1
			w.events.push("post_chewed", {"pos": p["pos"]})
		return
