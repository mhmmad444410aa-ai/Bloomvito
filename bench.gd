extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var m=load("res://main.gd").new()
	root.add_child(m)
	m.start(23)
	for mode in [0,2]:
		m.prefs[3]=1 if mode==2 else 0
		m.quality()
		for i in 6:await process_frame
		var t=Time.get_ticks_msec()
		for i in 60:await process_frame
		print("size ",root.size," mode ",mode," avg fps ",60000.0/(Time.get_ticks_msec()-t)," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
