extends Button
var emblem=""
var caption:Label
var face:ColorRect
var glyph:Control
var motion:Tween
var depression=0.0
var ink=Color("fff4d4")

func setup(txt,icon,accent,font):
	emblem=icon
	tooltip_text=""
	flat=true
	focus_mode=Control.FOCUS_NONE
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","pressed","hover","disabled","focus","hover_pressed"]:
		add_theme_stylebox_override(key,StyleBoxEmpty.new())
	face=ColorRect.new()
	face.layout_direction=Control.LAYOUT_DIRECTION_LTR
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(face)
	face.position=Vector2.ZERO
	face.size=size
	var fx=ShaderMaterial.new()
	fx.shader=preload("res://jewel.gdshader")
	face.material=fx
	var aqua=icon=="water"
	var primary=icon=="play" and size.y>100
	var colors=["375889","112444","b6dafa"]
	if accent:colors=["ffc960","d37b28","fff4b1"]
	if aqua:colors=["36ebec","0370be","caffff"]
	if primary:
		colors=["47ecad","03735f","fff0a5"]
		fx.set_shader_parameter("primary",true)
	for i in 3:fx.set_shader_parameter(["top","base","edge"][i],Color(colors[i]))
	fx.set_shader_parameter("dimensions",size)
	fx.set_shader_parameter("radius",minf(32.,minf(size.x,size.y)*.5-6.) if not (aqua or primary) else 52.)
	if accent and not aqua and not primary:ink=Color("421e18")
	glyph=Control.new()
	glyph.layout_direction=Control.LAYOUT_DIRECTION_LTR
	add_child(glyph)
	glyph.position=Vector2.ZERO
	glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glyph.size=size
	glyph.draw.connect(paint)
	caption=Label.new()
	caption.layout_direction=Control.LAYOUT_DIRECTION_LTR
	glyph.add_child(caption)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_override("font",font)
	caption.add_theme_color_override("font_color",ink)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.text_direction=Control.TEXT_DIRECTION_AUTO
	caption.text=txt
	var left=49 if icon!="" and not aqua else 0
	if primary:left=68
	caption.position=Vector2(left,52 if aqua else -2)
	caption.size=size-Vector2(left,57 if aqua else 0)
	var sz=43 if primary else (35 if aqua else 29)
	while sz>15 and font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>caption.size.x-29:sz-=1
	caption.add_theme_font_size_override("font_size",sz)
	if aqua or primary:
		caption.add_theme_color_override("font_outline_color",Color("055850" if primary else "116091"))
		caption.add_theme_constant_override("outline_size",7 if primary else 5)
	button_down.connect(press_effect.bind(true))
	button_up.connect(press_effect.bind(false))
	mouse_entered.connect(func():fx.set_shader_parameter("glow",.65 if not disabled else 0.))
	mouse_exited.connect(func():fx.set_shader_parameter("glow",0.))
	sync.call_deferred()

func sync():
	face.material.set_shader_parameter("disabled",1.0 if disabled else 0.0)
	glyph.modulate=Color("8ea5b9") if disabled else Color.WHITE
	if disabled:mouse_default_cursor_shape=Control.CURSOR_ARROW

func press_effect(down):
	if motion:motion.kill()
	motion=create_tween().set_parallel()
	motion.tween_property(glyph,"position:y",5.0 if down else 0.0,.085)
	motion.tween_method(set_depth,depression,1.0 if down else 0.0,.085)

func set_depth(amount):
	depression=amount
	face.material.set_shader_parameter("pressed",amount)

func paint():
	var p=Vector2(36,size.y*.5-2)
	if caption.text=="":p.x=size.x/2
	match emblem:
		"water":
			p=Vector2(size.x/2,45)
			var shape=PackedVector2Array([p+Vector2(0,-29)])
			for i in 39:shape.append(p+Vector2(0,5)+Vector2.from_angle(-.64+i*(PI+1.28)/38)*20)
			glyph.draw_colored_polygon(shape,Color("edffff"))
			glyph.draw_arc(p+Vector2(0,5),13,.3,1.64,24,Color("37bddd"),4,true)
		"undo":
			glyph.draw_polyline([p+Vector2(-5,-10),p+Vector2(5,-10)],ink,5,true)
			glyph.draw_arc(p+Vector2(5,1),11,-PI/2,PI/2,28,ink,5,true)
			glyph.draw_line(p+Vector2(5,12),p+Vector2(-9,12),ink,5,true)
			glyph.draw_colored_polygon([p+Vector2(-16,-10),p+Vector2(-3,-20),p+Vector2(-3,0)],ink)
		"reset":
			var a=-PI*.87
			glyph.draw_arc(p,14,a,PI*.89,38,ink,4.5,true)
			var v=p+Vector2.from_angle(a)*14
			var d=Vector2.from_angle(a+PI/2)
			glyph.draw_colored_polygon([v-d*9,v+d*4+d.orthogonal()*9,v+d*4-d.orthogonal()*9],ink)
		"pause":
			for s in [-1,1]:glyph.draw_rect(Rect2(p+Vector2(s*8-4,-14),Vector2(8,28)),ink)
		"play":
			if size.y>100:
				p.x=62
				glyph.draw_circle(p,34,Color("025853"),true,-1,true)
				glyph.draw_circle(p,33,Color("ffdf83"),false,3,true)
				glyph.draw_colored_polygon([p+Vector2(-9,-17),p+Vector2(18,0),p+Vector2(-9,17)],ink)
			else:glyph.draw_colored_polygon([p+Vector2(-8,-14),p+Vector2(14,0),p+Vector2(-8,14)],ink)
		"bulb":
			var lamp=Color("ffdc77") if ink!=Color("421e18") else ink
			glyph.draw_circle(p+Vector2(0,-5),11,lamp,true,-1,true)
			for s in 5:
				var d=Vector2.from_angle(PI+s*PI/4)
				glyph.draw_line(p+Vector2(0,-5)+d*15,p+Vector2(0,-5)+d*20,lamp,3.0,true)
			for y in [7,13]:
				glyph.draw_line(p+Vector2(-6,y),p+Vector2(6,y),lamp,3.0,true)
		"bag":
			glyph.draw_polyline([p+Vector2(-19,-14),p+Vector2(-13,-14),p+Vector2(-7,7),p+Vector2(13,7),p+Vector2(18,-8),p+Vector2(-10,-8)],ink,3.8,true)
			for x in [-5,11]:glyph.draw_circle(p+Vector2(x,15),3.7,ink,true,-1,true)
			glyph.draw_line(p+Vector2(-8,0),p+Vector2(15,0),ink,3.5,true)
		"garden":
			for i in 6:glyph.draw_circle(p+Vector2.from_angle(i*PI/3)*11,5,ink)
			glyph.draw_circle(p,5,ink)
		"settings":
			for i in 8:glyph.draw_line(p+Vector2.from_angle(i*PI/4)*10,p+Vector2.from_angle(i*PI/4)*16,ink,6,true)
			glyph.draw_arc(p,10,0,TAU,32,ink,5,true)
