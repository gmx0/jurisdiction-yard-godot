extends Node2D

const GOLD := Color("#f5c47c")
const MINT := Color("#91e2c7")
const INK := Color("#eaf3eb")
const DIM := Color("#b2c7be")
const FAIL := Color("#ff9a8e")
const SITES := ["Market Ward","Ridge Commons"]

var site := 0
var day := 1
var sections := 0
var stock := 0
var arrears := 0
var duty := false
var done := false
var won := false
var logline := ""
var state_line: Label
var rule: Label
var report: Label
var actions: Array[Button] = []

func _ready() -> void:
	var ui := VBoxContainer.new()
	ui.position = Vector2(38,24)
	ui.size.x = 884
	ui.add_theme_constant_override("separation",8)
	add_child(ui)
	label(ui,"BOUNDARY SURVEY   /   WORK ORDER 06",15,MINT)
	label(ui,"JURISDICTION YARD",38,INK)
	state_line = label(ui,"",20,GOLD)
	var gap := Control.new()
	gap.custom_minimum_size.y = 246
	ui.add_child(gap)
	rule = label(ui,"",19,INK)
	rule.custom_minimum_size.y = 53
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",10)
	ui.add_child(bar)
	for i in 3:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 50
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",19)
		b.pressed.connect(act.bind(i))
		bar.add_child(b)
		actions.append(b)
	report = label(ui,"",18,DIM)
	report.custom_minimum_size.y = 54
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var reset := Button.new()
	reset.text = "Restart [R]"
	reset.focus_mode = Control.FOCUS_NONE
	reset.custom_minimum_size = Vector2(124,36)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(restart)
	ui.add_child(reset)
	refresh()

func label(parent: Node, value: String, font_size: int, shade: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",font_size)
	l.modulate = shade
	parent.add_child(l)
	return l

func restart() -> void:
	site = 0
	day = 1
	sections = 0
	stock = 0
	arrears = 0
	duty = false
	done = false
	won = false
	logline = ""
	refresh()

func act(choice: int) -> void:
	if done or choice < 0 or choice > 2:
		return
	if site == 0:
		if choice == 2:
			return
		site = choice + 1
		stock = 1 if site == 2 else 0
		logline = "Site registered. One crew action per day."
		refresh()
		return
	if choice == 0:
		if sections >= 3 or (site == 2 and stock == 0):
			return
		sections += 1
		if site == 2:
			stock -= 1
		logline = "Workshop section %d raised." % sections
	elif choice == 1:
		if site == 1:
			var paid := mini(2,arrears)
			arrears -= paid
			stock += 2 - paid
			logline = "Trade earned 2 coins." if paid == 0 else "Trade paid %d coin(s) toward arrears." % paid
		else:
			if day > 4 or duty:
				return
			duty = true
			logline = "Road duty complete for this wagon."
	else:
		logline = "Crew took the day off."
	if day == 2 or day == 4:
		if site == 1:
			var paid := mini(2,stock)
			stock -= paid
			if paid < 2:
				arrears += 3 - paid
				logline += " Short levy: unpaid balance plus 1 fee."
			else:
				logline += " Levy of 2 paid."
		else:
			if duty:
				stock += 2
				logline += " Wagon delivered 2 parts."
			else:
				logline += " No duty: wagon passed you by."
			duty = false
	if day == 6:
		done = true
		won = sections == 3 and arrears == 0
	else:
		day += 1
	refresh()

func refresh() -> void:
	var texts := ["1  Settle Market Ward","2  Settle Ridge Commons",""]
	if site == 0:
		state_line.text = "Choose jurisdiction  /  Three workshop sections by dusk on Day 6"
		rule.text = "The site sets your obligations. The crew can do one thing each day."
		report.text = "Inspect both charters above. Your choice is final until Restart."
	else:
		var inventory := "%d coins   |   %d arrears" % [stock,arrears] if site == 1 else "%d parts" % stock
		state_line.text = "%s  /  Day %d of 6  /  Workshop %d of 3  /  %s" % [SITES[site-1],day,sections,inventory]
		texts = ["1  Build section","2  Trade (+2 coins)" if site == 1 else "2  Road duty","3  Wait"]
		if site == 1:
			if day == 2 or day == 4:
				rule.text = "TONIGHT: pay 2 coins after your action. Shortfall adds a 1-coin fee."
			elif day < 4:
				rule.text = "Next levy: dusk Day %d. Trade clears arrears first." % (2 if day < 2 else 4)
			else:
				rule.text = "No more levies. Trade clears arrears first."
		else:
			rule.text = "Road duty %s for this window. Wagon checks at dusk Day %d." % ["done" if duty else "needed",2 if day <= 2 else 4] if day <= 4 else "No more wagons. Use remaining parts to finish the workshop."
		report.text = logline
		if done:
			rule.text = "CHARTER SEALED  /  Workshop complete and dues clear." if won else ("CHARTER DENIED  /  %d coin(s) still due." % arrears if arrears > 0 else "CHARTER DENIED  /  Workshop unfinished.")
	rule.modulate = (MINT if won else FAIL) if done else INK
	for i in 3:
		actions[i].text = texts[i]
		actions[i].visible = site != 0 or i < 2
		actions[i].disabled = done or (site != 0 and ((i == 0 and (sections >= 3 or (site == 2 and stock == 0))) or (i == 1 and site == 2 and (duty or day > 4))))
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3: act(event.keycode - KEY_1)
			KEY_R: restart()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in 2:
		var x := 38 + i * 450
		var rect := Rect2(x,144,434,224)
		var hue := GOLD if i == 0 else MINT
		draw_rect(rect,Color("#192c2d"))
		draw_rect(rect,hue if site == i+1 or site == 0 else Color("#416365"),false,2)
		for cell in 10:
			draw_line(Vector2(x+20+40*cell,195),Vector2(x+20+40*cell,280),Color("#304445"))
		draw_string(font,Vector2(x+18,175),("%02d / " % (i+1)) + SITES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,22,hue)
		draw_colored_polygon(PackedVector2Array([Vector2(x+20,270),Vector2(x+87,220),Vector2(x+142,243),Vector2(x+220,210),Vector2(x+295,230),Vector2(x+413,190),Vector2(x+413,284),Vector2(x+20,284)]),Color("#36473c") if i == 0 else Color("#304943"))
		for j in 3:
			var base := Vector2(x+112+j*75,248)
			var complete := site == i+1 and j < sections
			draw_rect(Rect2(base,Vector2(49,26)),hue if complete else Color("#728e83"),complete,-1.0 if complete else 2.0)
			if complete:
				draw_colored_polygon(PackedVector2Array([base+Vector2(-3,0),base+Vector2(24,-18),base+Vector2(52,0)]),hue)
		draw_string(font,Vector2(x+18,316),["Levy: 2 coins at dusk on Days 2 and 4.","Road duty once in each two-day window."][i],HORIZONTAL_ALIGNMENT_LEFT,-1,17,INK)
		draw_string(font,Vector2(x+18,344),["Trade +2. Building costs only a day.","Duty unlocks 2 parts. Building costs 1."][i],HORIZONTAL_ALIGNMENT_LEFT,-1,17,DIM)
