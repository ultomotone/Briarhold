## The Journal (J): everything that used to be a readout on the screen, and the tutorial. Tabs:
## Controls (the key legend), Hold, Squad (who does what), Tonight (what the dusk will bring) and
## Record. Opened from the pause menu, the title ("Tutorial"), or the J key. Reads the sim once
## when it opens: the world is held while it is up, so a snapshot is the truth.
class_name Journal
extends CanvasLayer

const LEGEND: PackedStringArray = [
	"W A S D   move",
	"Right-click   walk there",
	"Left-click   sword (behind a foe: backstrike)",
	"Space   throw the selected sprig at the cursor (hold to keep throwing)",
	"R (hold)   whistle: the ring grows, sprigs come back to you",
	"X   dismiss the squad into piles by type",
	"C   charge the selected type at the cursor",
	"Shift (hold)   swarm the squad toward the cursor",
	"Q / E   choose which sprig type to throw",
	"F (hold)   pluck sprouts; beside a shrine, take sprigs from inside it",
	"G (hold)   beside a shrine, send the squad of its type inside (safe for the night)",
	"T (hold) at a camp's beacon   move the Hold there",
	"Z / V   turn the camera · wheel zooms · hold middle mouse and drag to orbit and tilt",
	"Ctrl   roll in the direction you are moving (a quick dash he cannot be hit during)",
	"Three sword swings in a row   the third is a finisher: wider and harder",
	"B   low follow camera behind him (press again to go back overhead)",
	"J   this Journal · Esc   pause",
]

var pal: PaletteData
var main: Main
var _tabs: TabContainer
var _pages: Dictionary = {} # tab name -> VBoxContainer


func build(p: PaletteData, m: Main) -> void:
	pal = p
	main = m
	layer = 12
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.04, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := UiKit.panel(pal, 0.92)
	panel.custom_minimum_size = Vector2(720.0, 480.0)
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := UiKit.label(pal, "Journal", 24, 1.0, true)
	title.add_theme_color_override("font_color", pal.col("hud_accent"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := UiKit.button(pal, "Close", 14)
	close.pressed.connect(func() -> void: main.close_journal())
	head.add_child(close)
	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(690.0, 400.0)
	col.add_child(_tabs)
	for name: String in ["Controls", "Gnome", "Hold", "Squad", "Tonight", "Bounties", "Record"]:
		var page := VBoxContainer.new()
		page.name = name
		page.add_theme_constant_override("separation", 4)
		var scroll := ScrollContainer.new()
		scroll.name = name
		scroll.add_child(page)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs.add_child(scroll)
		_pages[name] = page


func open(tab: String = "Controls") -> void:
	refresh()
	var idx: int = 0
	for i: int in _tabs.get_child_count():
		if _tabs.get_child(i).name == tab:
			idx = i
	_tabs.current_tab = idx
	visible = true


func close() -> void:
	visible = false


func refresh() -> void:
	for name: String in _pages.keys():
		var page: VBoxContainer = _pages[name]
		for c: Node in page.get_children():
			c.queue_free()
	_fill_controls()
	var w: SimWorld = main.sim
	if w == null:
		for name: String in ["Gnome", "Hold", "Squad", "Tonight", "Bounties", "Record"]:
			_row(name, "Start a Hold to see this.", 0.7)
		return
	_fill_gnome(w)
	_fill_hold(w)
	_fill_squad(w)
	_fill_tonight(w)
	_fill_bounties(w)
	_fill_record(w)


func _row(page: String, text: String, dim: float = 0.9, size: int = 14, head: bool = false) -> void:
	var l := UiKit.label(pal, text, size, dim, head)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(640.0, 0.0)
	(_pages[page] as VBoxContainer).add_child(l)


func _fill_controls() -> void:
	for line: String in LEGEND:
		_row("Controls", line, 0.9, 14)


func _fill_gnome(w: SimWorld) -> void:
	var k: Entities.Knight = w.knight
	_row("Gnome", "Level %d" % k.level, 1.0, 24, true)
	_row("Gnome", "%d of %d to the next level. Earned by doing: felling beasts, bringing loads home, raising posts." % [k.xp, KnightSystem.xp_needed(k.level)], 0.8)
	_row("Gnome", "Points to spend: %d" % k.points, 1.0, 16, true)
	var info: Dictionary = {
		"vigor": ["Vigor", "+10 health per point"],
		"edge": ["Edge", "+10% sword damage per point"],
		"stride": ["Stride", "+4% pace per point"],
	}
	for key: String in ["vigor", "edge", "stride"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var b := UiKit.button(pal, "%s  %d / 10" % [str(info[key][0]), int(k.perks[key])], 14)
		b.custom_minimum_size = Vector2(200.0, 36.0)
		b.disabled = k.points <= 0 or int(k.perks[key]) >= 10
		var perk: String = key
		b.pressed.connect(func() -> void:
			KnightSystem.spend(main.sim, perk)
			refresh())
		row.add_child(b)
		row.add_child(UiKit.label(pal, str(info[key][1]), 13, 0.8))
		(_pages["Gnome"] as VBoxContainer).add_child(row)


func _fill_hold(w: SimWorld) -> void:
	var h: Hold = w.hold
	_row("Hold", "Hold total   %d   ·   camp level %d of 4" % [h.total(), w.village.level()], 1.0, 22, true)
	_row("Hold", "Camp level comes from posts raised (a level per three) and a well-fed hearth; each level past the first widens the safe ring a metre.", 0.7, 12)
	_row("Hold", "In the field %d of %d   ·   inside the shrines %d" % [w.field_count(), h.cap, h.stored_total()])
	_row("Hold", "Relics banked %d   ·   value %d" % [h.relics_banked, h.value])
	_row("Hold", "Lost tonight %d   ·   lost ever %d" % [w.lost_tonight, w.lost_total])
	_row("Hold", "Posts standing %d of %d   ·   hearth %d%% fed" % [w.village.built_count(), Village.SITES, int(w.village.fed() * 100.0)])
	_row("Hold", "Safe ring reaches %.1f m from the centre" % (h.safe_radius + h.safe_bonus))


func _fill_squad(w: SimWorld) -> void:
	var census: Dictionary = w.census()
	var any: bool = false
	for id: String in main.tables.sprig_order:
		var n: int = int(census.get(id, 0))
		var inside: int = int(w.hold.stored.get(id, 0))
		if n == 0 and inside == 0:
			continue
		any = true
		var t: Types.SprigType = main.tables.sprig(id)
		_row("Squad", "%s   ·   %d with you   ·   %d in the field   ·   %d inside" % [t.name, w.squad_count(id), n, inside], 1.0, 15, true)
		_row("Squad", "    " + _role_text(t), 0.75, 13)
		var best: int = 0
		for s: Entities.Sprig in w.sprigs:
			if s.type_id == id:
				best = maxi(best, Traits.level(s))
		_row("Squad", "    Highest level %d of %d" % [best, Traits.MAX_LEVEL], 0.6, 12)
	if not any:
		_row("Squad", "No sprigs yet. Pluck sprouts at a shrine (F).", 0.7)
	else:
		var counts: Dictionary = {}
		for s: Entities.Sprig in w.sprigs:
			counts[s.trait_id] = int(counts.get(s.trait_id, 0)) + 1
		_row("Squad", "Personalities", 1.0, 15, true)
		for tid: String in Traits.IDS:
			_row("Squad", "    %s   ·   %d   ·   %s" % [str(Traits.NAMES[tid]), int(counts.get(tid, 0)), str(Traits.LINES[tid])], 0.8, 13)


static func _role_text(t: Types.SprigType) -> String:
	var bits: PackedStringArray = []
	if not t.line.is_empty():
		bits.append(t.line)
	bits.append("Carries %d" % t.strength)
	if t.can_fly:
		bits.append("flies over everything")
	if t.dig_mult > 1.0:
		bits.append("digs x%d" % int(t.dig_mult))
	if t.attack == "impact":
		bits.append("hits once on landing")
	if not t.immune.is_empty():
		bits.append("shrugs off " + ", ".join(t.immune))
	return ". ".join(bits)


func _fill_tonight(w: SimWorld) -> void:
	var c: Clock = w.clock
	if c.is_night():
		_row("Tonight", "It is night. Dawn in %d s." % int(c.cycle() - c.time), 1.0, 18, true)
	else:
		_row("Tonight", "Nightfall in %d s." % int(c.seconds_to_dusk()), 1.0, 18, true)
	_row("Tonight", "Expect %s from the rim." % EnemySystem.mix_text(w))
	_row("Tonight", "Gloom moths join from the fourth night (fast, fragile, they go for sprigs). Husks join from the seventh (armoured in front, they chew posts three times as fast; hit them from behind).", 0.75, 13)
	_row("Tonight", "Weather today: %s. %s" % [w.weather(), {"clear": "Fair.", "rain": "Embers walk 10% slower, Tide 8% faster.", "fog": "Beasts notice you from a shorter way off."}[w.weather()]], 0.85, 13)
	_row("Tonight", "The Hold's ring is safe ground. A fed hearth widens it. Posts slow the stalkers; they chew through them.")
	_row("Tonight", "Sprigs sent inside a shrine (G) are safe for the night.")


func _fill_bounties(w: SimWorld) -> void:
	_row("Bounties", "The bosses of the field", 1.0, 18, true)
	for ar: Dictionary in w.arenas:
		var aid: String = ar["id"]
		var t: Types.EnemyType = main.tables.enemy(str(ar["boss"]))
		var seen: bool = w.discovered.has(aid)
		if not seen:
			_row("Bounties", "?  An arena you have not found yet.", 0.55, 14)
			continue
		var alive: bool = false
		var lvl: int = int(ar.get("level", 2))
		for e: Entities.Enemy in w.enemies:
			if e.seed_id == "boss:" + aid and e.state != Entities.Enemy.State.DEAD:
				alive = true
				lvl = e.level
		var purpose: String = str(ar.get("purpose", ""))
		var what: String = "guards a Heartroot and a relic" if purpose == "guardian" else "pays %d value and %d seeds when felled" % [300 * lvl, 6 * lvl]
		var status: String = "standing" if alive else "felled"
		var bs: Dictionary = w.boss_state.get(aid, {})
		if not alive and bs.has("felled_day") and int(bs["felled_day"]) > 0:
			status = "returns in %d days" % maxi(1, 5 - (w.clock.day - int(bs["felled_day"])))
		_row("Bounties", "%s: %s, level %d, %s. %s." % [str(ar["name"]), t.name, lvl, what, status], 0.9, 14)


func _fill_record(w: SimWorld) -> void:
	var h: Hold = w.hold
	_row("Record", "Days lived   %d" % w.clock.day, 1.0, 16)
	_row("Record", "Nights with nothing lost in a row   %d   (best %d)" % [int(w.records["streak"]), int(w.records["best_streak"])])
	_row("Record", "Highest gnome level   %d" % maxi(int(w.records["best_level"]), w.knight.level))
	_row("Record", "Beasts felled   %d" % h.felled)
	_row("Record", "Seeds grown   %d" % h.seeds_grown)
	_row("Record", "Gates opened   %d   ·   Heartroots   %d" % [h.gates_opened, h.heartroots])
	_row("Record", "Places found   %d" % w.discovered.size())
