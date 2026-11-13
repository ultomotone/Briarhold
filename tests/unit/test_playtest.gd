extends GutTest
## S001, the hand-playtest harness: a scripted run through the sim that plays the way he does
## (pluck at a shrine, throw at a load, wait for the haul, walk the field, hold the Hold at dusk)
## and fails on the things a player would call bugs: a body outside the field or inside a stone, a
## NaN, a follower that sits stranded while he stands next to it, a sprig under the world.

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func _nearest_load(w: SimWorld, from: Vector3) -> Entities.WorldObject:
	var best: Entities.WorldObject = null
	var best_d: float = 1e9
	for o: Entities.WorldObject in w.objects:
		if o.kind != "pellet" or o.taken:
			continue
		# a load lying in a pool or a vent is a different exercise (drowning, burning); this run
		# plays the ordinary haul
		var unsafe: bool = false
		for hz: Entities.HazardZone in w.hazards:
			if SimWorld.flat_dist(o.pos, hz.pos) < hz.radius + 6.0:
				unsafe = true
		for nb: Dictionary in w.nav_blockers:
			if SimWorld.flat_dist(o.pos, nb["pos"]) < float(nb["r"]) + 6.0:
				unsafe = true
		# nor one behind a closed gate: sprigs thrown in cannot walk out again, by design
		for g: Entities.Gate in w.gates:
			if not g.open and SimWorld.flat_dist(o.pos, g.pos) < 12.0:
				unsafe = true
		# nor one inside a tipped pot or a hollow log: followers steer in straight lines (no
		# pathing), so a squad thrown into a concave shape cannot walk back out. Known limit.
		for ob: Dictionary in w.obstacles:
			var kind: String = str(ob.get("kind", ""))
			if (kind.begins_with("pot") or kind.begins_with("hollow")) and SimWorld.flat_dist(o.pos, ob["pos"]) < 5.0:
				unsafe = true
				break
		if unsafe:
			continue
		var d: float = SimWorld.flat_dist(o.pos, from)
		if d < best_d:
			best_d = d
			best = o
	return best


## Walk toward p with the same input the keyboard gives: a unit direction, re-read every tick.
func _walk_to(w: SimWorld, cmd: Commands, p: Vector3, stop: float, max_s: float, check: Callable) -> bool:
	var n: int = int(max_s / SimWorld.FIXED_DT)
	for i: int in n:
		var d: Vector3 = p - w.knight.pos
		d.y = 0.0
		if d.length() <= stop:
			cmd.move_dir = Vector3.ZERO
			return true
		cmd.move_dir = d.normalized()
		cmd.cursor = p
		_tick(w, cmd, check)
	cmd.move_dir = Vector3.ZERO
	return false


func _tick(w: SimWorld, cmd: Commands, check: Callable) -> void:
	w.step(cmd, SimWorld.FIXED_DT)
	cmd.clear_pulses()
	check.call()


func _wait(w: SimWorld, cmd: Commands, seconds: float, check: Callable) -> void:
	cmd.move_dir = Vector3.ZERO
	for i: int in int(seconds / SimWorld.FIXED_DT):
		_tick(w, cmd, check)


func _audit(w: SimWorld, problems: Array[String], label: String) -> void:
	var k: Entities.Knight = w.knight
	var b: float = w.field.bound + 0.5
	if is_nan(k.pos.x) or is_nan(k.pos.y) or is_nan(k.pos.z) or is_inf(k.pos.x):
		problems.append("%s: knight position is not a number" % label)
		return
	if absf(k.pos.x) > b or absf(k.pos.z) > b:
		problems.append("%s: knight outside the field at %s" % [label, k.pos])
	if w.blocked(k.pos, 0.15):
		problems.append("%s: knight inside a stone at %s" % [label, k.pos])
	for s: Entities.Sprig in w.sprigs:
		if is_nan(s.pos.x) or is_nan(s.pos.y) or is_nan(s.pos.z):
			problems.append("%s: sprig %d position is not a number" % [label, s.id])
			continue
		if absf(s.pos.x) > b or absf(s.pos.z) > b:
			problems.append("%s: sprig %d outside the field at %s" % [label, s.id, s.pos])
		var g: float = w.ground(s.pos).y
		if s.state != Entities.Sprig.State.THROWN and s.state != Entities.Sprig.State.ATTACK and s.state != Entities.Sprig.State.CARRY:
			if s.pos.y < g - 1.0 or s.pos.y > g + 3.0:
				problems.append("%s: sprig %d is %.1f m off the ground (%s)" % [label, s.id, s.pos.y - g, s.state])
		if s.state == Entities.Sprig.State.FOLLOW or s.state == Entities.Sprig.State.IDLE:
			if w.blocked(s.pos, -0.08):
				problems.append("%s: sprig %d is inside a stone at %s" % [label, s.id, s.pos])


func _hist(w: SimWorld) -> String:
	var names: PackedStringArray = ["follow", "idle", "thrown", "carry", "attack", "charge", "dead"]
	var n: Dictionary = {}
	for s: Entities.Sprig in w.sprigs:
		var key: String = names[s.state]
		n[key] = int(n.get(key, 0)) + 1
	return str(n)


func _play(seed: int) -> Dictionary:
	var w := SimWorld.new(tables, seed)
	Worldgen.populate(w)
	var cmd := Commands.new()
	var problems: Array[String] = []
	var label: String = "seed %d" % seed
	var tickc: Array = [0]
	var check: Callable = func() -> void:
		tickc[0] += 1
		if tickc[0] % 20 == 0 and problems.size() < 12:
			_audit(w, problems, label + " t=%.0fs" % (float(tickc[0]) / 60.0))
	var stats: Dictionary = {"delivered": 0, "stranded": 0, "squad_recalled": 0, "squad_after_loop": 0}
	# 1. pluck at the first shrine
	var sh: Entities.Shrine = w.shrines[0]
	w.knight.pos = w.ground(sh.pos + Vector3(1.6, 0.0, 0.0))
	w.knight.prev = w.knight.pos
	cmd.pluck_held = true
	_wait(w, cmd, 5.0, check)
	cmd.pluck_held = false
	var squad: int = w.squad_count()
	# 2. walk to the nearest load and throw the squad at it
	var load: Entities.WorldObject = _nearest_load(w, w.knight.pos)
	if load != null:
		_walk_to(w, cmd, load.pos, 5.0, 40.0, check)
		cmd.cursor = load.pos
		for i: int in 8:
			cmd.throw_pressed = true
			_tick(w, cmd, check)
			_wait(w, cmd, 0.3, check)
		_wait(w, cmd, 20.0, check)
		# whistle them back from where the haul left them (no navmesh runs headless, so a load
		# that cannot be routed home is left where it lay and its carriers go idle beside it)
		cmd.cursor = load.pos
		cmd.whistle_held = true
		_wait(w, cmd, 4.0, check)
		cmd.whistle_held = false
	stats["squad_recalled"] = w.squad_count()
	# 3. walk the field in a long loop (the beasts are cleared: this run audits movement, and a
	# gnome walking a straight line through a hog's cone is meant to go down) (through whatever is in the way) with the squad behind him
	w.enemies.clear()
	var loop: Array[Vector3] = []
	for a: int in 6:
		var ang: float = float(a) / 6.0 * TAU + float(seed)
		loop.append(w.ground(w.hold.pos + Vector3(sin(ang), 0.0, cos(ang)) * (26.0 + 6.0 * float(a % 3))))
	for p: Vector3 in loop:
		_walk_to(w, cmd, p, 1.0, 12.0, check)
		# a swing at the air and a whistle on the way: nothing here should ever break
		cmd.strike = true
		_tick(w, cmd, check)
		_wait(w, cmd, 0.5, check)
	stats["squad_after_loop"] = w.squad_count()
	# 4. stand still: followers must come to him (a stranded one is a bug)
	_wait(w, cmd, 9.0, check)
	var k: Entities.Knight = w.knight
	for s: Entities.Sprig in w.sprigs:
		if s.state == Entities.Sprig.State.FOLLOW and SimWorld.flat_dist(s.pos, k.pos) > 9.0:
			stats["stranded"] += 1
	# 5. dusk at the Hold: the clock jumps to nightfall and he holds the ring for half a minute
	w.knight.pos = w.ground(w.hold.pos + Vector3(2.0, 0.0, 0.0))
	w.knight.prev = w.knight.pos
	w.clock.time = w.clock.day_seconds - 5.0
	cmd.whistle_held = true
	_wait(w, cmd, 30.0, check)
	cmd.whistle_held = false
	stats["problems"] = problems
	stats["squad_start"] = squad
	stats["delivered"] = w.lost_total
	stats["squad_end"] = w.squad_count()
	stats["knight"] = w.knight.pos
	return stats


func test_scripted_run_seed_7() -> void:
	var r: Dictionary = _play(7)
	gut.p("seed 7: squad %d, recalled %d, end %d, stranded %d, ended at %s" % [r["squad_start"], r["squad_recalled"], r["squad_end"], r["stranded"], r["knight"]])
	for p: String in r["problems"]:
		fail_test(p)
	assert_gt(int(r["squad_start"]), 0, "plucking raised a squad")
	assert_gt(int(r["squad_recalled"]), 0, "the whistle brings them back from a haul")
	assert_eq(int(r["squad_after_loop"]), int(r["squad_recalled"]), "a long march does not shed the squad")
	assert_eq(int(r["stranded"]), 0, "no follower is left stranded beside a standing gnome")


func test_scripted_run_seed_23() -> void:
	var r: Dictionary = _play(23)
	gut.p("seed 23: squad %d, recalled %d, end %d, stranded %d, ended at %s" % [r["squad_start"], r["squad_recalled"], r["squad_end"], r["stranded"], r["knight"]])
	for p: String in r["problems"]:
		fail_test(p)
	assert_gt(int(r["squad_start"]), 0)
	assert_gt(int(r["squad_recalled"]), 0)
	assert_eq(int(r["squad_after_loop"]), int(r["squad_recalled"]), "a long march does not shed the squad")
	assert_eq(int(r["stranded"]), 0)
