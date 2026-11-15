## Transient effects driven by SimEvents: damage numbers with their cause, the whistle ring, the
## throw arc, a puff where a sprig was lost, the telegraph flash. Pools, no allocation per frame.
class_name FxView
extends Node3D

var pal: PaletteData
var _numbers: Array[Label3D] = []
var _number_life: PackedFloat32Array = []
var _whistle: MeshInstance3D
var _arc: MeshInstance3D
var _arc_mesh: ImmediateMesh
var _arc_disc: MeshInstance3D
var _puffs: Array[MeshInstance3D] = []
var _puff_life: PackedFloat32Array = []
var _puff_max: PackedFloat32Array = []
var _puff_vel: PackedVector3Array = []
var _puff_grow: PackedFloat32Array = []
var _puff_alpha: PackedFloat32Array = []
var _sparks: Array[MeshInstance3D] = []
var _spark_life: PackedFloat32Array = []
var _spark_vel: PackedVector3Array = []
var _rings: Array[MeshInstance3D] = []
var _ring_life: PackedFloat32Array = []
var _ring_max: PackedFloat32Array = []
var _ring_radius: PackedFloat32Array = []
var _number_pop: PackedFloat32Array = []
var _stains: Array[MeshInstance3D] = []
var _stain_life: PackedFloat32Array = []
var _log: Array[String] = []
var reduced_motion: bool = false
var _met: Dictionary = {} # creature kinds already introduced in the log


func build(p: PaletteData) -> void:
	pal = p
	for i: int in 24:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 42
		l.outline_size = 8
		l.pixel_size = 0.006
		l.visible = false
		add_child(l)
		_numbers.append(l)
		_number_life.append(0.0)
		_number_pop.append(0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.94
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 4
	_whistle = MeshInstance3D.new()
	_whistle.mesh = ring
	var wm := StandardMaterial3D.new()
	wm.albedo_color = pal.col("whistle_ring")
	wm.emission_enabled = true
	wm.emission = pal.col("whistle_ring")
	wm.emission_energy_multiplier = 2.0
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color.a = 0.8
	_whistle.material_override = wm
	_whistle.visible = false
	_whistle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_whistle)
	_arc_mesh = ImmediateMesh.new()
	_arc = MeshInstance3D.new()
	_arc.mesh = _arc_mesh
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.albedo_color = pal.col("arc_line")
	am.no_depth_test = true
	_arc.material_override = am
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arc)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.03
	disc.radial_segments = 16
	_arc_disc = MeshInstance3D.new()
	_arc_disc.mesh = disc
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = pal.col("arc_line")
	dm.albedo_color.a = 0.7
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_disc.material_override = dm
	_arc_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arc_disc)
	for i: int in 48:
		var m := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.3
		sp.height = 0.6
		sp.radial_segments = 8
		sp.rings = 4
		m.mesh = sp
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.9, 0.9, 0.8, 0.8)
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = pm
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_puffs.append(m)
		_puff_life.append(0.0)
		_puff_max.append(0.7)
		_puff_vel.append(Vector3.ZERO)
		_puff_grow.append(2.2)
		_puff_alpha.append(0.8)
	# sparks: tiny hot specks thrown off a hit, falling under gravity
	for i: int in 64:
		var m := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.04
		sp.height = 0.08
		sp.radial_segments = 4
		sp.rings = 2
		m.mesh = sp
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = Color(1.0, 0.9, 0.6)
		pm.emission_enabled = true
		pm.emission = Color(1.0, 0.8, 0.4)
		pm.emission_energy_multiplier = 3.0
		m.material_override = pm
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_sparks.append(m)
		_spark_life.append(0.0)
		_spark_vel.append(Vector3.ZERO)
	# stains: marks that stay on the ground a while and fade (scorch, crater, sap, spatter)
	for i: int in 28:
		var disc2 := CylinderMesh.new()
		disc2.top_radius = 1.0
		disc2.bottom_radius = 1.0
		disc2.height = 0.01
		disc2.radial_segments = 20
		var sm := MeshInstance3D.new()
		sm.mesh = disc2
		var stm := StandardMaterial3D.new()
		stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stm.albedo_color = Color(0.1, 0.1, 0.1, 0.5)
		sm.material_override = stm
		sm.visible = false
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sm)
		_stains.append(sm)
		_stain_life.append(0.0)
	# shockwave rings for slams and eruptions
	for i: int in 6:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.9
		tor.outer_radius = 1.0
		tor.rings = 40
		tor.ring_segments = 4
		var m := MeshInstance3D.new()
		m.mesh = tor
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.albedo_color = Color(1.0, 1.0, 1.0, 0.6)
		m.material_override = rm
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_rings.append(m)
		_ring_life.append(0.0)
		_ring_max.append(0.5)
		_ring_radius.append(3.0)


func handle(ev: Dictionary) -> void:
	var kind: String = ev["kind"]
	match kind:
		"damage":
			var amount: float = float(ev["amount"])
			var cause: String = str(ev["cause"])
			var target: String = str(ev["target"])
			if target == "knight":
				_number(ev["pos"] + Vector3(0.0, 1.6, 0.0), "-%d  %s" % [int(roundf(amount)), cause], pal.col("hud_warn"))
				if amount >= 3.0:
					spark_burst(ev["pos"] + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.35, 0.25), 10, 4.5)
			elif amount >= 1.0:
				var col: Color = pal.col("damage_number_backstrike") if cause == "Backstrike" else pal.col("damage_number")
				_number(ev["pos"] + Vector3(0.0, 0.4, 0.0), "%d  %s" % [int(roundf(amount)), cause], col, 1.5 if cause == "Finisher" else (1.35 if (cause == "Backstrike" or amount >= 20.0) else 1.0))
				if cause == "Finisher":
					spark_burst(ev["pos"], Color(1.0, 0.75, 0.3), 22, 7.5)
					ring(ev["pos"] - Vector3(0.0, 0.4, 0.0), 2.4, Color(1.0, 0.85, 0.5), 0.35)
				elif cause == "Sword" or cause == "Backstrike":
					spark_burst(ev["pos"], Color(1.0, 0.85, 0.5) if cause == "Sword" else Color(1.0, 0.55, 0.3), 14 if cause == "Backstrike" else 9, 5.5)
				elif target == "enemy":
					spark_burst(ev["pos"], Color(1.0, 0.95, 0.75), 3, 2.6)
		"sprig_lost":
			_puff(ev["pos"] + Vector3(0.0, 0.4, 0.0), Color(0.3, 0.3, 0.3, 0.85))
			_note("%s sprig %s" % [_cap(str(ev["type"])), str(ev["cause"])])
		"delivered":
			_note(str(ev["text"]))
			_puff(ev["pos"] + Vector3(0.0, 0.6, 0.0), Color(1.0, 0.95, 0.7, 0.9))
		"absorb":
			_puff(ev["to"], pal.col("shrine_glow"))
		"seed":
			_puff(ev["pos"] + Vector3(0.0, 2.3, 0.0), pal.col("sprig_" + str(ev["type"])).lightened(0.4))
		"stored_in":
			_puff(ev["pos"], pal.col("sprig_" + str(ev["type"])).lightened(0.3))
		"arrivals":
			var v: bool = bool(ev["visitor"])
			var beast: String = str(ev.get("beast", ""))
			var also: String = ""
			if not beast.is_empty():
				also = ". A %s has moved in somewhere" % _enemy_name(beast)
			_note("Day %d: %d beetles in the field%s%s" % [int(ev["day"]), int(ev["beetles"]), ", and something big came in from the rim" if v else "", also])
		"posy_grew":
			_puff(ev["pos"] + Vector3(0.0, 1.2, 0.0), pal.col("sprig_" + str(ev["type"])).lightened(0.5))
		"region_found":
			_note("Found: %s. %s" % [str(ev["name"]), str(ev["line"])])
		"camp_found":
			_note("Found: %s. Hold T at its beacon to move the Hold here." % str(ev["name"]))
		"arena_found":
			var pp2: String = str(ev.get("purpose", ""))
			var tail: String = " It guards a Heartroot: fell it to lift it." if pp2 == "guardian" else (" It pays a bounty when it falls." if pp2 == "bounty" else "")
			_note("%s. %s: %s%s" % [str(ev["name"]), str(ev["boss"]), str(ev["line"]), tail])
		"camp_moved":
			_note("The Hold is at %s now. The shrines came too." % str(ev["name"]))
		"frozen":
			_puff(ev["pos"] + Vector3(0.0, 0.8, 0.0), pal.col("sprig_frost"))
			_note("Frozen solid.")
		"thawed":
			pass
		"stuck":
			_note("%s can't be carried home from there. Some other sprig could." % str(ev["name"]))
		"withdraw":
			_puff(ev["pos"], pal.col("sprig_" + str(ev["type"])).lightened(0.4))
		"stored":
			_note("Field full (%d). Seed kept inside; a Heartroot widens the field." % int(ev["cap"]))
		"enemy_felled":
			_note("Felled: " + _enemy_name(str(ev["type"])))
			var ft: Types.EnemyType = Content.tables.enemy(str(ev["type"]))
			if ft != null:
				stain(ev["pos"], maxf(0.8, ft.radius * 1.6), pal.col(ft.colour_key).darkened(0.35), 40.0)
			spark_burst(ev["pos"] + Vector3(0.0, 0.6, 0.0), Color(1.0, 0.8, 0.4), 22, 6.5)
			_puff(ev["pos"] + Vector3(0.0, 0.5, 0.0), Color(0.85, 0.8, 0.7, 0.7), 0.6, 1.8, Vector3(0.0, 0.6, 0.0), 0.6)
		"telegraph":
			# the first wind-up of each kind says what it is and how it fights
			var kind_id: String = str(ev["type"])
			if not _met.has(kind_id):
				_met[kind_id] = true
				var et: Types.EnemyType = Content.tables.enemy(kind_id)
				if et != null and not et.line.is_empty():
					_note("%s: %s" % [et.name, et.line])
		"dodge":
			dust(ev["pos"], 1.2)
			dust(ev["pos"] + Vector3(0.3, 0.0, 0.2), 0.9)
		"slam":
			stain(ev["pos"], 3.2, Color(0.15, 0.1, 0.07), 30.0)
			_puff(ev["pos"] + Vector3(0.0, 0.2, 0.0), pal.col("terrain_loam").lightened(0.3))
			ring(ev["pos"], 4.5, pal.col("terrain_loam").lightened(0.5), 0.45)
			for k: int in 6:
				var a: float = float(k) / 6.0 * TAU
				_puff(ev["pos"] + Vector3(sin(a) * 1.2, 0.2, cos(a) * 1.2), pal.col("terrain_loam").lightened(0.35), 0.5, 2.6, Vector3(sin(a), 0.5, cos(a)) * 1.6, 0.7)
		"erupt":
			stain(ev["pos"], 2.4, Color(0.18, 0.12, 0.08), 30.0)
			_puff(ev["pos"] + Vector3(0.0, 0.3, 0.0), pal.col("terrain_loam").lightened(0.2))
			ring(ev["pos"], 3.2, pal.col("terrain_loam").lightened(0.4), 0.4)
			spark_burst(ev["pos"] + Vector3(0.0, 0.3, 0.0), pal.col("terrain_loam").lightened(0.5), 12, 5.0)
		"dazed":
			_puff(ev["pos"] + Vector3(0.0, 1.6, 0.0), pal.col("hud_accent"))
		"breath":
			var yaw: float = float(ev["yaw"])
			var hz_col: Color = pal.col("hazard_poison") if str(ev["hazard"]) == "poison" else pal.col("vent_fire")
			stain(ev["pos"] + Vector3(sin(yaw) * 2.4, 0.0, cos(yaw) * 2.4), 1.8, hz_col.darkened(0.7), 25.0)
			_puff(ev["pos"] + Vector3(sin(yaw) * 1.4, 0.8, cos(yaw) * 1.4), hz_col)
		"gust", "leap", "rush", "burrow":
			pass
		"level_up":
			_note("Level %d. A point to spend (J, Gnome)." % int(ev["level"]))
			spark_burst(ev["pos"] + Vector3(0.0, 1.2, 0.0), Color(1.0, 0.9, 0.4), 18, 5.0)
			ring(ev["pos"], 3.0, Color(1.0, 0.9, 0.5), 0.5)
		"boss_returned":
			_note("%s has returned, level %d." % [str(ev["name"]), int(ev["level"])])
		"sprig_level":
			_puff(ev["pos"] + Vector3(0.0, 1.4, 0.0), Color(1.0, 0.95, 0.5, 0.8), 0.2, 2.4, Vector3(0.0, 1.0, 0.0), 0.5)
		"shrugged":
			_puff(ev["pos"] + Vector3(0.0, 0.5, 0.0), Color(1.0, 1.0, 1.0, 0.7), 0.2, 2.2, Vector3(0.0, 0.6, 0.0), 0.4)
		"gate_opened":
			_note("The bramble gate falls")
		"bounty":
			_note("Bounty: +%d value, %d seeds" % [int(ev["value"]), int(ev["seeds"])])
			spark_burst(ev["pos"] + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.85, 0.3), 26, 7.0)
		"post_built":
			_note("A post stands on the ring")
			_puff(ev["pos"] + Vector3(0.0, 0.5, 0.0), Color(0.8, 0.7, 0.45, 0.6), 0.3, 2.0, Vector3(0.0, 0.6, 0.0), 0.5)
		"post_chewed":
			_note("A stalker chewed through a post")
			spark_burst(ev["pos"] + Vector3(0.0, 0.8, 0.0), Color(0.7, 0.45, 0.2), 10, 3.5)
		"hearth_fed":
			spark_burst(ev["pos"] + Vector3(0.0, 2.7, 0.0), Color(1.0, 0.6, 0.2), 10, 3.0)
		"dusk_warning":
			_note("Dusk soon: %s tonight. The Hold's ring is safe ground." % str(ev.get("mix", "stalkers")))
		"night":
			_note("Night. Something is out there.")
		"morning":
			var posts_lost: int = int(ev.get("posts", 0))
			_note("Morning. Lost in the night: %d%s" % [int(ev["lost"]), (", posts chewed through: %d" % posts_lost) if posts_lost > 0 else ""])
		"raid":
			_note("%d stalkers at the rim" % int(ev["count"]))
		"knight_down":
			_note("Down. The Hold takes you back.")
		"shrine_rooted":
			_note(_cap(str(ev["type"])) + " shrine rooted at the Hold")
		"offline":
			_note("While away: %d nights, %d lost, %d matured" % [int(ev["nights"]), int(ev["lost"]), int(ev["matured"])])
		"status":
			if str(ev.get("status", "")) == "drowning":
				splash(ev["pos"], 1.0)
		"throw":
			_puff(ev["pos"] + Vector3(0.0, 0.9, 0.0), Color(1.0, 1.0, 1.0, 0.5), 0.15, 2.0, Vector3(0.0, 0.5, 0.0), 0.3)
		"pluck", "whistle", "rooted", "matured", "shake", "bite", "dismiss", "charge", "enemy_woke", "lost_follow", "knight_up", "dawn":
			pass


func notes() -> Array[String]:
	return _log


func _note(s: String) -> void:
	_log.append(s)
	if _log.size() > 6:
		_log.pop_front()


func _enemy_name(id: String) -> String:
	var et: Types.EnemyType = Content.tables.enemy(id)
	return et.name if et != null else _cap(id.replace("_", " "))


func _cap(s: String) -> String:
	if s.is_empty():
		return s
	return s.substr(0, 1).to_upper() + s.substr(1)


func _number(p: Vector3, text: String, col: Color, size: float = 1.0) -> void:
	var best: int = 0
	var best_life: float = 1e9
	for i: int in _numbers.size():
		if _number_life[i] < best_life:
			best_life = _number_life[i]
			best = i
	var l: Label3D = _numbers[best]
	l.text = text
	l.modulate = col
	l.outline_modulate = Color(0.05, 0.05, 0.05, 0.9)
	l.global_position = p + Vector3(float(best % 3) * 0.25 - 0.25, 0.0, 0.0)
	l.visible = true
	l.pixel_size = 0.006 * size
	_number_pop[best] = 1.0
	_number_life[best] = 1.4


func _puff(p: Vector3, col: Color, start: float = 0.4, grow: float = 2.2, vel: Vector3 = Vector3.ZERO, life: float = 0.7) -> void:
	var slot: int = -1
	var oldest: float = 1e9
	for i: int in _puffs.size():
		if _puff_life[i] <= 0.0:
			slot = i
			break
		if _puff_life[i] < oldest:
			oldest = _puff_life[i]
			slot = i
	var m: MeshInstance3D = _puffs[slot]
	m.global_position = p
	var mat: StandardMaterial3D = m.material_override
	mat.albedo_color = col
	m.scale = Vector3.ONE * start
	m.visible = true
	_puff_life[slot] = life
	_puff_max[slot] = life
	_puff_vel[slot] = vel
	_puff_grow[slot] = grow
	_puff_alpha[slot] = col.a if col.a > 0.0 else 0.8


## A footfall or a skid: a small low puff of ground-coloured dust.
func dust(p: Vector3, strength: float = 1.0) -> void:
	if reduced_motion:
		return
	var c: Color = pal.col("terrain_loam").lightened(0.45)
	c.a = 0.32 * clampf(strength, 0.0, 1.2)
	_puff(p + Vector3(0.0, 0.05, 0.0), c, 0.1 + 0.05 * strength, 1.1, Vector3(0.0, 0.35, 0.0), 0.42)


## n specks thrown out of p at up to `speed`, falling under gravity.
func spark_burst(p: Vector3, col: Color, n: int, speed: float) -> void:
	if reduced_motion:
		n = maxi(1, n / 3)
	var made: int = 0
	for i: int in _sparks.size():
		if made >= n:
			break
		if _spark_life[i] > 0.0:
			continue
		made += 1
		var m: MeshInstance3D = _sparks[i]
		m.global_position = p
		m.visible = true
		_spark_life[i] = 0.32 + 0.05 * float((i * 7) % 5)
		# deterministic spread from the slot number: a fan, never a clump
		var a: float = float(i) * 2.399963
		var up: float = 0.35 + 0.65 * float((i * 13) % 7) / 6.0
		var sp: float = speed * (0.45 + 0.55 * float((i * 5) % 4) / 3.0)
		_spark_vel[i] = Vector3(cos(a) * (1.0 - up * 0.5), up, sin(a) * (1.0 - up * 0.5)) * sp
		var mat: StandardMaterial3D = m.material_override
		mat.albedo_color = col
		mat.emission = col
		m.scale = Vector3.ONE


## An expanding ring on the ground: a shockwave.
func ring(p: Vector3, radius: float, col: Color, life: float) -> void:
	if reduced_motion:
		return
	for i: int in _rings.size():
		if _ring_life[i] > 0.0:
			continue
		var m: MeshInstance3D = _rings[i]
		m.global_position = p + Vector3(0.0, 0.1, 0.0)
		m.scale = Vector3(0.3, 1.0, 0.3)
		m.visible = true
		_ring_life[i] = life
		_ring_max[i] = life
		_ring_radius[i] = radius
		var mat: StandardMaterial3D = m.material_override
		mat.albedo_color = Color(col.r, col.g, col.b, 0.65)
		return


## A mark on the ground that fades over `life` seconds. The oldest goes when the pool is full.
func stain(p: Vector3, radius: float, col: Color, life: float = 22.0) -> void:
	if reduced_motion:
		life *= 0.5
	var slot: int = 0
	var low: float = 1e9
	for i: int in _stains.size():
		if _stain_life[i] <= 0.0:
			slot = i
			low = -1.0
			break
		if _stain_life[i] < low:
			low = _stain_life[i]
			slot = i
	var m: MeshInstance3D = _stains[slot]
	m.global_position = p + Vector3(0.0, 0.06 + 0.002 * float(slot), 0.0)
	m.scale = Vector3(radius, 1.0, radius * (0.75 + 0.05 * float(slot % 5)))
	m.rotation.y = float(slot) * 1.7
	(m.material_override as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.55)
	m.visible = true
	_stain_life[slot] = life
	m.set_meta("life0", life)


## Water thrown up where something lands in a pool.
func splash(p: Vector3, strength: float = 1.0) -> void:
	_puff(p + Vector3(0.0, 0.2, 0.0), Color(0.75, 0.88, 1.0, 0.6), 0.2, 3.0, Vector3(0.0, 1.6, 0.0), 0.5)
	spark_burst(p + Vector3(0.0, 0.2, 0.0), Color(0.7, 0.88, 1.0), int(10.0 * strength), 4.5)
	ring(p, 1.6 * strength, Color(0.75, 0.9, 1.0), 0.45)


func whistle(pos: Vector3, radius: float, on: bool) -> void:
	_whistle.visible = on
	if on:
		_whistle.global_position = pos + Vector3(0.0, 0.12, 0.0)
		# a soft pulse breathes through the ring while it is held
		var pulse: float = 1.0 if reduced_motion else 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.012)
		_whistle.scale = Vector3(radius * pulse, 1.0, radius * pulse)
		var wm: StandardMaterial3D = _whistle.material_override
		wm.emission_energy_multiplier = 2.0 + (0.0 if reduced_motion else 0.8 * sin(Time.get_ticks_msec() * 0.012))


## hot: the throw would land on something to do (a beast, a load, a gate): the mark turns amber.
func arc(points: PackedVector3Array, on: bool, hot: bool = false) -> void:
	_arc.visible = on
	_arc_disc.visible = on
	var dm: StandardMaterial3D = _arc_disc.material_override
	var base: Color = Color(1.0, 0.72, 0.2) if hot else pal.col("arc_line")
	dm.albedo_color = Color(base.r, base.g, base.b, 0.85 if hot else 0.7)
	(_arc.material_override as StandardMaterial3D).albedo_color = base
	_arc_mesh.clear_surfaces()
	if not on or points.size() < 2:
		return
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p: Vector3 in points:
		_arc_mesh.surface_add_vertex(p)
	_arc_mesh.surface_end()
	_arc_disc.global_position = points[points.size() - 1] + Vector3(0.0, 0.04, 0.0)


func tick(delta: float) -> void:
	for i: int in _numbers.size():
		if _number_life[i] <= 0.0:
			continue
		_number_life[i] -= delta
		var l: Label3D = _numbers[i]
		if not reduced_motion:
			l.global_position.y += delta * 0.9
		l.modulate.a = clampf(_number_life[i] / 0.5, 0.0, 1.0)
		# a number lands with a pop: it starts big and settles
		if _number_pop[i] > 0.0:
			_number_pop[i] = maxf(0.0, _number_pop[i] - delta * 7.0)
			l.scale = Vector3.ONE * (1.0 + 0.5 * _number_pop[i] * _number_pop[i])
		if _number_life[i] <= 0.0:
			l.visible = false
	for i: int in _puffs.size():
		if _puff_life[i] <= 0.0:
			continue
		_puff_life[i] -= delta
		var m: MeshInstance3D = _puffs[i]
		m.scale += Vector3.ONE * delta * _puff_grow[i]
		m.global_position += _puff_vel[i] * delta
		_puff_vel[i] = _puff_vel[i] * maxf(0.0, 1.0 - delta * 3.0)
		var mat: StandardMaterial3D = m.material_override
		var f: float = clampf(_puff_life[i] / maxf(0.01, _puff_max[i]), 0.0, 1.0)
		mat.albedo_color.a = f * f * _puff_alpha[i]
		if _puff_life[i] <= 0.0:
			m.visible = false
	for i: int in _sparks.size():
		if _spark_life[i] <= 0.0:
			continue
		_spark_life[i] -= delta
		var m: MeshInstance3D = _sparks[i]
		_spark_vel[i] += Vector3(0.0, -14.0, 0.0) * delta
		m.global_position += _spark_vel[i] * delta
		m.scale = Vector3.ONE * clampf(_spark_life[i] / 0.25, 0.0, 1.0)
		if _spark_life[i] <= 0.0:
			m.visible = false
	for i: int in _rings.size():
		if _ring_life[i] <= 0.0:
			continue
		_ring_life[i] -= delta
		var m: MeshInstance3D = _rings[i]
		var f: float = 1.0 - clampf(_ring_life[i] / maxf(0.01, _ring_max[i]), 0.0, 1.0)
		var r: float = _ring_radius[i] * (1.0 - (1.0 - f) * (1.0 - f))
		m.scale = Vector3(maxf(0.1, r), 1.0, maxf(0.1, r))
		var mat: StandardMaterial3D = m.material_override
		mat.albedo_color.a = 0.65 * (1.0 - f)
		if _ring_life[i] <= 0.0:
			m.visible = false
	for i: int in _stains.size():
		if _stain_life[i] <= 0.0:
			continue
		_stain_life[i] -= delta
		var sm2: MeshInstance3D = _stains[i]
		var life0: float = float(sm2.get_meta("life0", 22.0))
		var f2: float = clampf(_stain_life[i] / maxf(1.0, life0), 0.0, 1.0)
		var base_a: float = 0.55 * clampf(f2 * 4.0, 0.0, 1.0)
		var smat: StandardMaterial3D = sm2.material_override
		smat.albedo_color.a = base_a
		if _stain_life[i] <= 0.0:
			sm2.visible = false
