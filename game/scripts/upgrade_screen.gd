extends CanvasLayer

const Catalog = preload("res://scripts/upgrade_catalog.gd")
var game: Node2D
var overlay: ColorRect
var open_button: Button
var close_button: Button
var balance: Label
var purchase_buttons: Dictionary = {}
var status_labels: Dictionary = {}
var is_open: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	open_button = Button.new()
	open_button.name = "Upgrades"
	open_button.text = "↑\nUpgrades"
	open_button.tooltip_text = "Upgrades — spend Ice Cores"
	open_button.add_theme_font_size_override("font_size", 15)
	root.add_child(open_button)
	open_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	open_button.offset_left = -104
	open_button.offset_right = -16
	open_button.offset_top = -44
	open_button.offset_bottom = 44
	open_button.pressed.connect(open)
	overlay = ColorRect.new()
	overlay.color = Color(0.015, 0.025, 0.06, 0.95)
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := MarginContainer.new()
	overlay.add_child(panel)
	panel.anchor_left = 0.08
	panel.anchor_right = 0.92
	panel.anchor_top = 0.06
	panel.anchor_bottom = 0.94
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "UPGRADES  /  STORM LANCE"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	close_button = Button.new()
	close_button.text = "Close [Esc]"
	close_button.pressed.connect(close)
	header.add_child(close_button)
	balance = Label.new()
	balance.add_theme_color_override("font_color", Color("a7eaff"))
	column.add_child(balance)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var tiers := VBoxContainer.new()
	tiers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiers.add_theme_constant_override("separation", 12)
	scroll.add_child(tiers)
	for definition in Catalog.TIERS:
		var card := PanelContainer.new()
		tiers.add_child(card)
		var margin := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 14)
		card.add_child(margin)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 6)
		margin.add_child(body)
		var heading := Label.new()
		heading.text = "%s  —  %s Ice Cores" % [definition.title, Catalog.price_text(definition.cost)]
		heading.add_theme_font_size_override("font_size", 20)
		body.add_child(heading)
		var description := Label.new()
		description.text = definition.description + "\nRequires: " + definition.prerequisite
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(description)
		var row := HBoxContainer.new()
		body.add_child(row)
		var status := Label.new()
		status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(status)
		status_labels[definition.id] = status
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(165, 36)
		buy.pressed.connect(_purchase.bind(definition.id))
		row.add_child(buy)
		purchase_buttons[definition.id] = buy
	var footer := Label.new()
	footer.text = "Mining paused • Prices provisional • Session only; restart clears purchases\nMore branches will be added later."
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(footer)
	overlay.hide()
	refresh()

func open() -> void:
	if is_open:
		return
	is_open = true
	refresh()
	overlay.show()
	open_button.hide()
	get_tree().paused = true
	close_button.grab_focus()

func close() -> void:
	if not is_open:
		return
	is_open = false
	overlay.hide()
	open_button.show()
	get_tree().paused = false
	open_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if is_open and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func _purchase(id: String) -> void:
	if is_open:
		game.purchase_upgrade(id)
	refresh()

func refresh() -> void:
	balance.text = "ICE CORES   %d   |   Equipped: %s" % [game.cores, game.weapon_name()]
	for definition in Catalog.TIERS:
		var id: String = definition.id
		var button: Button = purchase_buttons[id]
		var status: Label = status_labels[id]
		button.disabled = not game.can_purchase(id)
		if game.owned_upgrades.has(id):
			status.text = "OWNED"
			button.text = "Purchased"
		elif not definition.available:
			status.text = "LOCKED • Multiple ships required"
			button.text = "Coming later"
		elif definition.requires != "" and not game.owned_upgrades.has(definition.requires):
			status.text = "LOCKED • Requires " + definition.prerequisite
			button.text = "Locked"
		elif game.cores < definition.cost:
			status.text = "Need %s more Ice Cores" % Catalog.price_text(definition.cost - game.cores)
			button.text = "Insufficient cores"
		else:
			status.text = "AVAILABLE"
			button.text = "Buy • " + Catalog.price_text(definition.cost)
