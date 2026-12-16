extends SceneTree

# Run with a real display driver and --language ar to exercise RTL from frame 1.
var game
var failed=false
var tests=0
var captures="res://../Bloomvito-0.5.0/screenshots/"
func _initialize():
	run.call_deferred()

func check(value,detail):
	tests+=1
	if not value:
		failed=true
		printerr("FAIL ",game.screen," ",root.size," ",game.prefs[0]," ",detail)

func inspect():
	var view=root.get_visible_rect()
	var safe=Rect2(view.get_center()-game.safe_room*.5,game.safe_room)
	check(game.ui.get_global_rect().get_center().distance_to(view.get_center())<1,"root center")
	if game.screen=="play":
		# Check projected tile centres and the outer edge at both depths.
		for i in 25:
			var center=game.garden.cam.unproject_position(game.garden.point(i)+Vector3.UP*.21)
			check(game.garden.pick(center)==i,["pick",i])
			check(view.has_point(center),["tile",i])
			for b in game.ui.get_children():
				check(b is Button and not b.get_global_rect().has_point(center),"no HUD over cell")
		var g=game.garden
		for x in [-1,1]:
			for z in [-1,1]:
				var edge=g.cam.unproject_position(Vector3((2.5*g.span+.19)*x,-.675 if z>0 else .95,2.62*z if z>0 else 2.45*z))
				check(safe.has_point(edge),["edge",edge])
	for c in game.ui.get_children():
		var rect=c.get_global_rect()
		check(safe.grow(1).encloses(rect),[c.name,rect])
		if c is Button:
			check(rect.is_equal_approx(c.face.get_global_rect()),[c.name,"hitbox",rect,c.face.get_global_rect()])
			check(rect.is_equal_approx(c.glyph.get_global_rect()),[c.name,"glyph"])
			check(rect.grow(4).encloses(c.caption.get_global_rect()),[c.caption.text,rect,c.caption.get_global_rect()])
			if c.emblem=="play" and game.screen=="home":
				check(rect.get_center().distance_to(view.get_center()+Vector2(0,115.5*game.ui.scale.y))<1,"play center")
				if tests<50:print("PLAY pixels ",root.get_final_transform()*rect)
		if c is TextureRect and c.name=="Wordmark":
			check(abs(rect.get_center().x-view.get_center().x)<1,"title")

func shot(name):
	await create_timer(.35).timeout
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.get_size()==root.size,"capture size")
	check(image.save_png(ProjectSettings.globalize_path(captures+name+".png"))==OK,"save")

func touch(p):
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.position=p
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(captures))
	game=load("res://main.gd").new()
	game.save_path="user://layout.cfg"
	root.add_child(game)
	game.tokens.fill(2)
	var lang=TranslationServer.get_locale()
	print("START ",OS.get_locale()," ",lang," ",root.size)
	await process_frame
	inspect()
	await shot("home-"+lang)
	# The observed screenshot was 1280x576. Press a known position on the
	# physical display, independent of the potentially misplaced Controls.
	check(root.size==Vector2i(1280,576),"use --resolution 1280x576")
	await touch(Vector2(640,376))
	check(game.screen=="play","touch Play")
	if game.screen!="play":
		quit(1)
		return
	inspect()
	await shot("game-"+lang)
	var arabic=game.prefs[0]==1
	await touch(Vector2(555 if arabic else 347,276))
	check(game.net.moves==1,"turn center-left channel")
	await touch(Vector2(127 if arabic else 1153,302))
	check(game.net.moves==0,"Undo")
	await touch(Vector2(127 if arabic else 1153,68))
	check(game.screen=="pause","Pause")
	await shot("pause-"+lang)
	await touch(Vector2(451 if arabic else 829,213))
	check(game.screen=="play" and not paused,"Resume")
	await touch(Vector2(127 if arabic else 1153,489))
	check(game.suggestion.get("cell")==11 and game.tokens[0]==1,"hint target")
	await shot("hint-"+lang)
	game.start(game.COUNT-1)
	await shot("last-"+lang)
	game.shop()
	inspect()
	await shot("shop-"+lang)
	game.start(23)
	game.apply_safe_area(Vector2(root.size),Rect2(0,0,1280,576),[Rect2(0,254,68,68)])
	inspect()
	await shot("cutout-"+lang)
	game.resize()
	for size in [Vector2i(1280,576),Vector2i(960,540),Vector2i(800,600),Vector2i(1440,648),Vector2i(1500,630),Vector2i(1280,576)]:
		root.size=size
		await process_frame
		await process_frame
		for language in 5:
			game.prefs[0]=language
			for method in [game.home,game.shop,game.settings,game.choose.bind(int(game.COUNT/8)-1),game.start.bind(game.COUNT-1),game.pause_game,game.resume]:
				method.call()
				inspect()
		var w=float(size.x)
		var h=float(size.y)
		for lang_id in [0,1,2,3,4]:
			game.prefs[0]=lang_id
			for physical in [Rect2(.065*w,0,.935*w,h),Rect2(0,.05*h,.94*w,.91*h)]:
				game.apply_safe_area(Vector2(size),physical,[])
				for method in [game.home,game.settings,game.shop,game.choose.bind(5),game.start.bind(47),game.pause_game,game.resume]: 
					method.call()
					inspect()
		game.resize()
	print("LAYOUT ",lang," checks=",tests," failed=",failed)
	quit(1 if failed else 0)
