## The layout over the world: what the fight runs on is on screen, never in a menu.
## Top-left: day, clock, his health. Top-right: the Hold total, field count against the cap.
## Bottom: the squad by type with the selected type marked; the log; the controls.
class_name Hud
extends CanvasLayer

var pal: PaletteData
var tables: ContentTables
var _day: Label
var _clock: Label
var _hp: ProgressBar
var _daybar: ProgressBar
var _total: Label
var _field: Label
var _relics: Label
var _lost: Label
var _chips: HBoxContainer
var _chip_nodes: Dictionary = {} # type_id -> {panel, count}
var _log: Label
var _log_plate: Panel
var _banner: Label
var _banner_t: float = 0.0
var _hint: Label
var _cursor_hint: Label
var _map: Minimap


func build(p: PaletteData, t: ContentTables) -> void:
	pal = p
	tables = t
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# top-left
	var tl := UiKit.panel(pal)
	tl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl.position = Vector2(18.0, 18.0)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl)
	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 4)
	tl.add_child(tlv)
	var name := UiKit.label(pal, "Briarhold", 22, 1.0, true)
	name.add_theme_color_override("font_color", pal.col("hud_accent"))
	tlv.add_child(name)
	_day = UiKit.label(pal, "Day 1", 14, 0.9, true)
	tlv.add_child(_day)
	_clock = UiKit.label(pal, "", 12, 0.75)
	tlv.add_child(_clock)
	_daybar = UiKit.bar(pal, pal.col("hud_accent"), 5.0)
	tlv.add_child(_daybar)
	tlv.add_child(UiKit.spacer(4.0))
	var hprow := HBoxContainer.new()
	hprow.add_child(UiKit.label(pal, "HP", 12, 0.8))
	_hp = UiKit.bar(pal, Color(0.55, 0.8, 0.5), 9.0)
	hprow.add_child(_hp)
	tlv.add_child(hprow)
	# top-right
	var tr := UiKit.panel(pal)
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -290.0
	tr.offset_right = -18.0
	tr.offset_top = 18.0
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr)
	var trv := VBoxContainer.new()
	trv.add_theme_constant_override("separation", 3)
	tr.add_child(trv)
	trv.add_child(UiKit.label(pal, "Hold total", 12, 0.7, true))
	_total = UiKit.label(pal, "0", 30)
	_total.add_theme_color_override("font_color", pal.col("hud_accent"))
	trv.add_child(_total)
	_field = UiKit.label(pal, "", 13, 0.9)
	trv.add_child(_field)
	_relics = UiKit.label(pal, "", 13, 0.9)
	trv.add_child(_relics)
	_lost = UiKit.label(pal, "", 12, 0.7)
	trv.add_child(_lost)
	# the map, under the Hold panel
	_map = Minimap.new()
	_map.setup(pal, tables)
	_map.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_map.anchor_left = 1.0
	_map.anchor_right = 1.0
	_map.offset_left = -Minimap.SIZE - 18.0
	_map.offset_right = -18.0
	_map.offset_top = 214.0
	_map.offset_bottom = 214.0 + Minimap.SIZE
	root.add_child(_map)
	# bottom-centre chips
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 8)
	_chips.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_chips.anchor_left = 0.5
	_chips.anchor_right = 0.5
	_chips.anchor_top = 1.0
	_chips.anchor_bottom = 1.0
	_chips.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_chips.offset_top = -74.0
	_chips.offset_bottom = -22.0
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_chips)
	# bottom-left log, on a dark plate that fits its lines (white text vanished into bright grass)
	_log_plate = Panel.new()
	_log_plate.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_log_plate.anchor_top = 1.0
	_log_plate.anchor_bottom = 1.0
	_log_plate.offset_left = 12.0
	_log_plate.offset_right = 478.0
	_log_plate.offset_bottom = -12.0
	_log_plate.offset_top = -60.0
	_log_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_plate.add_theme_stylebox_override("panel", UiKit.glass(pal, 0.42, 8))
	_log_plate.visible = false
	root.add_child(_log_plate)
	_log = UiKit.label(pal, "", 13, 0.85)
	_log.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_log.anchor_top = 1.0
	_log.anchor_bottom = 1.0
	_log.offset_left = 20.0
	# wrapped short of the type chips in the middle: a long line (a creature's first showing)
	# must not run under them
	_log.offset_right = 470.0
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.offset_top = -300.0
	_log.offset_bottom = -20.0
	_log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_log.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_log.add_theme_constant_override("shadow_offset_x", 1)
	_log.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(_log)
	# bottom-right controls
	_hint = UiKit.label(pal, "WASD move · right-click walk · left-click sword\nSpace throw · R whistle · X dismiss · C charge · Shift swarm\nQ / E type · F pluck · at a shrine: F takes out, G sends in\nZ / V or hold middle mouse: turn camera · wheel zoom · Esc pause\nT at a camp's beacon: move the Hold there", 12, 0.6)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.anchor_left = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -470.0
	_hint.offset_top = -120.0
	_hint.offset_right = -20.0
	_hint.offset_bottom = -20.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_hint.add_theme_constant_override("shadow_offset_x", 1)
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(_hint)
	# centre banner
	_banner = UiKit.label(pal, "", 26, 1.0, true)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = 90.0
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", pal.col("hud_warn"))
	_banner.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_banner.add_theme_constant_override("shadow_offset_x", 2)
	_banner.add_theme_constant_override("shadow_offset_y", 2)
	_banner.visible = false
	root.add_child(_banner)
	# a boss in the fight: its name and its health, top centre
	_boss_name = UiKit.label(pal, "", 18, 1.0, true)
	_boss_name.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_name.anchor_left = 0.5
	_boss_name.anchor_right = 0.5
	_boss_name.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_name.offset_top = 28.0
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_boss_name.add_theme_constant_override("shadow_offset_x", 2)
	_boss_name.add_theme_constant_override("shadow_offset_y", 2)
	_boss_name.visible = false
	root.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.min_value = 0.0
	_boss_bar.max_value = 1.0
	_boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.offset_left = -260.0
	_boss_bar.offset_right = 260.0
	_boss_bar.offset_top = 56.0
	_boss_bar.offset_bottom = 68.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.06, 0.75)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = pal.col("hud_warn")
	fg.set_corner_radius_all(5)
	_boss_bar.add_theme_stylebox_override("background", bg)
	_boss_bar.add_theme_stylebox_override("fill", fg)
	_boss_bar.visible = false
	root.add_child(_boss_bar)
	# at a campsite beacon: how to move the Hold here
	_prompt = UiKit.label(pal, "", 16, 1.0, true)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -120.0
	_prompt.offset_bottom = -96.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_color", pal.col("camp_fire"))
	_prompt.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_prompt.add_theme_constant_override("shadow_offset_x", 2)
	_prompt.add_theme_constant_override("shadow_offset_y", 2)
	_prompt.visible = false
	root.add_child(_prompt)


var _boss_name: Label
var _boss_bar: ProgressBar
var _prompt: Label
var _climate_band: String = ""


## The boss fighting nearest him, if any: awake, alive, within 40 m.
func _boss_near(w: SimWorld) -> Entities.Enemy:
	var best: Entities.Enemy = null
	var best_d: float = 40.0
	for e: Entities.Enemy in w.enemies:
		if e.state == Entities.Enemy.State.DEAD or e.state == Entities.Enemy.State.SLEEP:
			continue
		var et: Types.EnemyType = w.enemy_type(e)
		if et == null or not et.boss:
			continue
		var d: float = SimWorld.flat_dist(e.pos, w.knight.pos)
		if d < best_d:
			best_d = d
			best = e
	return best


func _sync_extras(w: SimWorld) -> void:
	var boss: Entities.Enemy = _boss_near(w)
	_boss_name.visible = boss != null
	_boss_bar.visible = boss != null
	if boss != null:
		_boss_name.text = w.enemy_type(boss).name.to_upper()
		_boss_bar.value = boss.hp / maxf(1.0, boss.max_hp)
	var cp: Dictionary = CampSystem.camp_near(w, w.knight.pos)
	if not cp.is_empty() and str(cp["id"]) != w.camp_id:
		_prompt.visible = true
		var dots: String = ""
		if w.camp_t > 0.0:
			dots = "  " + "■".repeat(int(w.camp_t / CampSystem.HOLD_SECONDS * 5.0) + 1)
		_prompt.text = "Hold T: move the Hold to %s%s" % [str(cp["name"]), dots]
	elif not cp.is_empty():
		_prompt.visible = true
		_prompt.text = "The Hold is here"
	else:
		_prompt.visible = false
	# crossing into another climate says so, once per crossing
	var cl: Vector3 = w.field.climate(w.knight.pos.x, w.knight.pos.z)
	var band: String = _climate_band
	if cl.x > 0.6:
		band = "Into the snow"
	elif cl.y > 0.6:
		band = "Into the sand"
	elif cl.z > 0.6:
		band = "Into the jungle"
	elif cl.x + cl.y + cl.z < 0.15:
		band = "Green country"
	if band != _climate_band:
		if not _climate_band.is_empty():
			_show_banner(band, 3.0)
		_climate_band = band


func reset() -> void:
	for id: Variant in _chip_nodes.keys():
		var d: Dictionary = _chip_nodes[id]
		var pn: Control = d["panel"]
		pn.queue_free()
	_chip_nodes.clear()
	_banner.visible = false


func handle(ev: Dictionary) -> void:
	match str(ev["kind"]):
		"dusk_warning":
			_show_banner("Dusk soon: about %d stalkers tonight" % int(ev.get("count", 0)), 5.0)
		"night":
			_show_banner("Night", 4.0)
		"dawn":
			_show_banner("Dawn", 3.0)
		"knight_down":
			_show_banner("Down", 2.2)
		"region_found":
			_show_banner("Found: " + str(ev["name"]), 3.5)
		"camp_found":
			_show_banner("Found: " + str(ev["name"]), 3.0)
		"arena_found":
			_show_banner(str(ev["name"]) + ": " + str(ev["boss"]), 4.0)
		"camp_moved":
			_show_banner("The Hold moves to " + str(ev["name"]), 3.5)


func _show_banner(text: String, seconds: float) -> void:
	_banner.text = text.to_upper()
	_banner.visible = true
	_banner_t = seconds


func update(w: SimWorld, notes: Array[String], cursor: Vector3) -> void:
	_day.text = "DAY %d" % w.clock.day
	_clock.text = UiKit.clock_text(w.clock)
	_daybar.value = w.clock.time / w.clock.cycle()
	var fill: StyleBoxFlat = _daybar.get_theme_stylebox("fill")
	fill.bg_color = pal.col("hud_accent") if not w.clock.is_night() else pal.col("sprig_frost")
	_hp.value = w.knight.hp / maxf(1.0, w.knight.max_hp)
	_total.text = str(w.hold.total())
	_field.text = "In the field %d of %d   Inside shrines %d" % [w.field_count(), w.hold.cap, w.hold.stored_total()]
	_relics.text = "Relics %d   Value %d" % [w.hold.relics_banked, w.hold.value]
	_lost.text = "Lost tonight %d   Lost ever %d" % [w.lost_tonight, w.lost_total]
	_sync_chips(w)
	_sync_extras(w)
	_map.show_world(w)
	_log.text = "\n".join(notes)
	_log_plate.visible = not notes.is_empty()
	if _log_plate.visible:
		var text_h: float = float(_log.get_line_count()) * float(_log.get_line_height() + _log.get_theme_constant("line_spacing"))
		_log_plate.offset_top = -(20.0 + text_h + 14.0)
	if _banner.visible:
		_banner_t -= get_process_delta_time()
		if _banner_t <= 0.0:
			_banner.visible = false


func _sync_chips(w: SimWorld) -> void:
	var census: Dictionary = w.census()
	var order: PackedStringArray = tables.sprig_order
	for id: String in order:
		var n: int = int(census.get(id, 0))
		var following: int = w.squad_count(id)
		var have: bool = n > 0 or int(w.hold.stored.get(id, 0)) > 0
		if not have:
			if _chip_nodes.has(id):
				var d: Dictionary = _chip_nodes[id]
				var pn: Control = d["panel"]
				pn.queue_free()
				_chip_nodes.erase(id)
			continue
		if not _chip_nodes.has(id):
			_chip_nodes[id] = _make_chip(id)
		var d: Dictionary = _chip_nodes[id]
		var count: Label = d["count"]
		var inside: int = int(w.hold.stored.get(id, 0))
		count.text = "%d with you · %d in field · %d inside" % [following, n, inside]
		var pn: PanelContainer = d["panel"]
		var sb: StyleBoxFlat = pn.get_theme_stylebox("panel")
		var selected: bool = id == w.knight.selected_type
		sb.border_color = pal.col("hud_accent") if selected else Color(1.0, 1.0, 1.0, 0.07)
		sb.border_width_bottom = 2 if selected else 1
		sb.bg_color.a = 0.8 if selected else pal.num("hud_glass_alpha")
	# keep chips in table order
	for i: int in order.size():
		var id: String = order[i]
		if _chip_nodes.has(id):
			var d: Dictionary = _chip_nodes[id]
			var pn: Control = d["panel"]
			_chips.move_child(pn, mini(i, _chips.get_child_count() - 1))


func _make_chip(id: String) -> Dictionary:
	var t: Types.SprigType = tables.sprig(id)
	var pn := UiKit.panel(pal)
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pn.add_child(h)
	var sw := ColorRect.new()
	sw.color = pal.col(t.colour_key)
	sw.custom_minimum_size = Vector2(14.0, 26.0)
	h.add_child(sw)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(UiKit.label(pal, t.name, 13, 1.0, true))
	var count := UiKit.label(pal, "0 with you · 0 in field · 0 inside", 12, 0.75)
	v.add_child(count)
	_chips.add_child(pn)
	return {"panel": pn, "count": count}
