extends Node3D
var cam=Camera3D.new()
var board=Node3D.new()
var mats={}
var instances={}
var instance_material=StandardMaterial3D.new()
var box=BoxMesh.new()
var ball=SphereMesh.new()
var leaf: ArrayMesh
var bud=SphereMesh.new()
var drum=CylinderMesh.new()
var markers={}
var flowers={}
var soils={}
var water
var rotation_tween:Tween
var canals=preload("res://canal.gd").new()
var hubs={}
var highlights={}
var last_tile=-1
var skin=0
var span=1.0

func _ready():
	instance_material.vertex_color_use_as_albedo=true
	instance_material.vertex_color_is_srgb=true
	instance_material.roughness=.57
	instance_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	tile=rounded_tile()
	leaf=leaf_mesh()
	bud.radial_segments=8
	bud.rings=4
	ring.inner_radius=.32
	ring.outer_radius=.5
	ring.rings=48
	ring.ring_segments=8
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=6.35
	cam.position=Vector3(0,7.6,6.5)
	cam.look_at(Vector3.ZERO)
	add_child(board)
	ball.radial_segments=18
	ball.rings=9
	drum.radial_segments=48
	drum.top_radius=.82
	drum.bottom_radius=.82
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-58,-35,0)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=20
	sun.shadow_bias=0.04
	sun.light_energy=0.62
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("103b42")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fffbef")
	env.ambient_light_energy=0.33
	cam.environment=env

func point(i):
	return Vector3((i%5-2)*span,0,int(i/5)-2)

func pick(p):
	var pos=Plane(Vector3.UP,0.21).intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
	if pos==null:return -1
	pos.x/=span
	if max(abs(pos.x),abs(pos.z))>=2.5: return -1
	return roundi(pos.x)+5*roundi(pos.z)+12

func mat(c):
	if not mats.has(c):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(c)
		m.roughness=0.57
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mats[c]=m
	return mats[c]

func part(p,s,c,type=0,parent=board):
	var m=MeshInstance3D.new()
	m.mesh=[box,ball,drum,tile,ring][type]
	m.material_override=mat(c)
	parent.add_child(m)
	m.position=p
	m.scale=s*([1.0,1.0,0.5,1.0,1.0][type])
	return m

# Static parts share a primitive and one material per moving parent. Keep instance
# data off the scene tree until its final size is known to avoid temporary nodes.
func stage(p,s,c,type=0,parent=board,angles=Vector3.ZERO):
	if not instances.has(parent):instances[parent]={}
	var groups=instances[parent]
	if not groups.has(type):groups[type]=[]
	var local_scale=s*.5 if type==2 else s
	var basis=Basis.from_euler(angles)*Basis.from_scale(local_scale)
	groups[type].append([Transform3D(basis,p),Color(c)])

func batch():
	for parent in instances:
		var groups=instances[parent]
		for type in groups:
			var items=groups[type]
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=true
			mm.mesh=[box,ball,drum,tile,ring,leaf,bud][type]
			mm.instance_count=items.size()
			for k in items.size():
				mm.set_instance_transform(k,items[k][0])
				mm.set_instance_color(k,items[k][1])
			var group=MultiMeshInstance3D.new()
			group.multimesh=mm
			group.material_override=instance_material
			parent.add_child(group)
	instances.clear()

var tile
var ring=TorusMesh.new()

func rounded_tile():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var layers=[]
	for strip in [Vector2(.47,0),Vector2(.5,.23),Vector2(.5,.76),Vector2(.48,.94),Vector2(.45,1)]:
		var points=[]
		for k in 4:
			var a=PI/2*k
			var center=Vector3(cos(a+PI/4),0,sin(a+PI/4))*.455
			for j in 6:
				var t=a+j*PI/10
				points.append(center+Vector3(cos(t),0,sin(t))*(strip.x-.322)+Vector3.UP*(strip.y-.5))
		if layers.size():
			var last=layers.back()
			for i in points.size():
				var j=(i+1)%points.size()
				for v in [last[i],last[j],points[i],points[i],last[j],points[j]]:st.add_vertex(v)
		layers.append(points)
	var roof=layers.back()
	st.set_smooth_group(1)
	for i in roof.size():
		for v in [Vector3.UP*.5,roof[i],roof[(i+1)%roof.size()]]:st.add_vertex(v)
	st.generate_normals()
	return st.commit()

# The ridge gives each blade two distinct faces, even without cast shadows.
func leaf_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=[]
	for pair in [[0.,.01],[.33,.48],[.64,.43],[1.,.01]]:
		var t=pair[0]
		var arch=sin(PI*t)
		var y=t*.59+.24*arch
		rows.append([Vector3(-pair[1],y,t),Vector3(0,y+.12*arch,t),Vector3(pair[1],y,t)])
	for row in 3:
		for k in 2:
			st.set_smooth_group(k)
			for v in [0,1,2,1,3,2]:
				st.add_vertex(rows[row+int(v/2)][k+v%2])
	st.generate_normals()
	return st.commit()

const LEAVES=[
	["217159","31945e","61bd63","c4e96e"],
	["aa4445","e5673d","f98944","ffd769"],
	["423a8c","7149be","ac6eea","eea4f0"],
	["a62d62","dc4d68","ff8771","ffd19a"],
	["14604c","248e71","21c896","94f9ab"],
	["305296","457ccd","78cbe4","defbff"]
]

func wildflower(p,scale_factor,g,seed_angle):
	var white=["fff6c5","fffabc","ffe3fb","fff8b0","f4ffb3","eeeaff"][g]
	for k in 5:
		var a=k*TAU/5+seed_angle
		stage(p+Vector3(cos(a),0,sin(a))*.047*scale_factor,Vector3(.102,.044,.066)*scale_factor,white,6,board,Vector3(0,-a,.22))
	stage(p+Vector3.UP*.023*scale_factor,Vector3(.067,.06,.067)*scale_factor,"ffae35",6)

func foliage(p,g,i,rng):
	var palette=LEAVES[g]
	var corner=i in [0,4,20,24]
	var angle=rng.randf_range(0,TAU)
	# Three rosettes per patch. Leaves and florets batch across the board.
	for j in (1 if corner else 3):
		var a=angle+j*TAU/3.
		var q=p+Vector3(cos(a)*span,0,sin(a))*(0. if corner else .236)+Vector3.UP*.061
		for k in 7:
			var length=rng.randf_range(.14,.24) if not corner else .43
			var tone=0 if k<2 else (1 if k<4 else (2 if k<6 else 3))
			var pitch=-.06*k
			stage(q,Vector3(length*.69,length,length*1.1),palette[tone],5,board,Vector3(pitch,a+k*2.4,0))
		if not corner and (j==0 or (i+j)%4==0):
			wildflower(q+Vector3.UP*.189,rng.randf_range(.72,1.03),g,a)
	if not corner:return
	stage(p+Vector3.UP*.28,Vector3(.14,.52,.14),"794630",2)
	for a in 9:
		var t=a*2.4+angle
		var pos=p+Vector3(.255*span*cos(t),.36+a*.043,.255*sin(t))
		stage(pos,Vector3(.51,.44,.48),palette[int(a/3)],1)
		if a>3:
			for k in 4:
				var base=pos+Vector3.UP*.163
				stage(base,Vector3(.097,.11,.15),palette[2+(k%2)],5,board,Vector3(-.22,t+k*1.65,0))
			if (a+i)%2==1:wildflower(pos+Vector3.UP*.267,.91,g,t)

func channel(p,mask,fixture,parent=board):
	var piece=MeshInstance3D.new()
	piece.mesh=canals.get_mesh(mask,fixture,span)
	parent.add_child(piece)
	piece.position=p
	if mask not in [5,10] and (fixture or mask not in [3,6,12,9]):
		stage(p+Vector3.UP*.09,Vector3(.806,.094,.806),"c3844c",2,parent)
		stage(p+Vector3.UP*.126,Vector3(.745,.044,.745),"244567",2,parent)

func draw(net,g,selected=-1):
	hubs.clear()
	highlights.clear()
	last_tile=-1
	for n in board.get_children():n.free()
	markers.clear()
	flowers.clear()
	soils.clear()
	var rng=RandomNumberGenerator.new()
	rng.seed=44+g
	for v in [[-.5,5.24,.35,"192b53"],[-.46,5.30,.055,"efb965"],[-.32,5.34,.24,"165573"],[-.217,5.38,.15,"d99b45"],[-.17,5.33,.11,"173754"]]:
		stage(Vector3.UP*v[0],Vector3(v[1]+5.*(span-1.),v[2],v[1]),v[3],3)
	for i in 25:
		var p=point(i)
		var active=net.ports.has(i)
		var stone=["469e85","b57167","6776ac","b75575","398680","588acf"][g]
		if net.splits.has(i):stone="ce7623"
		stage(p-Vector3.UP*.083,Vector3(span-.016,.23,.984),"ffcb52" if selected==i else stone,3)
		stage(p+Vector3.UP*.02,Vector3(span-.08,.073,.92),"ffce61" if net.splits.has(i) else ("fff0a0" if selected==i else (["7ac2a5","dfa77c","99a3d5","ffb6ba","90eac8","abcaf0"][g] if active else ["1d634a","843e3e","332f69","82394c","0a4e52","1b426b"][g])),3)
		if not active:
			foliage(p,g,i,rng)
			continue
		var fixture=net.valves.has(i) or net.tanks.has(i) or net.need.has(i) or i==net.source
		if fixture:
			channel(p,net.ports[i],true)
		else:
			var hub=Node3D.new()
			board.add_child(hub)
			hub.position=p
			hubs[i]=hub
			channel(Vector3.ZERO,net.ports[i],false,hub)
			var glow=part(p+Vector3.UP*.052,Vector3(span-.032,.018,.968),"ffcf51",3)
			glow.hide()
			highlights[i]=glow

		if i==net.source or net.tanks.has(i):
			var spring=i==net.source
			var full=net.tanks.get(i,net.supply)>0
			stage(p+Vector3.UP*.21,Vector3(.79,.38,.79),"137caa" if spring else "bd5a29",2)
			for y in [.15,.36]:
				stage(p+Vector3.UP*y,Vector3(.85,.07,.85),"ffe2a1",2)
			stage(p+Vector3.UP*.393,Vector3(.68,.05,.68),"24ddfa" if full else "553943",2)
			if spring and full:
				for j in 5:
					stage(p+Vector3.UP*.49,Vector3(.125,.46,.125),"79ffff",1,board,Vector3(0,j*1.257,.78))
				stage(p+Vector3.UP*.75,Vector3(.13,.19,.13),"e2ffff",1)
			if not spring:
				stage(p+(point(net.inlet[i])-p).normalized()*.36+Vector3.UP*.44,Vector3(.17,.1,.17),"fff19d",1)
		elif net.valves.has(i):
			var paint="26dd99" if net.valves[i] else "ff424b"
			stage(p+Vector3.UP*.21,Vector3(.48,.32,.48),"894232",2)
			var wheel=Node3D.new()
			board.add_child(wheel)
			wheel.position=p+Vector3.UP*.43
			stage(Vector3.ZERO,Vector3(.61,.61,.61),paint,4,wheel)
			for a in 3:
				stage(Vector3.ZERO,Vector3(.53,.08,.067),paint,0,wheel,Vector3(0,a*PI/3,0))
			stage(Vector3.UP*.04,Vector3(.2,.13,.2),"ffc773",2,wheel)
			stage(Vector3.UP*.114,Vector3(.122,.033,.122),"64392e",2,wheel)
			stage(Vector3.UP*.132,Vector3(.09,.015,.028),"ffedaf",0,wheel,Vector3(0,PI/2 if net.valves[i] else 0,0))
			if i==selected:
				wheel.rotation.y=PI/2 if net.valves[i] else -PI/2
				rotation_tween=wheel.create_tween()
				rotation_tween.tween_property(wheel,"rotation:y",0.,.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif net.need.has(i):
			stage(p+Vector3.UP*.135,Vector3(.91,.245,.91),"ffb376",2)
			soils[i]=part(p+Vector3.UP*.14,Vector3(.83,.28,.83),"95543a",2)
			var f=Node3D.new()
			board.add_child(f)
			f.position=p+Vector3.UP*.25
			flowers[i]=f
			stage(Vector3.UP*.26,Vector3(.07,.53,.07),"28834c",2,f)
			for a in [-1,1]:
				stage(Vector3(.14*a,.18,0),Vector3(.36,.14,.2),"73dc55",1,f,Vector3(0,0,a*.6))
			for a in 6:
				stage(Vector3(.192*cos(a*PI/3),.55,.192*sin(a*PI/3)),Vector3(.39,.164,.245),preload("res://shop.gd").COLORS[skin],1,f,Vector3(0,-a*PI/3,.24))
				stage(Vector3(.103*cos(a*PI/3),.642,.103*sin(a*PI/3)),Vector3(.064,.07,.064),"ffed8d",1,f)
			stage(Vector3.UP*.63,Vector3(.25,.19,.25),"ffd242",1,f)
			f.scale=Vector3.ONE*(1.0 if net.need[i]==0 else (.7 if net.need[i]<net.initial[i] else .62))
			if net.need[i]<net.initial[i]: soils[i].material_override=mat("77512b")
			if not net.need[i]: soils[i].material_override=mat("457843")
		if i==net.drain:
			var x=Label3D.new()
			board.add_child(x)
			x.position=p+Vector3.UP*.91
			x.text="×"
			x.font=preload("res://font.ttf")
			x.font_size=144
			x.pixel_size=.003
			x.outline_size=36
			x.modulate=Color("ff965b")
			x.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		for dict in [net.need,net.tanks,{net.source:net.supply}]:
			if dict.has(i):
				var label=Label3D.new()
				board.add_child(label)
				label.font=preload("res://font.ttf")
				label.text=str(dict[i]) if dict[i]>0 or not net.need.has(i) else ""
				label.position=p+Vector3(.29*span,.48,.48)
				label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
				label.font_size=135
				label.pixel_size=.002
				label.outline_size=63
				label.outline_modulate=Color("122747")
				label.no_depth_test=true
				markers[i]=label
	batch()
	water=part(Vector3.ZERO,Vector3(.33,.36,.33),"21ecff",1)
	water.hide()

func spin(i,ports):
	if is_instance_valid(rotation_tween) and rotation_tween.is_running():rotation_tween.custom_step(.3)
	if highlights.has(last_tile):highlights[last_tile].hide()
	last_tile=i
	var hub=hubs[i]
	highlights[i].show()
	# Retract the extra straight ends for the turn, then seat the new mesh.
	hub.get_child(0).mesh=canals.get_mesh((ports*8)%15,false)
	rotation_tween=hub.create_tween().set_parallel()
	rotation_tween.tween_property(hub,"rotation:y",-PI/2,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rotation_tween.tween_property(hub,"position:y",.085,.075)
	rotation_tween.tween_property(hub,"position:y",0.0,.115).set_delay(.075)
	rotation_tween.chain().tween_callback(func():
		hub.rotation.y=0.
		hub.get_child(0).mesh=canals.get_mesh(ports,false,span))

func route_points(path,net):
	var route=[point(path.front())]
	for n in range(1,path.size()-1):
		var cell=path[n]
		var center=point(cell)
		var a=(point(path[n-1])-center)*.5
		var b=(point(path[n+1])-center)*.5
		route.append(center+a)
		if net.ports[cell] in [3,6,12,9] and not net.valves.has(cell):
			if abs(a.x)>.5:
				a=a.normalized()*.5
				route.append(center+a)
			var outer=b
			b=b.normalized()*.5
			for j in range(1,7):
				var angle=j*PI/14
				route.append(center+a*(1-sin(angle))+b*(1-cos(angle)))
			if abs(outer.x)>.5:route.append(center+b)
			b=outer
		else:
			route.append(center)
		route.append(center+b)
	route.append(point(path.back()))
	return route

func flow(path,net):
	if is_instance_valid(rotation_tween) and rotation_tween.is_running():rotation_tween.custom_step(.3)
	var bloom=net.need.get(path.back(),1)==0
	water.show()
	var t=create_tween()
	var route=route_points(path,net)
	water.position=route.front()+Vector3.UP*.36
	# Reveal one growing segment at a time, with one mesh submission per trail.
	var trail=MultiMesh.new()
	trail.transform_format=MultiMesh.TRANSFORM_3D
	trail.mesh=box
	trail.instance_count=route.size()-1
	trail.visible_instance_count=0
	var ribbon=MultiMeshInstance3D.new()
	ribbon.multimesh=trail
	ribbon.material_override=mat("36dfea")
	board.add_child(ribbon)
	var segment=0
	for n in range(1,route.size()):
		var previous=route[n-1]+Vector3.UP*.18
		var target=route[n]+Vector3.UP*.18
		var delta=target-previous
		if delta.length()<.001:continue
		var duration=.21*delta.length()
		var basis=Basis(Vector3.UP,atan2(delta.x,delta.z))
		t.tween_property(water,"position",target+Vector3.UP*.15,duration)
		t.parallel().tween_method(_grow_trail.bind(trail,segment,previous,delta,basis),0.,1.,duration)
		segment+=1
	var end=path.back()
	if flowers.has(end):
		t.tween_callback(func():markers[end].text=str(net.need[end]) if not bloom else "")
		var m=soils[end].material_override.duplicate()
		soils[end].material_override=m
		t.tween_property(m,"albedo_color",Color("457843" if bloom else "77512b"),.32)
		t.parallel().tween_property(flowers[end],"scale",Vector3.ONE*(1.0 if bloom else .7),.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return t

func _grow_trail(t:float,trail:MultiMesh,index:int,origin:Vector3,delta:Vector3,basis:Basis):
	var length=lerpf(.02,delta.length()+.046,t)
	var frame=basis*Basis.from_scale(Vector3(.235,.065,length))
	trail.set_instance_transform(index,Transform3D(frame,origin+delta*(.5*t)))
	trail.visible_instance_count=index+1
