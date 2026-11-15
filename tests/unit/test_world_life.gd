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
