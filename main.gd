extends Node3D
const Net=preload("res://network.gd")
const Words=preload("res://words.gd")
const FONT=preload("res://font.ttf")
const GOLD="ffda81"
const MINT="8bf2cc"
const Shop=preload("res://shop.gd")
const Hint=preload("res://hint.gd")
const COUNT=Net.COUNT
const MAX_STARS=COUNT*3
const RAIL=270.
var safe_room=Vector2(1280,720)
var dock_center=1145.
var owned=1
var legacy_gifts=1
var tokens=[]
var suggestion={}
const LOGO=preload("res://wordmark.png")
var garden=preload("res://garden.gd").new()
var background=MeshInstance3D.new()
var layer=CanvasLayer.new()
var motes=preload("res://fireflies.gd").new()
var guide=preload("res://guide.gd").new()
var holding=false
var flying=false
var ui=Control.new()
var sound=AudioStreamPlayer.new()
var net
var level=0
var page=0
var history=[]
var busy=false
var screen=""
var selected=-1
var prefs=[0,1,1,0,0]
var stars=[]
var save_path="user://garden.cfg"
var running_test=false

func _ready():
	running_test=OS.is_debug_build() and "--check" in OS.get_cmdline_user_args()
	if OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if running_test: save_path="user://check.cfg"
	add_child(garden)
	add_child(background)
	background.mesh=QuadMesh.new()
	background.position=-garden.cam.position*.5
	background.rotation=garden.cam.rotation
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture=preload("res://panorama.png")
	background.material_override=material
	background.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sound)
	add_child(layer)
	layer.add_child(motes)
	layer.add_child(guide)
	# Our helpers mirror x explicitly. Set the coordinate system before
	# calculating any offsets, including on an RTL OS at cold launch.
	ui.layout_direction=Control.LAYOUT_DIRECTION_LTR
	layer.add_child(ui)
	ui.size=Vector2(1280,720)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.process_mode=Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(resize)
	resize()
	# Immersive mode can change the Android insets after the first frame.
	if OS.has_feature("android"):
		get_tree().create_timer(.45).timeout.connect(resize)
	if "llvmpipe" in RenderingServer.get_video_adapter_name().to_lower():prefs[3]=1
	prefs[0]=maxi(0,["en","ar","pt","ru","tr"].find(OS.get_locale_language()))
	restore()
	quality()
	home()
	if running_test: check.call_deferred()
	if OS.is_debug_build() and "--persist" in OS.get_cmdline_user_args():
		save_path="user://restart.cfg"
		restore()
		print("RESTART ",stars[0])
		stars[0]=3
		save()
		get_tree().quit()

func resize():
	var pixels=Vector2(get_window().size)
	if pixels.x<=0 or pixels.y<=0:return
	var safe=Rect2(Vector2.ZERO,pixels)
	var cutouts=[]
	if OS.has_feature("android"):
		safe=Rect2(DisplayServer.get_display_safe_area())
		cutouts=DisplayServer.get_display_cutouts()
	apply_safe_area(pixels,safe,cutouts)

func apply_safe_area(pixels:Vector2,safe:Rect2,cutouts:Array):
	guide.queue_redraw()
	var size=get_viewport().get_visible_rect().size
	var inset=Vector2.ZERO
	if safe.has_area() and safe.size.x>=pixels.x*.5 and safe.size.y>=pixels.y*.5:
		inset=safe.position.max(pixels-safe.end).max(Vector2.ZERO)
	for edge in cutouts:
		var hole=Rect2(edge).intersection(Rect2(Vector2.ZERO,pixels))
		if not hole.has_area():continue
		var depth=hole.end.min(pixels-hole.position)
		if depth.x<depth.y:inset.x=maxf(inset.x,depth.x)
		else:inset.y=maxf(inset.y,depth.y)
	# Reserve a real bottom ad band plus separation from all controls.
	if screen=="play" and Engine.has_singleton("BloomvitoAds"):
		var ads=Engine.get_singleton("BloomvitoAds")
		inset.y=maxf(inset.y, float(ads.bannerReservePx()))
	inset=inset.min(pixels*.30)*size/pixels
	var margin=Vector2(30,16)*minf(size.x/1280.,size.y/720.)
	safe_room=size-2*(inset+margin)
	var factor=minf(1.0,minf(safe_room.x/1280,safe_room.y/720))
	ui.scale=Vector2.ONE*factor
	ui.position=(size-Vector2(1280,720)*factor)/2
	var before=garden.span
	fit_board()
	if screen in ["pause","play"]:
		if before!=garden.span: garden.draw(net,int(level/8),selected)
		if screen=="play":dock()

func fit_board():
	var size=get_viewport().get_visible_rect().size
	var factor=ui.scale.x
	var field_width=safe_room.x-(RAIL+34.)*factor
	# Gaps between columns can grow. Only the straight sections of a
	# channel lengthen. Round fittings and curved sections keep their shape.
	var unit=minf(safe_room.y/5.13,field_width/5.38)
	if not busy:
		garden.span=clampf(floor((field_width/unit-.38)*4.)/20.,1.,1.75)
	unit=minf(unit,field_width/(5.*garden.span+.38))
	garden.cam.size=size.x/unit
	var rtl=prefs[0]==1
	var offset=RAIL*.5*factor*(-1 if rtl else 1)
	garden.cam.position.x=offset/unit
	background.position.x=garden.cam.position.x
	dock_center=640+(1 if not rtl else -1)*minf(safe_room.x/factor*.5-RAIL*.5,(5.*garden.span+.38)*unit/(2.*factor)+RAIL+22.)
	var view=size/unit
	var art=Vector2(background.material_override.albedo_texture.get_size())
	background.mesh.size=art*maxf(view.x/art.x,view.y/art.y)

func dock():
	for b in ui.get_children():
		if b is Button:b.position.x=dock_center-b.size.x*.5

func restore():
	stars.resize(COUNT)
	stars.fill(0)
	tokens.resize(COUNT)
	tokens.fill(2)
	owned=1
	legacy_gifts=1
	var cfg=ConfigFile.new()
	if cfg.load(save_path)!=OK:return
	for i in COUNT+5:
		var v=cfg.get_value("game",str(i),0 if i>=5 else prefs[i])
		if typeof(v)!=TYPE_INT:continue
		if i<5: prefs[i]=clampi(v,0,[4,1,1,1,Shop.COLORS.size()-1][i])
		else: stars[i-5]=clampi(v,0,3)
	for i in COUNT:
		var left=cfg.get_value("hints",str(i),2)
		if typeof(left)==TYPE_INT:tokens[i]=clampi(left,0,2)
	# Preserve previously unlocked petal colours when importing a 0.4 save.
	var gifts=cfg.get_value("shop","legacy",-1)
	if typeof(gifts)==TYPE_INT and gifts>=0:legacy_gifts=(gifts&7)|1
	elif not cfg.has_section("shop"):
		if total()>=8:legacy_gifts|=2
		if total()>=16:legacy_gifts|=4
	var purchases=cfg.get_value("shop","owned",1)
	if typeof(purchases)==TYPE_INT:owned=(purchases&((1<<Shop.COSTS.size())-1))|1
	owned|=legacy_gifts
	if wallet()<0:owned=legacy_gifts
	if not (owned&(1<<prefs[4])):prefs[4]=0

func add(a,b):return a+b
func total():return stars.reduce(add)
func wallet():
	var balance=total()
	for i in Shop.COSTS.size():
		if owned & ~legacy_gifts & (1<<i): balance-=Shop.COSTS[i]
	return balance

func shop():
	Shop.show_shop(self)

func buy(idx):
	if idx<0 or idx>=Shop.COSTS.size():return
	if not (owned&(1<<idx)):
		if Shop.COSTS[idx]>wallet():return
		owned|=1<<idx
	prefs[4]=idx
	save()
	shop()
	tone(935,.32)

func unlocked():
	var i=stars.find(0)
	return COUNT-1 if i<0 else i
func save():
	var cfg=ConfigFile.new()
	var values=prefs+stars
	for i in values.size():cfg.set_value("game",str(i),values[i])
	for i in tokens.size():cfg.set_value("hints",str(i),tokens[i])
	cfg.set_value("shop","owned",owned)
	cfg.set_value("shop","legacy",legacy_gifts)
	if cfg.save(save_path+".tmp")==OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path+".tmp"),ProjectSettings.globalize_path(save_path))

func quality():
	motes.visible=not prefs[3]
	motes.set_process(not prefs[3])
	Engine.max_fps=30 if prefs[3] else 60
	garden.get_child(2).shadow_enabled=not prefs[3]

func tone(freq,secs=.13):
	if not prefs[1]:return
	var wav=AudioStreamWAV.new()
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	var length=int(secs*22050)
	bytes.resize(length*2)
	for i in length:
		var t=float(i)/length
		bytes.encode_s16(i*2,int(8500*sin(TAU*freq*(1+.18*t)*i/22050)*sin(PI*t)*(1-t)))
	wav.data=bytes
	sound.stream=wav
	sound.play()

func word(i):return Words.TABLE[i].split("|")[prefs[0]]
func wipe(name):
	if name!=screen:
		if Engine.has_singleton("BloomvitoAds"):
			Engine.get_singleton("BloomvitoAds").setPlaying(name=="play")
			resize.call_deferred()
		ui.modulate.a=.32
		ui.create_tween().tween_property(ui,"modulate:a",1.0,.16)
	guide.hide()
	screen=name
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	garden.visible=name=="play"
	background.material_override.albedo_color=Color("9ebcde") if garden.visible else Color.WHITE

func label(txt,y,sz=34,color="fff7df",x=40,w=1200,h=68,wrap=false):
	var l=Label.new()
	l.layout_direction=Control.LAYOUT_DIRECTION_LTR
	ui.add_child(l)
	l.text_direction=Control.TEXT_DIRECTION_AUTO
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",FONT)
	l.add_theme_color_override("font_color",Color(color))
	if wrap:
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		while FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w-6 and sz>18: sz-=1
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_constant_override("outline_size",6)
	l.add_theme_color_override("font_outline_color",Color("102443dc"))
	l.add_theme_color_override("font_shadow_color",Color("0d1b4490"))
	l.add_theme_constant_override("shadow_offset_y",4)
	l.size=Vector2(w,h)
	l.text=txt
	l.position=Vector2(1280-x-w if prefs[0]==1 else x,y)
	return l

func button(txt,x,y,w,fn,accent=false,h=85,icon=""):
	var b=preload("res://jewel.gd").new()
	b.layout_direction=Control.LAYOUT_DIRECTION_LTR
	ui.add_child(b)
	b.position=Vector2(1280-x-w if prefs[0]==1 else x,y)
	b.size=Vector2(w,h)
	b.setup(txt,icon,accent,FONT)
	b.pressed.connect(func():
		tone(495)
		fn.call())
	return b

func home():
	wipe("home")
	var logo=TextureRect.new()
	logo.name="Wordmark"
	logo.layout_direction=Control.LAYOUT_DIRECTION_LTR
	logo.texture=LOGO
	logo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(logo)
	logo.position=Vector2(256,33)
	logo.size=Vector2(768,256)
	if not prefs[3]:
		var drift=logo.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		drift.tween_property(logo,"position:y",26.,2.6)
		drift.tween_property(logo,"position:y",33.,2.6)
	label("W A T E R   P U Z Z L E   3 D",273,27,"fff4c6",336,608,54)
	var counter=panel(513,343,254,57)
	var rim=counter.get_theme_stylebox("panel")
	rim.bg_color=Color("072044cd")
	rim.border_color=Color("ffe195ba")
	rim.set_corner_radius_all(28)
	counter.draw.connect(draw_counter.bind(counter,total()))
	label("★   "+str(total())+"  /  "+str(MAX_STARS),341,28,GOLD,517,246,55).text_direction=Control.TEXT_DIRECTION_LTR
	button(word(0)+"  ·  "+str(unlocked()+1),427,417,426,start.bind(unlocked()),true,117,"play")
	button(word(1),201,550,284,choose.bind(int(unlocked()/8)),false,90,"garden")
	button(Shop.title(self),498,550,284,shop,false,90,"bag")
	button(word(2),795,550,284,settings,false,90,"settings")

func draw_counter(p,score):
	for s in [-1,1]:
		var tip=Vector2(127+s*148,28)
		var star=PackedVector2Array()
		for i in 8:
			star.append(tip+Vector2.from_angle(PI*i/4)*(10 if i%2==0 else 3))
		p.draw_colored_polygon(star,Color("ffe09a"))
		p.draw_line(tip+Vector2(s*14,0),tip+Vector2(s*95,0),Color("ffdf96af"),2,true)
	if score>0:
		p.draw_line(Vector2(47,48),Vector2(207,48),Color("748b9a"),3,true)
		p.draw_line(Vector2(47,48),Vector2(47+160.*score/MAX_STARS,48),Color(GOLD),3,true)

func settings():
	wipe("settings")
	panel(132,62,1016,595)
	label(word(2),91,46,MINT)
	button(Words.LANG[prefs[0]],184,185,440,change.bind(0),true)
	for i in 3:
		button(word([4,5,28][i])+"   ·   "+word(30-prefs[i+1]),184,281+i*96,440,change.bind(i+1))
	label(word(6)+"   •   ★ "+str(total()),207,34,GOLD,652,440)
	button(Shop.title(self),673,314,398,shop,false,90,"bag")
	button(word(3),673,474,398,home)

func change(i):
	prefs[i]=(prefs[i]+1)%(5 if i==0 else 2)
	quality()
	save()
	settings()

func garden_name(i):
	return word(7+i if i<3 else 52+i-3)

func choose(p):
	page=posmod(p,int(COUNT/8))
	wipe("choose")
	panel(85,57,1110,606)
	label(word(1),73,45,MINT)
	button("›" if prefs[0]==1 else "‹",339,153,103,choose.bind(page-1))
	button("‹" if prefs[0]==1 else "›",838,153,103,choose.bind(page+1))
	label(garden_name(page),153,37,GOLD,450,380)
	for i in 8:
		var n=page*8+i
		var locked=n>unlocked()
		button(str(n+1)+"   "+("—" if locked else "★".repeat(stars[n])+"☆".repeat(3-stars[n])),128+i%4*259,267+int(i/4)*121,247,start.bind(n),n==unlocked(),105).disabled=locked
	button(word(3),468,541,344,home)

func start(n):
	level=n
	suggestion={}
	holding=false
	flying=false
	net=Net.new(n)
	history.clear()
	selected=-1
	busy=false
	play()

func panel(x,y,w,h):
	var plate=Panel.new()
	plate.layout_direction=Control.LAYOUT_DIRECTION_LTR
	ui.add_child(plate)
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style=StyleBoxFlat.new()
	style.bg_color=Color("10244dea")
	style.set_border_width_all(2)
	style.border_color=Color("aacbf478")
	style.set_corner_radius_all(40)
	plate.add_theme_stylebox_override("panel",style)
	plate.position=Vector2(1280-x-w if prefs[0]==1 else x,y)
	plate.size=Vector2(w,h)
	return plate

func play(turn=false):
	suggestion={}
	fit_board()
	garden.skin=prefs[4]
	if turn and garden.hubs.has(selected):garden.spin(selected,net.ports[selected])
	else:garden.draw(net,int(level/8),selected)
	hud()

func hud(attempt=-1):
	wipe("play")
	button("",1107,37,108,pause_game,false,98,"pause")
	var origin=net.primary()
	if suggestion.get("action") in ["pour","release"]:origin=suggestion.cell
	var locked=busy or net.lost or net.won()
	var pour_text=word(11 if origin==net.source else 36)
	if net.lost:pour_text=word(57)
	elif attempt!=-1:pour_text=word(56)
	var pour=button(pour_text,1028,159,240,send.bind(origin),true,151,"water")
	pour.disabled=locked
	pour.button_down.connect(begin_hold.bind(pour,origin))
	var action=suggestion.get("action","")
	var reverse=net.lost or action=="undo"
	button(word(12),1028,329,240,undo,reverse,101,"undo").disabled=busy or history.is_empty()
	button(word(13),1028,445,240,retry,false,101,"reset").disabled=busy
	var text=word(35)+"  "+str(tokens[level])
	if action!="":
		text=word({"pour":11,"release":36,"rotate":55,"open":58,"close":59,"undo":12}[action])
	var help=button(text,1028,561,240,ask_hint,action!="",103,"bulb")
	help.disabled=locked or (tokens[level]==0 and action=="")
	dock()
	if not busy and not net.lost and (action!="" or not net.splits.is_empty()):
		guide.refresh(garden,net,suggestion.get("cell",-1),action)

func ask_hint():
	if screen!="play" or busy or net.lost or net.won():return
	if not suggestion.is_empty():
		guide.flash()
		return
	if tokens[level]<=0:return
	var tip=Hint.suggest(net,level,history)
	if tip.is_empty():return
	suggestion=tip
	tokens[level]-=1
	save()
	hud()
	tone(870,.22)

# A short tap stays manual. Long presses advance one complete pulse at a time.
func begin_hold(pour,origin):
	var timer=pour.create_tween()
	timer.tween_interval(.46)
	timer.tween_callback(func():
		if busy or screen!="play" or not pour.button_pressed:return
		# Retire the original button before release can trigger a second pour.
		if origin!=net.primary():
			send(origin)
			return
		if not net.can_run():
			hud(origin)
			return
		holding=true
		send(net.primary())
	)

func _input(event):
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and not event.pressed:
		holding=false

func retry():
	if not busy:start(level)
func undo():
	if busy or history.is_empty():return
	net=history.pop_back()
	selected=-1
	play()

func pause_game():
	if screen!="play":return
	holding=false
	get_tree().paused=true
	wipe("pause")
	panel(142,71,996,578)
	label(word(14),94,44,MINT)
	label(garden_name(int(level/8))+" · "+str(level+1),188,31,"fff2c6",171,434,67)
	label(word(10)+"   "+str(net.moves)+"    •    "+word(26)+"   "+str(net.supply),263,28,"7beaff",171,434,60)
	for j in 3:
		var goal=word(27) if j==0 else "≤ "+str(net.par()+3 if j==1 else net.par())
		var line=label("★".repeat(j+1)+"    "+goal,350+j*76,31,GOLD,171,434,64)
		if j>0:line.text_direction=Control.TEXT_DIRECTION_LTR
	button(word(15),666,217,419,resume,true,98,"play")
	if not busy:
		button(word(13),666,351,419,func():resume();retry())
		button(word(16),666,476,419,func():resume();home())

func resume():
	selected=-1
	get_tree().paused=false
	fit_board()
	hud()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and screen=="play":pause_game()
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN] and is_node_ready():
		resize.call_deferred()

func _unhandled_input(e):
	if screen!="play" or busy:return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		tap(garden.pick(e.position))

func tap(i):
	if net.lost or not net.ports.has(i):return
	if i==net.source or net.tanks.has(i):
		send(i)
		return
	var old=net.copy()
	net.turn(i)
	if net.moves==old.moves:return
	history.append(old)
	selected=i
	tone(660)
	if prefs[2] and OS.has_feature("android"):Input.vibrate_handheld(25)
	play(true)

func send(i):
	if busy or net.lost or net.won():return
	while true:
		var old=net.copy()
		var path=net.pulse(i)
		if path.is_empty():
			hud(i)
			tone(185)
			return
		history.append(old)
		suggestion={}
		busy=true
		flying=true
		hud()
		tone(740,.28)
		await garden.flow(path,net).finished
		selected=-1
		flying=false
		tone(180 if net.lost else 990,.32)
		if not holding or not net.can_run():break
		garden.draw(net,int(level/8))
		i=net.primary()
	holding=false
	busy=net.won()
	play()
	if busy:
		await get_tree().create_timer(1.15,false).timeout
		result()
		busy=false

func result():
	var extra=net.moves-net.par()
	var score=3 if extra<=0 else (2 if extra<=3 else 1)
	var earned=maxi(0,score-stars[level])
	stars[level]=max(stars[level],score)
	save()
	wipe("result")
	panel(292,55,696,605)
	label(word(32 if not stars.has(0) else 17),105,46,MINT,312,656)
	label("★".repeat(score)+"☆".repeat(3-score),192,90,GOLD,310,660,129)
	label(word(10)+"  "+str(net.moves)+"    •    \u2066★ "+str(total())+" / "+str(MAX_STARS)+"\u2069",313)
	label(word(60)+"  \u2066+"+str(earned)+"\u2069",365,24,MINT,348,584,46)
	button(word(18) if level<COUNT-1 else word(1),405,426,470,start.bind(level+1) if level<COUNT-1 else choose.bind(int(COUNT/8)-1),true)
	button(word(13),354,536,280,retry)
	button(word(16),646,536,280,home)
	celebrate(score)
	tone(1250,.55)
	if Engine.has_singleton("BloomvitoAds"):
		Engine.get_singleton("BloomvitoAds").levelCompleted()

func shot(name):
	await get_tree().create_timer(.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/"+name+".png")

func click_at(p):
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=p
		get_viewport().push_input(event,true)

func check():
	stars.fill(0)
	tokens.fill(2)
	owned=1
	legacy_gifts=1
	prefs=[0,0,0,0,0]
	quality()
	home()
	await shot("home")
	click_at(ui.get_global_transform()*Vector2(640,470))
	assert(screen=="play" and level==0 and net.moves==0)
	click_at(ui.get_global_transform()*Vector2(dock_center,90))
	assert(get_tree().paused and screen=="pause")
	click_at(ui.get_global_transform()*Vector2(875,260))
	assert(screen=="play" and not get_tree().paused)
	await shot("first")
	click_at(ui.get_global_transform()*Vector2(dock_center,588))
	assert(tokens[0]==1 and guide.visible and guide.focus==11 and net.moves==0 and net.supply==1)
	await shot("gap")
	click_at(ui.get_global_transform()*Vector2(dock_center,588))
	assert(tokens[0]==1)
	for i in 25:
		assert(garden.pick(garden.cam.unproject_position(garden.point(i)))==i)
	var touch=InputEventScreenTouch.new()
	touch.position=get_viewport().get_final_transform()*garden.cam.unproject_position(garden.point(11))
	touch.pressed=true
	Input.parse_input_event(touch)
	await get_tree().process_frame
	touch=touch.duplicate()
	touch.pressed=false
	Input.parse_input_event(touch)
	await get_tree().process_frame
	assert(net.moves==1)
	ask_hint()
	assert(tokens[0]==0 and guide.focus==net.source and suggestion.action=="pour")
	print("TOUCH moves ",net.moves)
	retry()
	ask_hint()
	assert(tokens[0]==0 and suggestion.is_empty() and tokens[1]==2)
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=garden.cam.unproject_position(garden.point(11))
	get_viewport().push_input(event,true)
	assert(net.moves==1)
	click_at(ui.get_global_transform()*Vector2(dock_center,390))
	assert(net.moves==0 and net.ports[11]==5)
	tap(11)
	click_at(ui.get_global_transform()*Vector2(dock_center,250))
	assert(busy)
	_notification(NOTIFICATION_APPLICATION_PAUSED)
	await get_tree().create_timer(.25).timeout
	assert(get_tree().paused and busy)
	resume()
	while busy: await get_tree().process_frame
	assert(stars[0]==3 and unlocked()==1)
	await shot("win")
	start(5)
	for cell in net.solution:tap(cell)
	var hold_event=InputEventMouseButton.new()
	hold_event.button_index=MOUSE_BUTTON_LEFT
	hold_event.pressed=true
	hold_event.position=ui.get_global_transform()*Vector2(dock_center,250)
	get_viewport().push_input(hold_event,true)
	await get_tree().create_timer(.72).timeout
	assert(holding and busy)
	while busy:await get_tree().process_frame
	assert(net.supply==2 and not holding and not net.can_run())
	hold_event.pressed=false
	get_viewport().push_input(hold_event,true)
	tap(12)
	assert(net.can_run())
	ask_hint()
	await shot("split")
	print("HINT AND HOLD PASS")
	get_window().size=Vector2i(1000,450)
	stars.fill(0)
	restore()
	assert(stars[0]==3 and tokens[0]==0 and wallet()==3)
	buy(1)
	assert(owned==1 and wallet()==3)
	stars[1]=3
	stars[2]=2
	buy(1)
	assert(wallet()==0 and prefs[4]==1 and owned==3)
	buy(0)
	buy(1)
	restore()
	assert(wallet()==0 and prefs[4]==1 and owned==3)
	print("SHOP AND HINT SAVE PASS")
	for lang in 5:
		prefs[0]=lang
		for method in [home,settings,shop,choose.bind(1),start.bind(COUNT-1),pause_game,resume]:
			method.call()
			await get_tree().process_frame
			for c in ui.get_children():
				assert(get_viewport().get_visible_rect().grow(1).encloses(c.get_global_rect()),str(c.name))
				if c is Button:
					assert(c.caption.get_combined_minimum_size().x<=c.size.x)
					for other in ui.get_children():
						if other is Button and other!=c:assert(not c.get_rect().intersects(other.get_rect()))
		if lang==3:
			choose(1)
			await shot("levels")
		if lang==1:
			await shot("arabic")
			settings()
			await shot("settings")
	get_window().size=Vector2i(800,600)
	await get_tree().process_frame
	prefs[0]=1
	start(15)
	await shot("valves")
	start(9)
	send(net.source)
	while busy:await get_tree().process_frame
	assert(net.lost)
	undo()
	assert(not net.lost and net.supply==3)
	start(16)
	tap(11)
	send(net.source)
	while busy: await get_tree().process_frame
	assert(net.tanks[12]==1)
	undo()
	assert(net.tanks[12]==0 and net.supply==1)
	retry()
	assert(net.moves==0)
	start(23)
	for i in net.solution: tap(i)
	await shot("connected")
	send(net.source)
	await shot("flow")
	while busy:await get_tree().process_frame
	start(9)
	await shot("drain")
	start(3)
	for i in net.solution:tap(i)
	while not net.won():
		send(net.source)
		if net.won():
			await get_tree().create_timer(1.4).timeout
			await shot("bloom")
		while busy:await get_tree().process_frame
	start(COUNT-1)
	await get_tree().process_frame
	var nodes=get_tree().get_node_count()
	print("Memory before ",OS.get_static_memory_usage()," resources ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	for i in COUNT*2:
		start(i%COUNT)
		await get_tree().process_frame
	await get_tree().process_frame
	print("Memory after ",OS.get_static_memory_usage()," resources ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	print("CHECK PASS nodes ",nodes," -> ",get_tree().get_node_count()," fps ",Engine.get_frames_per_second())
	var cfg=ConfigFile.new()
	cfg.set_value("game","0","damaged")
	cfg.set_value("game","6",555)
	cfg.save(save_path)
	restore()
	assert(stars[1]==3 and prefs[0]==1)
	get_tree().quit()

func celebrate(count):
	var rng=RandomNumberGenerator.new()
	for i in count*8:
		var gleam=label("✦",225,rng.randi_range(17,39),[MINT,GOLD,"ffaacc"][i%3],608,64,64)
		var t=gleam.create_tween().set_parallel()
		var angle=i*2.4
		var offset=Vector2(cos(angle),sin(angle))*rng.randf_range(165,360)
		t.tween_property(gleam,"position",gleam.position+offset,.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(gleam,"modulate:a",0.0,.65).set_delay(.25)
		t.chain().tween_callback(gleam.queue_free)
