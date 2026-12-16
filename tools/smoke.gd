extends SceneTree
var g
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		fails += 1
		push_error(msg)

func play(index: int, choices: Array) -> void:
	g.restart()
	g.actions[index].pressed.emit()
	for i in choices:
		g.actions[i].pressed.emit()

func run() -> void:
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	check(g.actions[1].get_global_rect().end.x <= 960 and g.report.get_global_rect().end.y < 680,"Layout bounds")
	play(0,[1,0,1,0,0,2])
	check(g.won and g.sections == 3 and g.arrears == 0,"Market on-time")
	play(0,[0,0,1,0,1,1])
	check(g.won and g.arrears == 0,"Market late recovery")
	play(0,[0,0,0,2,2,2])
	check(g.done and not g.won and g.sections == 3 and g.arrears == 6,"Unpaid levy denial")
	play(1,[0,1,0,0,2,2])
	check(g.won and g.sections == 3,"Ridge early wagon")
	play(1,[0,2,2,1,0,0])
	check(g.won and g.sections == 3,"Ridge late wagon")
	play(1,[0,2,2,2,2,2])
	check(g.done and not g.won and g.sections == 1,"Missed wagon denial")
	g.restart()
	check(g.site == 0 and not g.done and g.sections == 0 and g.day == 1,"Restart")
	g.act(1)
	g.act(0)
	g.act(0)
	check(g.day == 2 and g.sections == 1,"Unavailable build must not burn a day")
	g.act(1)
	check(g.stock == 2 and not g.duty,"Wagon and duty reset")
	if fails == 0:
		print("JURISDICTION YARD PASSED: both sites, two late recoveries, two losses, restart and layout")
	quit(1 if fails else 0)
