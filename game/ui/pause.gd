## Escape: freezes the world under a glass panel. Resume, Save, Settings, the full control list,
## Quit to title. It never ejects him from the game.
class_name Pause
extends CanvasLayer

var pal: PaletteData
var main: Main
var _settings: SettingsPanel


func build(p: PaletteData, m: Main) -> void:
	pal = p
	main = m
	layer = 8
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.04, 0.45)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	centre.add_child(row)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	row.add_child(menu)
	menu.add_child(UiKit.label(pal, "Paused", 30, 1.0, true))
	var b_resume := UiKit.button(pal, "Resume")
	b_resume.pressed.connect(func() -> void:
		main.mode = Main.Mode.PLAY
		close())
	menu.add_child(b_resume)
	var b_journal := UiKit.button(pal, "Journal")
	b_journal.pressed.connect(func() -> void: main.open_journal("Hold"))
	menu.add_child(b_journal)
	var b_tut := UiKit.button(pal, "Tutorial")
	b_tut.pressed.connect(func() -> void: main.open_journal("Controls"))
	menu.add_child(b_tut)
	var b_save := UiKit.button(pal, "Save")
	b_save.pressed.connect(func() -> void: main.save_game("by hand"))
	menu.add_child(b_save)
	var b_set := UiKit.button(pal, "Settings")
	b_set.pressed.connect(func() -> void: _settings.visible = not _settings.visible)
	menu.add_child(b_set)
	var b_quit := UiKit.button(pal, "Quit to title")
	b_quit.pressed.connect(func() -> void: main.quit_to_title())
	menu.add_child(b_quit)
	_settings = SettingsPanel.new()
	_settings.build(pal, main.settings, Callable(self, "_settings_changed"))
	_settings.visible = false
	row.add_child(_settings)


func _settings_changed() -> void:
	if main.fx != null:
		main.fx.reduced_motion = main.settings.reduced_motion
	main.rig.reduced_motion = main.settings.reduced_motion


func open() -> void:
	visible = true
	_settings.visible = false


func close() -> void:
	visible = false
