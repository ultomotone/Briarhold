extends GutTest
## The living field: a night roster that grows with the days, roamers that move house, climate
## natives in their climates, and bosses with a purpose and a level.

var tables: ContentTables


func before_all() -> void:
	tables = ContentTables.load_all()


func _world(seed: int = 7) -> SimWorld:
	var w := SimWorld.new(tables, seed)
	Worldgen.populate(w)
	return w


func test_the_raid_is_only_stalkers_early_then_grows() -> void:
	var w := _world()
	w.clock.day = 2
	var m: Dictionary = EnemySystem.raid_mix(w)
	assert_eq(m.keys().size(), 1)
	w.clock.day = 4
	assert_true(EnemySystem.raid_mix(w).has("gloom_moth"))
	assert_false(EnemySystem.raid_mix(w).has("husk"))
	w.clock.day = 7
	var late: Dictionary = EnemySystem.raid_mix(w)
	assert_true(late.has("gloom_moth") and late.has("husk"))
	assert_true(EnemySystem.mix_text(w).contains("husk"))


func test_a_night_spawns_the_whole_mix() -> void:
	var w := _world()
	w.clock.day = 8
	w.enemies.clear()
	EnemySystem.on_night(w)
	var kinds: Dictionary = {}
	for e: Entities.Enemy in w.enemies:
		kinds[e.type_id] = true
	assert_true(kinds.has("night_stalker") and kinds.has("gloom_moth") and kinds.has("husk"))


func test_husks_chew_posts_faster() -> void:
	var w := _world()
	w.step(Commands.new(), SimWorld.FIXED_DT)
	for i: int in 3:
		CarrySystem._finish(w, w.spawn_object("stalk_bundle", w.hold.pos + Vector3(2, 0, 0)))
	var post: Dictionary = {}
	for p: Dictionary in w.village.posts:
		if bool(p["built"]):
			post = p
	var husk: Entities.Enemy = w.spawn_enemy("husk", post["pos"])
	VillageSystem.chew(w, husk, 1.0)
	assert_almost_eq(float(post["hp"]), Village.POST_HP - VillageSystem.CHEW_PER_SEC * 3.0, 0.01)


func test_roamers_move_house_and_stay_out_of_the_hold() -> void:
	var w := _world()
	var hog: Entities.Enemy = null
	for e: Entities.Enemy in w.enemies:
		if w.enemy_type(e).roams:
			hog = e
			break
	assert_not_null(hog)
	var t: Types.EnemyType = w.enemy_type(hog)
	var start: Vector3 = hog.home
	hog.state = Entities.Enemy.State.IDLE
	for i: int in 60 * 200:
		EnemySystem._roam(w, hog, t, SimWorld.FIXED_DT, 0.5)
		w.tick += 1
	assert_ne(hog.home, start, "it moved house")
	assert_gt(SimWorld.flat_dist(hog.home, w.hold.pos), w.hold.safe_radius)


func test_natives_live_in_their_climate() -> void:
	var w := _world(11)
	var found: Dictionary = {}
	for e: Entities.Enemy in w.enemies:
		var t: Types.EnemyType = w.enemy_type(e)
		if t.climate.is_empty():
			continue
		found[t.climate] = true
		var ci: int = {"arctic": 0, "desert": 1, "jungle": 2}[t.climate]
		assert_gte(w.field.climate(e.pos.x, e.pos.z)[ci], 0.6, "%s sits in its own climate" % t.name)
	assert_gt(found.size(), 0, "some natives were placed")


func test_bosses_have_a_purpose_and_a_level() -> void:
	var w := _world()
	var guardians: int = 0
	var bounties: int = 0
	for e: Entities.Enemy in w.enemies:
		if not w.enemy_type(e).boss:
			continue
		assert_gte(e.level, 2)
		if e.purpose == "guardian":
			guardians += 1
		elif e.purpose == "bounty":
			bounties += 1
	assert_gt(guardians, 0)
	assert_gt(bounties, 0)


func test_a_guardian_keeps_its_heartroot_locked_until_it_falls() -> void:
	var w := _world()
	var boss: Entities.Enemy = null
	for e: Entities.Enemy in w.enemies:
		if e.purpose == "guardian":
			boss = e
	var prize: Entities.WorldObject = null
	for o: Entities.WorldObject in w.objects:
		if o.guard_enemy == boss.id:
			prize = o
	assert_not_null(prize)
	assert_true(w.object_locked(prize))
	boss.state = Entities.Enemy.State.DEAD
	assert_false(w.object_locked(prize))


func test_a_bounty_boss_pays() -> void:
	var w := _world()
	var boss: Entities.Enemy = null
	for e: Entities.Enemy in w.enemies:
		if e.purpose == "bounty":
			boss = e
	var before: int = w.hold.value
	w.on_enemy_felled(boss, "test")
	assert_eq(w.hold.value, before + 300 * boss.level)


func test_a_felled_boss_returns_five_days_on_a_level_up() -> void:
	var w := _world()
	var boss: Entities.Enemy = null
	for e: Entities.Enemy in w.enemies:
		if w.enemy_type(e).boss:
			boss = e
	var lvl: int = boss.level
	var aid: String = boss.seed_id.substr(5)
	boss.state = Entities.Enemy.State.DEAD # Damage marks it dead, then reports the fall
	w.on_enemy_felled(boss, "test")
	w._end_tick()
	w.clock.day += 4
	EnemySystem._boss_returns(w)
	var back: int = 0
	for e: Entities.Enemy in w.enemies:
		if e.seed_id == "boss:" + aid and e.state != Entities.Enemy.State.DEAD:
			back += 1
	assert_eq(back, 0, "not yet, only four days")
	w.clock.day += 1
	EnemySystem._boss_returns(w)
	for e: Entities.Enemy in w.enemies:
		if e.seed_id == "boss:" + aid and e.state != Entities.Enemy.State.DEAD:
			back += 1
			assert_eq(e.level, lvl + 1)
			assert_eq(e.purpose, "bounty")
	assert_eq(back, 1)


func test_a_clean_night_extends_the_streak() -> void:
	var w := _world()
	w.lost_tonight = 0
	EnemySystem.on_dawn(w)
	EnemySystem.on_dawn(w)
	assert_eq(int(w.records["streak"]), 2)
	w.lost_tonight = 3
	EnemySystem.on_dawn(w)
	assert_eq(int(w.records["streak"]), 0)
	assert_eq(int(w.records["best_streak"]), 2)


func test_v6_fixture_loads_bosses_and_records() -> void:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save-v6.json"))
	var w: SimWorld = Serialize.from_doc(tables, v)
	assert_eq(int(w.boss_state["arena:0"]["extra"]), 1)
	assert_eq(int(w.records["best_streak"]), 4)


func test_far_beasts_run_cheap_and_still_move() -> void:
	var w := _world()
	w.knight.pos = Vector3(-200.0, 0.0, -200.0)
	w.knight.prev = w.knight.pos
	var roamer: Entities.Enemy = null
	for e: Entities.Enemy in w.enemies:
		if w.enemy_type(e).roams and SimWorld.flat_dist(e.pos, w.knight.pos) > EnemySystem.FAR_ZONE:
			roamer = e
			break
	assert_not_null(roamer)
	roamer.state = Entities.Enemy.State.IDLE
	var start: Vector3 = roamer.pos
	var cmd := Commands.new()
	for i: int in 60 * 20:
		w.step(cmd, SimWorld.FIXED_DT)
	assert_gt(SimWorld.flat_dist(roamer.pos, start), 0.5, "far beasts still amble")
