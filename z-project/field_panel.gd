extends Panel

signal action(kind: String, index: int)
const Art = preload("res://fixture_art.gd")
const ITEMS := ["Empty", "Rations", "Timber", "Bandages", "Water", "Armor", "Firearm", "Ammo", "Medical manual", "Repair manual", "Knife", "Machete", "Baseball bat", "Paperback", "Batteries", "Handheld game", "Music CD", "Playing cards", "Generator", "Solar panel", "Water tank"]
const FIXTURES := ["Refrigerator", "Pantry", "Medicine cabinet", "Locker", "Toolbox", "Cooler", "Wardrobe", "Trunk", "Bookshelf", "Bedside table"]
const GROUPS := ["Canal Union", "The Foundry", "Hilltop", "South Yard"]
const TERMS := ["Hostile", "Neutral", "Ally"]
const BUILDINGS := ["Residence", "Shop", "Warehouse", "Grocery store", "Gas station", "Police station", "Hospital", "Hardware store"]
const BUILDING_ICONS := ["Crew", "Grocery", "Wood", "Grocery", "Gas station", "Police station", "Hospital", "Hardware store"]
const BUILDING_LOOT := ["Household supplies and food.", "Mixed commercial salvage.", "Timber and repair supplies.", "Food and clean water are common.", "Water and emergency supplies; ammo may remain.", "Weapons, ammunition, and protective gear.", "Medicine and water; medical manuals are rare.", "Timber, tools, and rare repair manuals."]
var heading: Label
var detail: Label
var info: Label
var slots: Array[Button] = []
var boxes: Array[Button] = []
var drawings := []
var road: Button
var offers: Array[Button] = []
var factions: Array[Label] = []
var close_button: Button
var diplomacy := false
var hud: CanvasLayer
var location_icon: TextureRect


func build(owner_hud: CanvasLayer) -> void:
	hud = owner_hud
	position = Vector2(20, 14)
	size = Vector2(920, 572)
	add_theme_stylebox_override("panel", hud._style(Color("#0a171d", 0.99)))
	location_icon = TextureRect.new()
	location_icon.position = Vector2(20, 18)
	location_icon.size = Vector2(32, 32)
	location_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	location_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(location_icon)
	heading = hud._label(self, Rect2(62, 12, 820, 44), 23, hud.GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detail = hud._label(self, Rect2(22, 62, 876, 60), 16, hud.PAPER)
	info = hud._label(self, Rect2(22, 444, 876, 62), 15, hud.MINT)
	for i in 6:
		var slot: Button = hud._button(self, Rect2(28 + i * 144, 130, 132, 60), "", hud.MINT, _command.bind("use", i))
		slot.add_theme_font_size_override("font_size", 14)
		slots.append(slot)
	for i in 3:
		var image := Art.new()
		image.position = Vector2(96 + i * 296, 207)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image)
		drawings.append(image)
		var box: Button = hud._button(self, Rect2(28 + i * 296, 354, 270, 70), "", hud.GOLD, _command.bind("search", i))
		box.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boxes.append(box)
	for i in 4:
		factions.append(hud._label(self, Rect2(24, 122 + i * 76, 620, 66), 16, hud.PAPER))
		factions[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		offers.append(hud._button(self, Rect2(674, 128 + i * 76, 216, 54), "Send 2 meals", hud.MINT, _command.bind("offer", i)))
	road = hud._button(self, Rect2(24, 512, 390, 46), "", hud.GOLD, _command.bind("road", 0))
	close_button = hud._button(self, Rect2(506, 512, 390, 46), "Back to world", hud.PAPER, dismiss)
	close_button.icon = hud.symbols.get_icon("Back to world")
	hide()


func _command(kind: String, index: int) -> void:
	action.emit(kind, index)


func dismiss() -> void:
	hide()
	hud.stopped = false


func open(groups: bool) -> void:
	if hud.stopped:
		return
	diplomacy = groups
	hud.stopped = true
	show()
	refresh(hud.map.state)


func refresh(s: Dictionary) -> void:
	for node in slots + boxes + drawings + [road]:
		node.visible = not diplomacy
	for node in offers + factions:
		node.visible = diplomacy
	if diplomacy:
		location_icon.texture = hud.symbols.get_icon("Neighbors")
		heading.text = "NEIGHBORS    /    %d MEALS" % s.food
		detail.text = "A gift improves relations by one step. Allies share surplus food at dinner.\nHostile crews defend their own block."
		for i in 4:
			var g: Dictionary = s.groups[i]
			factions[i].text = "%s%d    /    %s    /    %s    /    Base %d\n%d people • %d blocks • avg survivor Lv %d\n%d meals • %d wood" % [
				char(65 + g.block % 5), 1 + int(g.block / 5), GROUPS[i], TERMS[g.relation + 1], g.level, g.count, g.territory, g.survivor_level, g.food, g.wood]
			offers[i].disabled = s.food < 2 or g.relation == 1 or not g.count
			offers[i].text = "Disbanded" if not g.count else ("Allied" if g.relation == 1 else "Send 2 meals")
		info.text = "Rivals recruit, scavenge, fortify, and expand. Groups at war raid and capture rival blocks after defenders fall; dense infected areas are avoided until safe to approach."
		return
	var u: Dictionary = s.units[hud.highlighted[0]]
	var role: String = "Road Crew" if u.road else ("Free time" if u.leisure else "Home")
	if u.job >= 0 and not u.leisure:
		role = hud.WORK[u.job]
	var building_type: int = u.building_type
	var location: String = BUILDINGS[building_type] if building_type >= 0 else "Street"
	if u.elevated:
		location += "  /  Elevated Outpost"
	heading.text = "%s   /   %s   /   %s   /   %d HP  •  %s" % [u.name, role, hud._specialist(u), u.hp, location]
	location_icon.texture = hud.symbols.get_icon(BUILDING_ICONS[building_type]) if building_type >= 0 else hud.symbols.get_icon("Scout")
	detail.text = "Level %d   •   %d XP   •   fatigue %d%%\nCooking %d    Carpentry %d    Shooting %d    Medicine %d    Foraging %d    Fighting %d    Perception %d\nWeapon   %s / %d rounds     •     Armor   %d/3     •     Pack   %d/6" % [
		u.level, u.experience, u.fatigue, u.cooking, u.carpentry, u.shooting, u.medicine, u.foraging, u.fighting, u.perception,
		hud.GEAR[u.weapon], u.ammo, u.armor, 6 - u.pack.count(0)]
	for i in 6:
		var item: int = u.pack[i]
		slots[i].text = ITEMS[item]
		var icon_key := "Doctor" if item == 8 else "Mechanic" if item == 9 else "Meals" if item == 1 else "Wood" if item == 2 else "Paperback" if item == 13 else "Battery" if item == 14 else "Handheld game" if item == 15 else "Music CD" if item == 16 else "Cards" if item == 17 else "Generator" if item == 18 else "Solar panel" if item == 19 else "Water tank" if item == 20 else "Crew"
		slots[i].icon = hud.symbols.get_icon(icon_key) if item else null
		slots[i].tooltip_text = "Bring this home to install it; it adds clinic healing." if item == 18 else "Bring this home to install it; each panel saves one wood per winter day." if item == 19 else "Bring this home to install it; tanks collect extra water, especially during storms." if item == 20 else "Study this once to permanently improve medicine." if item == 8 else "Study this once to permanently improve carpentry." if item == 9 else "Read for a morale boost; consumed." if item == 13 else "Use one battery to play; the handheld is reusable." if item == 15 else "Listen for a morale and stress-relief boost; consumed." if item == 16 else "Play a quick game for a morale boost; consumed." if item == 17 else "Carry this to power a handheld game." if item == 14 else "Use item" if item else "Empty pack slot"
		var leisure_ready: bool = u.morale < 100 and (item in [13, 16, 17] or (item == 15 and u.pack.has(14)))
		slots[i].disabled = not ((item in [1,4] and u.fatigue > 0) or (item == 3 and u.hp < 100) or (item == 7 and u.weapon > 0 and u.weapon <= 3 and u.ammo < 48) or (item == 8 and u.medicine < 10) or (item == 9 and u.carpentry < 10) or leisure_ready)
	road.text = "Return to home duties" if u.road else "Road Crew  /  %d of %d" % [s.road_crew_count, s.road_crew_limit]
	road.disabled = not u.road and s.road_crew_count >= s.road_crew_limit
	for i in 3:
		var available: bool = u.room >= 0 and not u.moving
		drawings[i].visible = available
		boxes[i].visible = available
		if available:
			var empty: bool = (s.searched[u.room] & (1 << i)) != 0
			var kind: int = u.fixtures[i]
			var loot: int = u.container_items[i]
			drawings[i].kind = kind
			drawings[i].queue_redraw()
			drawings[i].modulate = Color("#777777") if empty else Color.WHITE
			boxes[i].disabled = empty or not u.fits[i]
			var rare_loot: String = ITEMS[loot] if loot >= 18 and loot < ITEMS.size() else ""
			boxes[i].text = FIXTURES[kind] + ("\nEmpty" if empty else ("\nSearch: " + rare_loot if rare_loot else ("\nSearch" if u.fits[i] else "\nNo space")))
			boxes[i].tooltip_text = "Bring home to install; it improves clinic healing." if loot == 18 else "Bring home to install; it saves winter wood." if loot == 19 else "Bring home to install; it collects water and rain." if loot == 20 else "Toolboxes can hold repair manuals or rare utility salvage." if kind == 4 else "Coolers can hold rare water tank salvage." if kind == 5 else "Rare medical manuals may be found in commercial cabinets." if kind == 2 else "Search this container. Each container is depleted independently."
	info.text = "Tap ammo to reload. Rations or water recover fatigue; bandages restore HP. Books, cards, CDs, and battery-powered games ease stress and lift morale."
	if u.road:
		info.text = "Road Crew cap: five. They scavenge together, auto-fight close threats, use field medicine, and retreat when injured or outnumbered."
	var stockpile: PackedInt32Array = s.stockpile
	info.text += "\nHome stores  /  Bandages %d  •  Water %d" % [stockpile[3], stockpile[4]]
	if building_type >= 0:
		info.text += "\n%s  /  %s" % [location.to_upper(), BUILDING_LOOT[building_type]]
	if u.room < 0 or u.moving:
		info.text += "\nEnter a building to search its containers."
