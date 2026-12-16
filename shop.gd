extends RefCounted

# The same swatches drive the flower preview and the live 3D petals.
const COLORS=["f95383","fff3cb","ff9854","79e6ff","b083ff","f33752"]
const COSTS=[0,8,16,24,36,48]
const NAMES=[
	"Rose|وردي|Rosa|Роза|Gül",
	"Ivory|عاجي|Marfim|Жемчуг|Fildişi",
	"Apricot|مشمشي|Damasco|Абрикос|Kayısı",
	"Glacier|جليدي|Glacial|Лёд|Buz",
	"Lilac|ليلكي|Lilás|Сирень|Leylak",
	"Ruby|ياقوتي|Rubi|Рубин|Yakut"
]
const BUY="Buy|شراء|Comprar|Купить|Satın al"
const EQUIP="Use|استخدم|Usar|Выбрать|Kullan"
const ACTIVE="In use|مُستخدم|Em uso|Выбрано|Seçili"
const LEAVES="Leaves|الأوراق|Folhas|Листья|Yaprak"
const BONUS="Earn a leaf for each new star|كل نجمة جديدة تمنحك ورقة|Ganhe uma folha por estrela nova|Лист за каждую новую звезду|Her yeni yıldız için bir yaprak"

static func title(game):
	return "Shop|المتجر|Loja|Магазин|Mağaza".split("|")[game.prefs[0]]

static func show_shop(game):
	game.wipe("shop")
	var lang=game.prefs[0]
	var balance=game.wallet()
	var sheet=game.panel(64,28,1152,664)
	sheet.get_theme_stylebox("panel").bg_color=Color("081e43f0")
	game.button(game.word(3),96,54,225,game.home,false,80)
	game.label(title(game),38,43,"fff2b4",345,590,58)
	game.label(BONUS.split("|")[lang],99,24,"b3dcef",335,610,40)
	var account=game.panel(950,59,233,67)
	var rim=account.get_theme_stylebox("panel")
	rim.border_color=Color("79d9ac")
	rim.bg_color=Color("0b3646")
	rim.set_corner_radius_all(33)
	account.draw.connect(_leaf.bind(account,Vector2(38,33),.87,44.))
	var label_x=964 if lang==1 else 1011
	game.label(LEAVES.split("|")[lang]+"  "+str(balance),59,27,"bdffd7",label_x,158,65)
	for i in COLORS.size():
		var x=98+367*(i%3)
		var y=153+261*int(i/3)
		var owned=bool(game.owned & (1<<i))
		var equipped=game.prefs[4]==i
		var tint=Color(COLORS[i])
		var card=game.panel(x,y,350,247)
		var edge=card.get_theme_stylebox("panel")
		edge.set_corner_radius_all(32)
		edge.bg_color=Color("132d54").lerp(tint,.105 if equipped else .035)
		edge.border_color=Color("ffda81") if equipped else tint.lerp(Color("143362"),.70)
		edge.set_border_width_all(3 if equipped else 2)
		card.draw.connect(_flower.bind(card,tint))
		game.label(NAMES[i].split("|")[lang],114+y,27,"fff3db",x+24,302,46)
		if equipped:
			var current=game.panel(x+39,y+170,272,61)
			var band=current.get_theme_stylebox("panel")
			band.bg_color=Color("0c4a4c")
			band.border_color=Color("57e4ae")
			band.set_corner_radius_all(30)
			game.label("✓  "+ACTIVE.split("|")[lang],y+169,27,"a7ffdc",x+44,262,62)
			continue
		var caption=EQUIP.split("|")[lang] if owned else BUY.split("|")[lang]+"  ·  "+str(COSTS[i])
		var available=owned or balance>=COSTS[i]
		var b=game.button(caption,x+36,y+161,278,game.buy.bind(i),available,82)
		b.disabled=not available
		if not owned:
			b.glyph.draw.connect(_leaf.bind(b.glyph,Vector2(39,39),.87,32.))
			b.caption.position.x=39
			b.caption.size.x=225
			var font=b.caption.get_theme_font("font")
			var sz=29
			while sz>18 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>212:sz-=1
			b.caption.add_theme_font_size_override("font_size",sz)

# Two faces and a midrib keep the leaf recognizable on the small price buttons.
static func _leaf(canvas,pos,angle,length):
	var axis=Vector2.from_angle(-angle)*length
	var side=axis.orthogonal()
	var base=pos-axis*.5
	for signum in [-1,1]:
		var outline=PackedVector2Array()
		for k in 17:
			var t=k/16.
			outline.append(base+axis*t+side*signum*.285*sin(PI*t))
		canvas.draw_colored_polygon(outline,Color("bcf65d" if signum<0 else "44c979"))
		canvas.draw_polyline(outline,Color("105748"),1.9,true)
	canvas.draw_line(base-axis*.13,base+axis*.84,Color("185946"),length*.059,true)
	canvas.draw_line(base+axis*.06,base+axis*.75,Color("e1ff82"),length*.028,true)

static func _flower(card,tint):
	var center=Vector2(175,65)
	for j in 7:
		card.draw_circle(center,71-5*j,Color(tint,.032),true,-1,true)
	for s in [-1,1]:
		_leaf(card,center+Vector2(48*s,18),.34 if s==1 else PI-.34,48.)
		_leaf(card,center+Vector2(39*s,32),-.24 if s==1 else PI+.24,39.)
		var star=center+Vector2(s*68,-22)
		var points=PackedVector2Array()
		for step in 8:
			points.append(star+Vector2.from_angle(PI*step/4)*(9. if step%2==0 else 2.7))
		card.draw_colored_polygon(points,Color("ffe2a0"))
		card.draw_circle(star+Vector2(s*13,12),2.6,tint,true,-1,true)
	# Petals use two coloured halves so the ridge catches the light.
	for i in 6:
		var axis=Vector2.from_angle((i+.5)*PI/3.)
		var side=axis.orthogonal()
		for face in [-1,1]:
			var pts=PackedVector2Array()
			var shades=PackedColorArray()
			for k in 25:
				var a=k*PI/24.
				var t=(1.-cos(a))*.5
				pts.append(center+axis*51.*t+side*face*sin(a)*(13.+8.*t))
				var c=tint.darkened(.39).lerp(tint.lightened(.42 if face>0 else .13),t)
				shades.append(c)
			card.draw_polygon(pts,shades)
			card.draw_polyline(pts,tint.darkened(.29),1.6,true)
		card.draw_line(center+axis*9.,center+axis*38.,Color("#ffffff61"),1.5,true)
	card.draw_circle(center,15,Color("a94b27"),true,-1,true)
	card.draw_circle(center,13,Color("ffb72f"),true,-1,true)
	card.draw_circle(center+Vector2(-2,-3),9,Color("ffe684"),true,-1,true)
	for i in 8:
		card.draw_circle(center+Vector2.from_angle(i*PI/4)*11.,1.8,Color("fff3bf"),true,-1,true)
