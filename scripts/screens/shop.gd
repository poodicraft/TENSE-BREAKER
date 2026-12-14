extends Control
## Upgrade shop and skin wardrobe.

const UP_ICONS := {"heart": "heart", "double_jump": "star", "magnet": "coin", "time": "clock", "life": "skull", "hints": "hint"}

var _backdrop: Backdrop
var _coins: Label
var _list: VBoxContainer
var _tab_up: Button
var _tab_skin: Button
var _page := "up"
var _skin_previews: Array = []
var _t := 0.0
var _back: Button
var _btns: Array[Button] = []


func _ready() -> void:
	Audio.play_music("map")
	_backdrop = Backdrop.new()
	_backdrop.key = "w2"
	_backdrop.dim = 0.55
	add_child(_backdrop)
	var title := UITheme.title("TIME SHOP", 18)
	title.position = Vector2(0, 10)
	title.size = Vector2(640, 24)
	add_child(title)
	var coin_box := HBoxContainer.new()
	coin_box.position = Vector2(520, 12)
	var ci := TextureRect.new()
	ci.texture = load("res://assets/ui/icon_coin.png")
	ci.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin_box.add_child(ci)
	_coins = UITheme.label("", 16, UITheme.COL_GOLD)
	coin_box.add_child(_coins)
	add_child(coin_box)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(170, 40)
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	_tab_up = UITheme.button("Upgrades", 140)
	_tab_skin = UITheme.button("Skins", 140)
	_tab_up.pressed.connect(func(): _switch("up"))
	_tab_skin.pressed.connect(func(): _switch("skin"))
	tabs.add_child(_tab_up)
	tabs.add_child(_tab_skin)
	var panel := PanelContainer.new()
	panel.position = Vector2(40, 66)
	panel.size = Vector2(560, 252)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)
	_back = UITheme.button("Back", 120)
	_back.position = Vector2(260, 330)
	_back.pressed.connect(_leave)
	add_child(_back)
	_refresh_coins()
	_switch("up")
	_tab_up.grab_focus.call_deferred()


func _refresh_coins() -> void:
	_coins.text = str(int(Game.data["coins"]))


func _switch(p: String) -> void:
	_page = p
	_tab_up.modulate = Color.WHITE if p == "up" else Color(0.7, 0.7, 0.8)
	_tab_skin.modulate = Color.WHITE if p == "skin" else Color(0.7, 0.7, 0.8)
	_rebuild()


func _rebuild() -> void:
	var f := get_viewport().gui_get_focus_owner()
	var focus_idx := _btns.find(f)
	for c in _list.get_children():
		c.queue_free()
	_skin_previews.clear()
	var buttons: Array[Button] = []
	if _page == "up":
		var ugrid := GridContainer.new()
		ugrid.columns = 2
		ugrid.add_theme_constant_override("h_separation", 6)
		ugrid.add_theme_constant_override("v_separation", 6)
		_list.add_child(ugrid)
		for id in Game.UPGRADE_ORDER:
			buttons.append(_upgrade_row(ugrid, id))
	else:
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_list.add_child(grid)
		for id in Game.SKIN_ORDER:
			buttons.append(_skin_card(grid, id))
	# keyboard flow: tabs <-> list <-> back
	if not buttons.is_empty():
		_tab_up.focus_neighbor_bottom = _tab_up.get_path_to(buttons[0])
		_tab_skin.focus_neighbor_bottom = _tab_skin.get_path_to(buttons[0])
		_back.focus_neighbor_top = _back.get_path_to(buttons[buttons.size() - 1])
		if focus_idx >= 0 and focus_idx < buttons.size():
			buttons[focus_idx].grab_focus.call_deferred()
	_btns = buttons


func _upgrade_row(parent: Control, id: String) -> Button:
	var u: Dictionary = Game.UPGRADES[id]
	var row := PanelContainer.new()
	row.theme_type_variation = "DarkPanel"
	row.custom_minimum_size = Vector2(268, 72)
	parent.add_child(row)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	row.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/ui/icon_%s.png" % UP_ICONS[id])
	ic.custom_minimum_size = Vector2(24, 24)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	hb.add_child(ic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(UITheme.label(u["name"], 14, UITheme.COL_GOLD))
	var desc: String = u["desc"]
	if id == "hints":
		desc += " You have %d." % int(Game.data["hint_tokens"])
	var dl := UITheme.label(desc, 12, UITheme.COL_MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(130, 0)
	vb.add_child(dl)
	var maxl: int = u["prices"].size()
	if not u.get("repeat", false):
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 3)
		for i in maxl:
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(7, 7)
			pip.color = UITheme.COL_GOOD if i < Game.upgrade_level(id) else Color(1, 1, 1, 0.18)
			pips.add_child(pip)
		vb.add_child(pips)
	var price := Game.upgrade_price(id)
	var b := UITheme.button("MAXED" if price < 0 else "%d coins" % price, 84)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = price < 0
	if price >= 0 and price > int(Game.data["coins"]):
		b.modulate = Color(1, 0.7, 0.7)
	b.pressed.connect(func():
		if Game.buy_upgrade(id):
			Audio.sfx("purchase")
			Transition.toast("Bought: " + String(u["name"]), UITheme.COL_GOOD, UP_ICONS[id])
			_refresh_coins()
			_rebuild()
		else:
			Audio.sfx("denied")
			Transition.toast("Not enough coins!", UITheme.COL_BAD, "coin"))
	hb.add_child(b)
	return b


func _skin_card(grid: GridContainer, id: String) -> Button:
	var s: Dictionary = Game.SKINS[id]
	var card := PanelContainer.new()
	card.theme_type_variation = "DarkPanel"
	card.custom_minimum_size = Vector2(130, 108)
	grid.add_child(card)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	card.add_child(vb)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 44)
	vb.add_child(holder)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = FX.frames("res://assets/sprites/player_%s.png" % id, 16, 20,
		{"idle": [[0, 1, 0, 2], 3, true], "run": [[3, 4, 5, 6], 10, true]})
	spr.scale = Vector2(2, 2)
	spr.position = Vector2(61, 22)
	var owned := Game.skin_unlocked(id)
	spr.play("run" if Game.data["skin"] == id else "idle")
	if not owned:
		spr.modulate = Color(0.25, 0.25, 0.35)
	holder.add_child(spr)
	var name_l := UITheme.label(s["name"], 13, UITheme.COL_GOLD if owned else UITheme.COL_TEXT)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(name_l)
	var b := UITheme.button("", 110)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if Game.data["skin"] == id:
		b.text = "Equipped"
	elif owned:
		b.text = "Equip"
	elif s.get("unlock_level", 0) > 0:
		b.text = "Level %d" % int(s["unlock_level"])
		b.disabled = true
	elif s.get("unlock_final", false):
		b.text = "Secret"
		b.disabled = true
	else:
		b.text = "%d coins" % int(s["price"])
	b.tooltip_text = s["desc"]
	b.pressed.connect(func():
		if Game.skin_unlocked(id):
			if Game.data["skin"] != id:
				Game.set_skin(id)
				Audio.sfx("confirm")
		elif Game.buy_skin(id):
			Audio.sfx("purchase")
			Game.set_skin(id)
			Transition.toast("New skin: " + String(s["name"]), UITheme.COL_GOOD, "star")
		else:
			Audio.sfx("denied")
			Transition.toast("Not enough coins!", UITheme.COL_BAD, "coin")
			return
		_refresh_coins()
		_rebuild())
	vb.add_child(b)
	var d := UITheme.label(s["desc"], 11, UITheme.COL_MUTED)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(120, 0)
	vb.add_child(d)
	return b


func _leave() -> void:
	Audio.sfx("back")
	Transition.change_scene(Game.return_scene)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
