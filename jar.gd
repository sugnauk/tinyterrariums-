extends Node3D
const STEP=.12
const R=24
const N=49
const SEASONS=["Autumn","Spring","Summer","Winter"]
var boost_rate=30.
var cam=Camera3D.new()
var room=preload("res://room.gd").new()
var world=Node3D.new()
var shader=ShaderMaterial.new()
var meshes=[]
var batches=[]
var cells=[]
var neighbours={}
var jars=[]
var slot=0
var gold=0
var jar
var mode="View"
var angle=0.
var pitch=.39
var time=0.
var tick=0.
var ambient=false

var fish=[]
const Wild=preload("res://wildlife.gd")
const Visitors=preload("res://visitors.gd")
var wildlife_root=Node3D.new()
var actor_uid=0
var discoveries={}
var food_points=[]
var effects=[]
var falling=[]
var previous=[]
var status=""
var until=0.
var pressed=false
var point=Vector2.ZERO
var last=0.
var rng=RandomNumberGenerator.new()
var web=OS.has_feature("web")
var callback
var last_eco=0.
var motes=Node3D.new()
var weather=0
var dirty=false

var drops=Node3D.new()
const Catalog=preload("res://catalogue.gd")
const Models=preload("res://miniature_models.gd")
const Climate=preload("res://climate.gd")
const Architecture=preload("res://architecture.gd")
var building_preview=Node3D.new()
var pending_build={}
var fires=[]
var lift={}
const Commerce=preload("res://commerce.gd")
var stock={}
var contract={}
var fulfilled=[]
var reputation=0
var archive=[]
var pricebook={}
var catalog_tiers={}
var goal_cache={}
var goal_clock=-100.
var selling=false
const Workshop=preload("res://workshop.gd")
var tier=0
var legacy_access=false
const Eco=preload("res://ecology.gd")
const Genome=preload("res://genetics.gd")
var seed_lots={}
var gene_serial=0
var seed_source=-1
var inspect_data={}
var seed_open={}
var plant_health=100.
const Sim=preload("res://granular.gd")
var sim=Sim.new()
var terrain=preload("res://terrain.gd").new()
var objects=Node3D.new()
var supply=[0,24000,14000,28000,36000,18000,0,12000,12000,12000]
const MATERIAL_TO_ID={"Sand":1,"Gravel":2,"Soil":3,"Water":4,"Clay":5,"Compost":7,"Coarse sand":8,"Charcoal":9}
const TOOLS=["Dig","Rake","Tamper","Drain","Spoon","Spring"]
var redo=[]
var opened={}
var flow=2
var physics_clock=0.
var physics_budget=3500
var mesh_budget=6
var display_clock=0.
var save_clock=0.
var mesh_clock=0.
var build_time=0
var zoom=1.
var last_item_refresh=0.
var last_hit=-1
var sim_moves=0
var spring_clock=0.
var lid_target=0.
var lid_pos=0.
func material_tool():
	return mode in MATERIAL_TO_ID or mode in TOOLS
func root_stack(i):
	return jar.layers[i]
func foundation(i):
	var st=jar.layers[i]
	return st.trim_suffix("w")
func flush_sim():
	sim.write_columns(jar.layers)
	jar.rocks=sim.rocks.duplicate(true)
func load_sim():
	sim.load_columns(jar.layers)
	sim.load_rocks(jar.get("rocks",[]))
	terrain.reset(sim)
	terrain.flush(64)


func _ready():
	var bg=CanvasLayer.new()
	bg.layer=-1
	add_child(bg)
	bg.add_child(room)
	var env=Environment.new()
	env.background_mode=Environment.BG_CANVAS
	env.background_canvas_max_layer=-1
	get_world_3d().environment=env
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=12.8
	add_child(cam)
	add_child(world)
	add_child(terrain)
	add_child(objects)
	add_child(wildlife_root)
	add_child(building_preview)
	add_child(drops)
	add_child(motes)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(glints)
	glints.game=self
	camera()
	shader.shader=preload("res://tone.gdshader")
	var ball=SphereMesh.new()
	ball.radial_segments=7
	ball.rings=3
	var disk=CylinderMesh.new()
	disk.radial_segments=64
	disk.height=1
	disk.top_radius=.5
	disk.bottom_radius=.5
	meshes=[BoxMesh.new(),ball,disk]
	for i in N*N:
		if pos(i).length()<2.91:
			cells.append(i)
	for i in cells:
		neighbours[i]=[]
		for j in [i-1,i+1,i-N,i+N]:
			if pos(j).length()<2.91 and j>=0 and j<N*N and abs(pos(j).x-pos(i).x)<.2:
				neighbours[i].append(j)
	var load_path=SAVE
	if not FileAccess.file_exists(load_path):
		load_path=SAVE+".bak" if FileAccess.file_exists(SAVE+".bak") else SAVE+".tmp" if FileAccess.file_exists(SAVE+".tmp") else "user://jars2.json"
	var data=null
	if web:
		var stored=str(JavaScriptBridge.get_interface("window").readSave())
		if not stored.is_empty():data=JSON.parse_string(stored)
	if not data is Dictionary and FileAccess.file_exists(load_path):
		data=JSON.parse_string(FileAccess.get_file_as_string(load_path))
	if not data is Dictionary and FileAccess.file_exists(SAVE+".bak"):
		data=JSON.parse_string(FileAccess.get_file_as_string(SAVE+".bak"))
	if data is Dictionary:
		jars=data.jars
		gold=int(data.gold)
		slot=int(data.slot)
		used=data.used
		completed=data.completed
		boost=data.boost
		boost_slot=int(data.boost_slot)
		boost_rate=data.rate
		migrants=data.migrants
		supply=data.get("supply",supply)
		opened=data.get("opened",{})
		flow=int(data.get("flow",2))
		actor_uid=int(data.get("actor_uid",0))
		discoveries=data.get("discoveries",{})
		seed_lots=data.get("seed_lots",{})
		gene_serial=int(data.get("gene_serial",0))
		tier=int(data.get("tier",0))
		legacy_access=bool(data.get("legacy_access",false))
		stock=data.get("stock",{})
		contract=data.get("contract",{})
		fulfilled=data.get("fulfilled",[])
		reputation=int(data.get("reputation",0))
		archive=data.get("archive",[])
		if not data.has("tier"):
			# Grandfather previously built terrariums without unlocking a fresh save.
			legacy_access=bool(data.get("completed",false)) or int(data.slot)>0 or jars.any(func(j):return j.items.any(func(a):return Workshop.required(a[0])>0))
			if not legacy_access:
				for k in jars.size():jars[k].unlocked=k==0

		for j in jars:
			if not j.has("springs"):j["springs"]=[]
			if not j.has("rocks"):j["rocks"]=[]
	if jars.is_empty():
		for s in 5:jars.append(fresh(s))
		if FileAccess.file_exists("user://jars1.json"):
			var old=JSON.parse_string(FileAccess.get_file_as_string("user://jars1.json"))
			if old is Dictionary:
				migrants=true
				for j in old.jars:
					j.stamp=Time.get_unix_time_from_system()
					j.springs=[]
					j.rocks=[]
					j.unlocked=true
					for a in j.items:
						a[0]={"Seed":"Maple","Tree":"Maple","Rock":"Pebbles"}.get(a[0],a[0])
					jars.append(j)
	while jars.size()<5:jars.append(fresh(jars.size()))
	for k in jars.size():
		Workshop.ensure(jars[k],k)
		Eco.ensure(jars[k])
		Climate.ensure(jars[k])
		tier=maxi(tier,int(jars[k].stage)) if jars[k].unlocked and not legacy_access else tier
	if stock.is_empty():
		for st in range(0,mini(4,tier)+1):Commerce.grant(stock,st)
		if legacy_access:
			for n in TREES+PLANTS+ANIMALS+HOMES+ROCKS:stock[n]=maxi(3,int(stock.get(n,0)))
	for n in TREES+PLANTS+ANIMALS+HOMES+ROCKS:pricebook[n]=Commerce.prices(n)
	for n in Catalog.ALL:catalog_tiers[n]=Catalog.tier(n)
	open_jar(slot)
	if web:
		callback=JavaScriptBridge.create_callback(command)
		JavaScriptBridge.get_interface("window").garden=callback
	sync_ui()

func pos(i):
	return Vector3((int(i)%N-R)*STEP,0,(floor(float(i)/N)-R)*STEP)
func index(p):
	return roundi(p.x/STEP)+R+N*(roundi(p.z/STEP)+R)
const TREES=["Maple","Cherry","Oak","Pine","Ginkgo","Jacaranda"]+Catalog.TREES
const PLANTS=["Daisy","Tulip","Lavender","Sunflower","Fern","Moss","Toadstool","Cactus","Lily","Aloe","Cosmos","Reeds","Grass"]+Catalog.PLANTS
const ANIMALS=["Koi","Goldfish","Tetra","Guppy","Rabbit","Fox","Frog","Bee","Butterfly","Snail","Turtle","Ladybird"]+Catalog.ANIMALS
const ROCKS=["Pebbles","Basalt","Jade","Sandstone","Amethyst","Aquamarine","Quartz","Cairn"]+Catalog.ROCKS
const HOMES=Architecture.BUILDINGS
const AQUATIC=Eco.FISH
const WINGS=Eco.INSECTS
const SAVE="user://jars3.json"
var lid
var glints=preload("res://glints.gd").new()

var boost=0.
var boost_slot=0
var used=false
var completed=false


var selected_view=0
var migrants=false
func flora(n):
	return Eco.SPECIES.has(n)
func duration(n):
	return Eco.duration(n)
func valid_root(n,stack):
	return Eco.root_ok(n,stack)
func evaluate_ecology(seconds:float,rate:float=1.,offline:bool=false):
	var result=Eco.step(jar,seconds,int(jar.season),weather,rate,offline)
	if result.changed:dirty=true
	if result.matured and slot==0 and not completed:
		completed=true
		gold+=5
		notify("First bloom · +5 coins · Grow light unlocked")
	return result
func fresh(s):
	var layers=[]
	layers.resize(N*N)
	layers.fill("")
	return {"layers":layers,"items":[],"health":100.,"age":0.,"wet":60.,"unlocked":s==0,"coins":0.,"stamp":Time.get_unix_time_from_system(),"springs":[],"rocks":[]}
func open_jar(s):
	seed_source=-1
	clear_build_preview()
	lift.clear()
	if jar:
		flush_sim()
		jar.stamp=Time.get_unix_time_from_system()
	slot=s
	clear_wildlife()
	jar=jars[s]
	Workshop.ensure(jar,s)
	if not jar.has("springs"):jar.springs=[]
	load_sim()
	Eco.ensure(jar)
	Climate.ensure(jar)
	inspect_data={}
	weather=Climate.weather(jar)
	previous.clear()
	redo.clear()
	clear_drops()
	mode="View"
	selected_view=0
	angle=.28
	pitch=.292
	zoom=1.
	camera()
	settle_offline(true)
	load_sim()
	if slot==0 and not completed and Workshop.maturity(jar)>0:
		completed=true
		gold+=5
	jar.stamp=Time.get_unix_time_from_system()
	rebuild(true)
	until=0
func register_visitors(j:Dictionary,report:Dictionary,offline:bool):
	for v in report.arrivals:
		record_discovery(v.name)
		var d:Dictionary=discoveries[v.name]
		d.habitat=true
		d.sightings=int(d.get("sightings",0))+1
		d.last_sighting=v.stamp
		d.sighting_jar=j.get("name","Terrarium")
		if not offline:notify(v.name+" is visiting your terrarium!")
	if j==jar and report.changed:dirty=true
func settle_offline(include_active=false):
	var now=Time.get_unix_time_from_system()
	for j in jars:
		if not j.unlocked or j.get("vacant",false):continue
		var elapsed=clampf(now-float(j.stamp),0,259200)
		if j==jar and (not include_active or elapsed<.25):continue
		if j!=jar and elapsed<2.:continue
		if not j.items.is_empty():
			var away=elapsed
			var earned=0
			var blooms=0
			var sightings=[]
			while elapsed>0.:
				var dt=minf(elapsed,1800.)
				Eco.ensure(j)
				var before=Visitors.qualified(j) if dt>=60. else {}
				var result=Eco.step(j,dt,int(j.season),Climate.weather(j),1.,true)
				blooms+=int(result.matured)
				if dt>=60. and (legacy_access or tier>=4):Climate.offline(j,dt)
				var visit=Visitors.advance(j,dt,now-elapsed+dt,true,before)
				register_visitors(j,visit,true)
				for v in visit.arrivals:sightings.append(v.name)
				var coins=Workshop.accrue(j,dt)
				earned+=coins
				gold+=coins
				if not contract.is_empty() and int(contract.jar)==jars.find(j):Commerce.advance(contract,j,dt)
				elapsed-=dt
			if (away>=60. and (earned>0 or blooms>0)) or not sightings.is_empty():
				j.return_report={"elapsed":away,"earned":earned,"blooms":blooms,"visits":sightings,"stamp":now}
		j.stamp=now
func permitted(n:String)->bool:
	return legacy_access or Workshop.required(n)<=tier
func save():
	if jar==null:return
	flush_sim()
	jar.stamp=Time.get_unix_time_from_system()
	jar.weather=weather
	var data={"version":3,"gold":gold,"slot":slot,"jars":jars,"used":used,"completed":completed,"boost":boost,"boost_slot":boost_slot,"rate":boost_rate,"migrants":migrants,"supply":supply,"opened":opened,"flow":flow,"actor_uid":actor_uid,"discoveries":discoveries,"seed_lots":seed_lots,"gene_serial":gene_serial,"tier":tier,"legacy_access":legacy_access,"stock":stock,"contract":contract,"fulfilled":fulfilled,"reputation":reputation,"archive":archive}
	var payload=JSON.stringify(data)
	if web and JavaScriptBridge.get_interface("window").writeSave(payload):return
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if f==null:return
	f.store_string(payload)
	f.close()
	if FileAccess.file_exists(SAVE):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE),ProjectSettings.globalize_path(SAVE+".bak"))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))
func sell_with_photo():
	var target=slot
	await RenderingServer.frame_post_draw
	if target!=slot:selling=false;return
	var img=get_viewport().get_texture().get_image()
	if img==null or img.is_empty():selling=false;notify("Could not photograph jar · Try again");return
	img.resize(144,256,Image.INTERPOLATE_NEAREST)
	finish_sale(Marshalls.raw_to_base64(img.save_png_to_buffer()))
func finish_sale(photo:String):
	var price=Commerce.sale_price(jar)
	if price<=0:selling=false;return
	archive.append({"name":jar.name,"price":price,"sold":Time.get_unix_time_from_system(),"photo":photo})
	var original_name=jar.name
	var old_season=jar.season
	var old_stage=jar.stage
	var rewarded=jar.get("exhibit_reward",false)
	clear_wildlife()
	clear_drops()
	jar=fresh(slot)
	Workshop.ensure(jar,slot)
	Eco.ensure(jar)
	jar.name=original_name
	jar.season=old_season
	Climate.ensure(jar)
	jar.stage=old_stage
	jar.unlocked=true
	jar.vacant=true
	jar.ever_exhibited=true
	jar.exhibit_reward=rewarded
	jars[slot]=jar
	gold+=price
	previous.clear()
	redo.clear()
	load_sim()
	rebuild(true)
	mode="View"
	view()
	selling=false
	notify("Sold terrarium · +"+str(price)+" coins")
	save()
	sync_ui()
func capture_preview():
	if not web:return
	var target_slot=slot
	await RenderingServer.frame_post_draw
	if target_slot!=slot:return
	var img=get_viewport().get_texture().get_image()
	if img==null or img.is_empty():return
	img.resize(144,256,Image.INTERPOLATE_NEAREST)
	JavaScriptBridge.get_interface("window").cachePreview(target_slot,Marshalls.raw_to_base64(img.save_png_to_buffer()))
func view():
	if mode!="View":
		pitch=.66 if selected_view!=2 else 1.19
	elif selected_view==0:pitch=.292
	elif selected_view==1:pitch=.51
	else:pitch=1.19
	camera()
func height(i):
	return sim.tops[i]*.082+.18
func camera():
	var target=Vector3(0,2.79 if pitch<.62 else 2.1,0)
	cam.position=target+Vector3(sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))*20
	cam.size=12.8/zoom
	cam.look_at(target)
	lid_target=0. if mode=="View" and pitch<.62 else 1.
func begin():
	batches=[[],[],[]]
func shape(p,size,c,k=0,rot=Vector3.ZERO):
	var b=Basis.from_euler(rot)*Basis.from_scale(size)
	batches[k].append([Transform3D(b,p),Color(c)])
func finish(parent):
	for k in 3:
		var a=batches[k]
		if a.is_empty():continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=meshes[k]
		m.instance_count=a.size()
		for i in a.size():
			m.set_instance_transform(i,a[i][0])
			m.set_instance_color(i,a[i][1])
		var instance=MultiMeshInstance3D.new()
		instance.multimesh=m
		instance.material_override=shader
		parent.add_child(instance)
func pick(a):
	return a[rng.randi_range(0,a.size()-1)]
func randf2():
	return rng.randf_range(-1,1)
func branch(a,b,w,c):
	var t=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(w,a.distance_to(b)+w*.45,w)),(a+b)/2)
	batches[0].append([t,Color(c)])
func tree(p,s,kind):
	if kind in Catalog.TREES:Models.tree(self,p,s,kind);return
	var palettes=[
		["592036","a32b32","d94923","fc7e21","ffd15b"],
		["702c54","b44167","e97890","ffb0ae","ffdfc6"],
		["133142","1e584e","358462","79b855","c8df70"],
		["192d40","235265","347170","57a98c","b1e5cb"],
		["79442d","be6827","e59525","ffd255","fff0a0"],
		["202943","363463","6a4d91","b48fdb","e8c8ff"]]
	var style=TREES.find(kind)
	var pal=palettes[style]
	var pine=kind=="Pine"
	var trunk=[Vector3.ZERO,Vector3(-.19+randf2()*.08,.66,randf2()*.09),Vector3(-.03+randf2()*.13,1.32,.05),Vector3(.28+randf2()*.1,1.94,randf2()*.1),Vector3(.23,2.83,0)]
	for j in 4:
		if pine:
			trunk[j]=Vector3.UP*j*.72
			trunk[j+1]=Vector3.UP*(j+1)*.72
		branch(p+trunk[j]*s,p+trunk[j+1]*s,(.32-j*.064)*s,"3b2331")
		branch(p+(trunk[j]+Vector3(-.07,0,.109))*s,p+(trunk[j+1]+Vector3(-.052,0,.08))*s,.075*s,"794037")
	for j in 6:
		branch(p+Vector3.UP*.32*s,p+Vector3(cos(j),0,sin(j))*.42*s,.12*s,"4b2933")
	for j in (24 if pine else 13):
		var dir=Vector3(sin(j*2.4),0,cos(j*2.4))
		var size=1.-float(j)/(28 if pine else 16)
		var center=dir*(.91 if pine else 1.03)*size+Vector3.UP*((.72+j*.102) if pine else (1.94+j*.094))
		var elbow=dir*.56*size+Vector3.UP*(center.y-.31)
		branch(p+trunk[1 if j<6 else 2]*s,p+elbow*s,.10*s,"432536")
		branch(p+elbow*s,p+center*s,.07*s,"603042")
		for k in (35 if pine else 65):
			var th=randf2()*PI
			var r=sqrt(rng.randf())
			var d=Vector3(cos(th)*r,.48*(1-r*r)+randf2()*.22,sin(th)*r)*(.38 if pine else .59)
			if pine:d.y+=.24-.36*r
			var f=rng.randf_range(.084,.225)*s
			var tone=clampi(floori(1.6+d.y*5-d.x+randf2()*1.55),0,4)
			shape(p+(center+d)*s,Vector3(f,(.045+.075*rng.randf())*s,f*.86),"e5f4ff" if int(jar.season)==3 and jar.climate.cover>.06 and tone>=3 else pal[tone],0,Vector3(.16*randf2(),.78,.18*randf2()))
func herb(p,s,kind,flowering=true):
	if kind in Catalog.PLANTS:Models.plant(self,p,s,kind,flowering);return
	var ix=PLANTS.find(kind)
	if kind=="Grass":
		for j in 15:
			var d=Vector3(randf2(),0,randf2())*.26*s
			var h=rng.randf_range(.13,.40)*s
			var lean=Vector3(randf2(),0,randf2())*.13*s
			branch(p+d,p+d+Vector3.UP*h*.5,.028*s,pick(["305b3e","487d43","6a9f4a"]))
			branch(p+d+Vector3.UP*h*.5,p+d+Vector3.UP*h+lean,.019*s,pick(["739b51","a6c45c","c8d879"]))
		return
	var col=["fff5cf","ff5262","9c75ea","ffb428","a1c553","b7dc59","dc4333","7bca86","eb8bbe","80ceb0","ee779f","87c14d"][ix]
	if kind=="Moss":
		for j in 27:
			shape(p+Vector3(randf2(),.08,randf2())*.32*s,Vector3(.19,.16,.19)*s,pick(["466c35","719536","b4cb52"]))
		return
	if kind=="Lily":
		shape(p+Vector3.UP*.02,Vector3(.59,.044,.56)*s,"387b56",2)
	if kind=="Cactus":
		for j in 3:
			var d=Vector3(j-1,0,0)*s*.155
			shape(p+d+Vector3.UP*s*.21,Vector3(.16,.42 if j!=1 else .75,.17)*s,"40966b")
			shape(p+d+Vector3.UP*s*.21+Vector3.FORWARD*s*.091,Vector3(.04,.32,.015)*s,"b8d871")
		shape(p+Vector3.UP*s*.61,Vector3(.15,.09,.15)*s,"ff7799")
		return
	for j in (10 if kind in ["Fern","Reeds","Aloe"] else 3):
		var d=Vector3(cos(j*2.4),0,sin(j*2.4))
		var h=(.27+(.18 if j==0 else .04*randf2()))*(1.62 if kind in ["Sunflower","Reeds","Lavender"] else 1.)
		if kind=="Lily":h=.10
		var end=p+(d*(.39 if kind in ["Fern","Aloe"] else .156)+Vector3.UP*h)*s
		branch(p,end,.045*s,"3b683e" if kind!="Toadstool" else "efdca4")
		if kind=="Toadstool":
			shape(end,Vector3(.3,.13,.3)*s,"9c2833",2)
			shape(end+Vector3.UP*.08*s,Vector3(.22,.09,.22)*s,col,2)
			shape(end+Vector3.UP*.13*s,Vector3(.072,.03,.078)*s,"fff5db")
			continue
		for k in 5:
			var leaf=p.lerp(end,(k+1)*.15)
			branch(leaf,leaf+(d.rotated(Vector3.UP,1.35 if k%2 else -1.35)*(.13-k*.012)+Vector3.UP*.08)*s,.057*s,pick(["468047","99c454","70a542"]))
		if kind in ["Fern","Aloe","Reeds"]:
			branch(p,end,(.092 if kind=="Aloe" else .038)*s,col)
			if kind=="Reeds":branch(end,end+Vector3.UP*.16*s,.07*s,"a75d32")
			continue
		if not flowering:continue
		if kind=="Lavender":
			for k in 6:shape(end+Vector3.UP*.046*k*s,Vector3.ONE*(.135-.013*k)*s,pick(["8063c3","bb9ded"]))
			continue
		for k in 6:
			var a=TAU*k/6
			shape(end+Vector3(cos(a),.12,sin(a))*.095*s,Vector3(.083,.122 if kind=="Tulip" else .055,.093)*s,col)
		shape(end+Vector3.UP*.046*s,Vector3(.114,.09,.114)*s,"87452a" if kind=="Sunflower" else "ffb82d")
func mineral(p,kind):
	var k=ROCKS.find(kind)
	var col=Color(Sim.COLORS[Sim.ROCK_IDS[k]])
	if k>=8:
		for j in 5:
			var w=.34 if k!=10 else .44
			var h=.34 if k not in [10,11,12] else .16 if k==10 else .61
			shape(p+Vector3(sin(2.4*j)*.19,h*.5,cos(2.4*j)*.19),Vector3(w,h*(1.-j*.11),w*.9),col.lightened(j*.05).darkened(.10),1,Vector3(.1*j,j*.86,.16))
		return
	var crystal=k in [4,5,6]
	for j in (5 if crystal or k==0 else 3):
		var d=Vector3(sin(2.4*j),0,cos(2.4*j))*min(.33,j*.15)
		var w=(.16 if crystal else .26 if k==0 else .55)*(1.-j*.13)
		var h=(.88 if crystal or k==1 else .16 if k==0 else .45)*(1.-j*.16)
		if k==7:
			h=.16
			d=Vector3(.024*j,.16*j,0)
		for l in 4:
			var a=w*(1.-l*.105 if not crystal else 1.-max(l-1,0)*.34)
			var c=col.darkened(.32-l*.12).lightened(.085*l)
			if k==2 and l>1:c=Color("93b745")
			shape(p+d+Vector3.UP*h*(.125+l*.25),Vector3(a,h*.25,a*.93),c,0,Vector3(0,j*.8,0))
func home(p,kind):
	if kind in Catalog.STRUCTURES:Models.structure(self,p,kind);return
	if kind=="Bridge" or kind=="Dock":
		var bridge=kind=="Bridge"
		for j in 17:
			var x=(j-8)*.105
			var y=.18+(.24*(1.-pow(float(j-8)/8.,2.)) if bridge else 0.)
			shape(p+Vector3(x,y,0),Vector3(.101,.075,.64),pick(["9e6542","b97e4e","d69b62","78472f"]))
			if j%4==0:
				for side in [-1,1]:
					shape(p+Vector3(x,y+.19,side*.33),Vector3(.064,.39,.061),"634033")
					shape(p+Vector3(x,y+.4,side*.33),Vector3(.085,.049,.085),"e2b276")
			if j<16 and bridge:
				var yy=.18+.24*(1.-pow(float(j-7)/8.,2.))
				for side in [-1,1]:branch(p+Vector3(x,y+.36,side*.33),p+Vector3(x+.105,yy+.36,side*.33),.048,"864e38")
		return
	if kind=="Lantern":
		shape(p+Vector3.UP*.06,Vector3(.29,.12,.28),"6a6154",2)
		shape(p+Vector3.UP*.23,Vector3(.072,.35,.072),"45343b")
		shape(p+Vector3.UP*.46,Vector3(.25,.24,.25),"ffdda0aa")
		for x in [-.13,.13]:
			for z in [-.13,.13]:shape(p+Vector3(x,.46,z),Vector3(.027,.27,.027),"593c32")
		shape(p+Vector3.UP*.32,Vector3(.31,.06,.31),"573a32")
		shape(p+Vector3.UP*.60,Vector3(.34,.075,.34),"593a30")
		shape(p+Vector3.UP*.665,Vector3(.17,.07,.17),"e4aa6a")
		return
	if kind=="Campfire":
		for j in 11:
			var a=j*TAU/11
			shape(p+Vector3(cos(a)*.26,.055,sin(a)*.26),Vector3(.145,.10,.12),pick(["887b71","625c59","aea092"]),1)
		for side in [-1,1]:branch(p+Vector3(-.19,.09,side*.16),p+Vector3(.19,.13,-side*.16),.10,"72412d")
		fires.append(p+Vector3.UP*.15)
		return
	var k=HOMES.find(kind)
	var roof=Color(["486899","b34f32","528763","944361","397880","815437","b3313b","665993"][k])
	var wall=Color(["ab5636","e6b682","ac7447","e2a778","f0dbac","855035","ffe2ab","e39a74"][k])
	var tower=k in [3,7]
	var w=.61 if tower else .85
	var h=1.81 if tower else .99
	if k==6:
		shape(p+Vector3.UP*.53,Vector3(1.14,1.05,1.14),wall,2)
		for j in 6:
			var r=1.84-.043*j*j
			shape(p+Vector3.UP*(1.+j*.124),Vector3(r,.14,r),roof.lightened(j*.045),2)
			for l in 7:
				var a=l*.897+j
				shape(p+Vector3(cos(a)*r*.49,1.04+j*.124,sin(a)*r*.49),Vector3.ONE*.116,"fff2cc")
	else:
		shape(p+Vector3.UP*h*.5,Vector3(w*2,h,1.27),"442535")
		for j in 11:
			var x=-w+(j+.5)*w*2./11.
			shape(p+Vector3(x,.08,.665),Vector3(w*.17,.115,.10),pick(["7e766f","978477","575557","ac9a83"]),1)
			shape(p+Vector3(x,.08,-.665),Vector3(w*.17,.115,.10),pick(["7e766f","978477","575557","ac9a83"]),1)
		for i in roundi(h*10):
			shape(p+Vector3.UP*(.065+.10*i),Vector3(w*2+.025,.091,1.3),wall.darkened(.12*rng.randf()))
			for side in [-1,1]:
				var x=rng.randf_range(-w+.08,w-.08)
				shape(p+Vector3(x,.065+.10*i,side*.653),Vector3(.035,.052,.009),wall.darkened(.23))
				shape(p+Vector3(x+.06,.078+.10*i,side*.653),Vector3(.12,.012,.012),wall.lightened(.21))
		for j in 10:
			var width=(1.-j*.094)*(w+.135)
			if k==4:width=w+.135-j*.038
			var y=h+j*.105
			shape(p+Vector3.UP*y,Vector3(width*2,.11,1.32),wall.darkened(j*.022))
			for side in [-1,1]:
				shape(p+Vector3(side*width,y,.0),Vector3(.23,.17,1.81),"38243a")
				for b in 10:
					var c=roof.lightened(.24*rng.randf()) if int(jar.season)!=3 or jar.climate.cover<.04 else Color("ccedff")
					shape(p+Vector3(side*width,y+.07,b*.173-.77),Vector3(.24,.101,.161),c)
				shape(p+Vector3(side*width,y+.041,.92),Vector3(.2,.125,.053),"744037")
				shape(p+Vector3(side*width,y+.09,.951),Vector3(.144,.037,.015),"e8a05d")
		shape(p+Vector3.UP*(h+1.046),Vector3(.34 if k!=4 else 1.52,.115,1.87),roof.lightened(.25))
		for side in [-1,1]:
			for face in [-1,1]:
				shape(p+Vector3(side*(w-.06),h*.5,.64*face),Vector3(.118,h,.115),"67332b")
			for z in [-.29,.29]:
				shape(p+Vector3(w*side,.55,z),Vector3(.06,.43,.33),"60302e")
				shape(p+Vector3((w+.04)*side,.55,z),Vector3(.041,.31,.22),"ffd96aaa")
		for x in [-.09,.09]:
			for y in [.26,.45]:shape(p+Vector3(x,h+y,.68),Vector3(.152,.153,.065),"ffdc76aa")
		if k==7:
			for j in 4:
				var a=j*PI*.5+.51
				branch(p+Vector3(0,h,.99),p+Vector3(cos(a),h+sin(a),.99),.126,"f3d19b")
		if k==5:
			for j in 3:shape(p+Vector3(0,.1+j*.42,.89),Vector3(1.89,.059,.36),"603332")
			for x in [-.78,.78]:shape(p+Vector3(x,.54,1.01),Vector3(.085,1.08,.085),"583238")
		var cp=p+Vector3(.41,h+.8,-.31)
		shape(cp,Vector3(.28,1.,.28),"793b37")
		for j in 4:shape(cp+Vector3.UP*(.12+j*.1),Vector3(.297,.023,.295),"b76848")
		shape(cp+Vector3.UP*.51,Vector3(.36,.12,.36),"422739")
		effects.append(cp+Vector3.UP*.57)
	shape(p+Vector3(-.23,.4,.661),Vector3(.47,.8,.135),"472337")
	for j in 4:shape(p+Vector3(-.38+j*.097,.37,.743),Vector3(.084,.7,.045),"8c412b")
	shape(p+Vector3(-.119,.38,.79),Vector3.ONE*.069,"ffd35baa")
	shape(p+Vector3(.318,.51,.654),Vector3(.503,.566,.127),"69322b")
	for x in [.216,.42]:
		for y in [.4,.617]:shape(p+Vector3(x,y,.73),Vector3(.174,.195,.052),"ffdf70aa")
	for j in 3:shape(p+Vector3(-.23,.15-j*.058,.82+j*.13),Vector3(.64,.103,.194),"ab6641")
	shape(p+Vector3(-.54,.716,.75),Vector3(.12,.155,.13),"ffcd55aa")
	for x in [.105,.53]:shape(p+Vector3(x,.51,.746),Vector3(.042,.49,.048),"442d2e")
	for y in [.25,.51,.79]:shape(p+Vector3(.318,y,.75),Vector3(.47,.039,.051),"704634")
	shape(p+Vector3(.318,.218,.78),Vector3(.59,.04,.17),"a56a3e")
func shaped_home(p:Vector3,kind:String,turn:int,health:float=100.,collapsed:bool=false):
	var starts=[batches[0].size(),batches[1].size(),batches[2].size()]
	var fx=effects.size()
	var fire_start=fires.size()
	if collapsed:
		for j in 16:
			shape(p+Vector3(randf2()*.48,.08+rng.randf()*.12,randf2()*.39),Vector3(.28,.09,.10),pick(["604138","8a5d46","766c61"]),0,Vector3(0,rng.randf()*PI,.23*randf2()))
		return
	home(p,kind)
	var scale_factor=.82 if kind in Architecture.WATER else 1. if kind in Architecture.SMALL else .80 if kind in Catalog.STRUCTURES else .68
	var basis=Basis(Vector3.UP,turn*PI*.5)*Basis(Vector3.FORWARD,(100.-health)*.0017)*Basis.from_scale(Vector3.ONE*scale_factor)
	for k in 3:
		for b in range(starts[k],batches[k].size()):
			var t:Transform3D=batches[k][b][0]
			t.origin=p+basis*(t.origin-p)
			t.basis=basis*t.basis
			batches[k][b][0]=t
	for j in range(fx,effects.size()):effects[j]=p+basis*(effects[j]-p)
	for j in range(fire_start,fires.size()):fires[j]=p+basis*(fires[j]-p)
func clear_build_preview():
	pending_build={}
	for c in building_preview.get_children():c.queue_free()
func prepare_build(i:int,kind:String,turn:int=0):
	clear_build_preview()
	var plan=Architecture.support(sim,i,kind,turn)
	var half=Architecture.size(kind)
	var busy=false
	for a in jar.items:
		if a[0] in ANIMALS:continue
		if pos(i).distance_to(pos(int(a[1])))<.12*maxi(half.x,half.y)*.84:
			busy=true;break
	if busy:plan.ok=false;plan.reason="Clear the footprint of plants and structures"
	pending_build={"kind":kind,"cell":i,"turn":turn,"plan":plan}
	var p=pos(i)+Vector3.UP*(.18+float(plan.height)*.082+1.1)
	var old_effects=effects.duplicate()
	var old_fires=fires.duplicate()
	begin()
	shaped_home(p,kind,turn)
	finish(building_preview)
	effects=old_effects
	fires=old_fires
	notify(plan.reason if not plan.ok else "Foundation ready · Lower the miniature")
func lower_build():
	if pending_build.is_empty():return
	var b=pending_build.duplicate(true)
	var n:String=b.kind
	var plan=Architecture.support(sim,int(b.cell),n,int(b.turn))
	if not plan.ok or not b.plan.ok:
		notify(plan.reason if not plan.ok else b.plan.reason)
		return
	if int(stock.get(n,0))<=0:notify("Out of stock · Visit the shop");return
	remember()
	stock[n]=int(stock[n])-1
	var a=[n,int(b.cell),1.,{"structure":{"turn":int(b.turn),"health":100.,"base":plan.height,"reason":"","collapsed":false}}]
	jar.items.append(a)
	lift[int(b.cell)]=time
	clear_build_preview()
	dirty=true
	notify(n+" lowered onto its foundation")
func creature(kind):
	if kind in Catalog.ANIMALS:Models.animal(self,kind);return
	var k=ANIMALS.find(kind)
	var c=Color(["fff5db","ff9729","43bdea","ea7992","fff4d3","b97738","7ebb48","f4c443","fa8b33","a76439","a6bb48","cb5434"][k])
	if k<4:
		var mark=Color(["de492e","f6d66d","223f75","9e3b63"][k])
		shape(Vector3(.015,0,0),Vector3(.37,.14,.15),c,1)
		shape(Vector3(.115,0,0),Vector3(.21,.13,.14),c,1)
		shape(Vector3(-.13,0,0),Vector3(.19,.097,.102),c.darkened(.06),1)
		for i in (3 if k==0 else 2):
			var x=rng.randf_range(-.125,.105)
			var z=rng.randf_range(-.039,.039)
			shape(Vector3(x,.056,z),Vector3(rng.randf_range(.064,.106),.037,.088),mark,1,Vector3(0,rng.randf(),0))
			if k==0 and i==1:shape(Vector3(x-.035,.038,z-.035),Vector3(.067,.061,.053),"322e3c",1)
		shape(Vector3(-.04,.081,0),Vector3(.13,.069,.022),c.lightened(.18),1,Vector3(0,0,-.25))
		for side in [-1,1]:
			shape(Vector3(.025,-.028,.096*side),Vector3(.13,.019,.11),c.lightened(.16),1,Vector3(side*.18,side*.42,0))
			shape(Vector3(.168,.025,.064*side),Vector3.ONE*.036,"171928",1)
			shape(Vector3(.174,.034,.077*side),Vector3.ONE*.012,"fff8de")
		shape(Vector3(.219,-.025,0),Vector3(.019,.019,.048),c.darkened(.25),1)
		return
	if k in [7,8,11]:
		shape(Vector3.ZERO,Vector3(.20,.10,.11),"332131",1)
		shape(Vector3(.10,0,0),Vector3(.09,.088,.09),c,1)
		for side in [-1,1]:
			shape(Vector3(.13,.025,side*.039),Vector3.ONE*.025,"201d29",1)
			branch(Vector3(.12,.02,side*.03),Vector3(.18,.074,side*.065),.013,"332131")
		return
	shape(Vector3(0,.146,0),Vector3(.405,.237,.278),c)
	shape(Vector3(.165,.247,0),Vector3(.232,.213,.26),c)
	for side in [-1,1]:
		shape(Vector3(.212,.27,side*.138),Vector3.ONE*.048,"162036")
		for x in [-.116,.125]:shape(Vector3(x,.054,.105*side),Vector3(.13,.093,.078),c.darkened(.17))
		if k in [4,5]:
			var h=.247 if k==4 else .117
			shape(Vector3(.127,.32+h*.5,.082*side),Vector3(.079,h,.079),c,0,Vector3(0,0,.23))
			shape(Vector3(.171,.32+h*.46,.082*side),Vector3(.031,h*.72,.043),"e88c74")
		if k==6:shape(Vector3(.166,.338,side*.108),Vector3(.112,.088,.083),"c7de55")
	if k==10:
		shape(Vector3(-.066,.246,0),Vector3(.35,.178,.334),"4c693b")
		shape(Vector3(-.066,.34,0),Vector3(.236,.07,.238),"829342")
	if k==9:
		shape(Vector3(-.026,.273,0),Vector3(.29,.27,.312),"80432d")
		shape(Vector3(-.026,.28,0),Vector3(.164,.145,.33),"d99245")
	shape(Vector3(-.23,.192,0),Vector3(.164,.127,.121),c.lightened(.24))
	shape(Vector3(.286,.214,0),Vector3(.05,.042,.066),"fd957a")
func vessel():
	glass(3.025,3.05,5.8,"90dfff10")
	glass(3.054,5.95,.125,"a2eded61")
	glass(3.045,.2,.113,"cfffff59")
	lid=Node3D.new()
	world.add_child(lid)
	var model=MeshInstance3D.new()
	var cylinder=CylinderMesh.new()
	cylinder.top_radius=3.01
	cylinder.bottom_radius=3.01
	cylinder.height=.23
	cylinder.radial_segments=96
	model.mesh=cylinder
	model.position.y=6.11
	var material=ShaderMaterial.new()
	material.shader=preload("res://lid.gdshader")
	model.material_override=material
	lid.add_child(model)
	begin()
	for band in [[5.99,.036,"cdae77"],[6.025,.025,"9b6846"],[6.211,.023,"d3a475"]]:
		shape(Vector3.UP*band[0],Vector3(6.054,band[1],6.054),band[2],2)
	finish(lid)
	lid.visible=true
	lid.position=cam.global_basis.x*6.35*lid_pos+Vector3.DOWN*5.92*lid_pos
func glass(radius,y,h,c,inner=0.):
	var m=CylinderMesh.new()
	m.radial_segments=96
	m.height=h
	m.top_radius=radius
	m.bottom_radius=radius if inner==0 else inner
	m.cap_top=false
	m.cap_bottom=false
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(c)
	var obj=MeshInstance3D.new()
	obj.mesh=m
	obj.material_override=mat
	obj.position.y=y
	world.add_child(obj)
func rebuild(full=false):
	if full:
		for child in world.get_children():child.queue_free()
		begin()
		shape(Vector3(0,.01,0),Vector3(6.15,.19,6.15),"37212b",2)
		shape(Vector3(0,.105,0),Vector3(6.02,.06,6.02),"dfa25e",2)
		shape(Vector3(0,.15,0),Vector3(5.95,.07,5.95),"583934",2)
		finish(world)
		vessel()
	for child in objects.get_children():child.queue_free()
	effects.clear()
	fires.clear()
	begin()
	for item in jar.items:
		var i=int(item[1])
		rng.seed=i*357+7
		var p=pos(i)+Vector3.UP*height(i)
		var name_id=item[0]
		var growth=item[2]
		var s=(.25+.75*growth)*float(Genome.get_gene(item).size)
		var starts=[batches[0].size(),batches[1].size(),batches[2].size()]
		if Eco.living(name_id) and item.size()<4:Eco.ensure(jar)
		var hp=float(item[3].health) if Eco.living(name_id) else 100.
		if name_id in ANIMALS:
			if hp>0:record_discovery(name_id)
			continue
		if flora(name_id) and growth>=1. and hp>0:
			record_discovery(name_id)
			record_variant(item)
		if name_id in ROCKS:mineral(p,name_id)
		elif name_id in HOMES:
			Architecture.ensure(item,sim)
			var st:Dictionary=item[3].structure
			p=pos(i)+Vector3.UP*(.18+int(st.base)*.082)
			if lift.has(i):p.y+=maxf(0.,1.1-(time-float(lift[i]))*.8)
			shaped_home(p,name_id,int(st.turn),float(st.health),bool(st.collapsed))
			if not st.collapsed and name_id in Architecture.WATER and not lift.has(i):
				var half=Architecture.size(name_id)
				for dx in [-half.x+1,half.x-1]:
					for dz in [-half.y,half.y]:
						var off=Vector2(dx,dz).rotated(int(st.turn)*PI*.5)*.12
						var q=pos(i)+Vector3(off.x,0,off.y)
						var col=index(q)
						if not neighbours.has(col):continue
						var solid=sim.tops[col]
						while solid>0 and sim.grid[col+(solid-1)*Sim.PLANE]==Sim.WATER:solid-=1
						var base=.18+solid*.082
						if p.y+.17>base:branch(Vector3(q.x,base,q.z),Vector3(q.x,p.y+.17,q.z),.07,"704832")
		elif flora(name_id):
			var phase=Eco.stage(item)
			if hp<=0:
				branch(p,p+Vector3(.07,.19,0),.036,"796048")
				shape(p+Vector3(.09,.12,0),Vector3(.12,.038,.075),"88704d",0,Vector3(0,0,-.65))
			elif phase in ["Seed","Germinating"]:
				shape(p+Vector3.UP*.025,Vector3(.075,.043,.052),"b99061",1)
				if phase=="Germinating":
					branch(p+Vector3.UP*.025,p+Vector3(.045,.095,0),.027,"d9cda3")
			elif phase=="Seedling" and name_id not in ["Moss","Grass","Toadstool"]:
				var h=.10+growth*.75
				branch(p,p+Vector3.UP*h,.031,"659943")
				for side in [-1,1]:
					shape(p+Vector3(side*.063,h,0),Vector3(.126,.048,.091),"bade61" if side==1 else "65a343",0,Vector3(0,0,side*.48))
			elif name_id in TREES:tree(p,s,name_id)
			else:herb(p,s,name_id,growth>=.74)
			if growth>=.25 and hp>0:tint_batch(starts,item)
			# Discolour stems/foliage progressively. Seed and root growth retain their geometry.
			if hp<88 and hp>0:
				for k in 3:
					for b in range(starts[k],batches[k].size()):
						batches[k][b][1]=batches[k][b][1].lerp(Color("978047"),(88.-hp)/105.)

	finish(objects)
	sync_wildlife()
	dirty=false
func notify(msg):
	status=msg
	until=time+4
func sync_ui():
	if not web:return
	Eco.ensure(jar)
	var progress=""
	var plant=false
	for a in jar.items:
		if flora(a[0]):
			plant=true
			if a[2]<1 and a[3].health>0:
				progress=a[0]+" · "+Eco.stage(a)+" · "+str(floori(a[2]*100))+"%"
				break
	if plant and progress.is_empty():progress="Inspect plants for health"
	var tutorial=slot==0 and not jar.exhibited and not legacy_access
	var step=0 if sim.count[2]<50 else 1 if sim.count[3]+sim.count[6]<80 else 2
	if plant:step=3
	if time-goal_clock>.6 or goal_cache.is_empty():
		goal_cache=Workshop.goals(jar,slot)
		goal_clock=time
	var goals=goal_cache
	var info=[slot,gold,roundi(jar.health),roundi(jar.wet),mode,status if time<until else "",ambient,jars.map(func(j):return [j.unlocked,j.items.size(),int(j.health),j.name,j.exhibited,Workshop.hourly(j),int(j.stage),bool(j.get("vacant",false)),bool(j.get("ever_exhibited",j.exhibited))]),weather,progress,tutorial,step,used,ceili(boost),completed,selected_view,supply,MATERIAL_TO_ID.get(mode,0),opened.has(mode),flow,sim.units(),sim.active.size(),sim.time_us,terrain.build_us,Engine.get_frames_per_second(),jar.springs.size(),jar.env,inspect_data,flora(mode),seed_open.has(mode),Eco.SPECIES,discoveries,tier,legacy_access,goals,jar.name,jar.exhibited,Workshop.COSTS,Workshop.hourly(jar),stock,Commerce.CONTRACTS,contract,fulfilled,reputation,archive.size(),Commerce.sale_price(jar),bool(jar.get("vacant",false)),pricebook,pending_build,jar.climate,Climate.NAMES,{"Trees":TREES,"Plants":PLANTS,"Animals":ANIMALS,"Stones":ROCKS,"Homes":HOMES.filter(func(n):return n not in Catalog.DECOR),"Decor":Catalog.DECOR},Catalog.ALL,catalog_tiers,seed_info(),Visitors.report(jar,Time.get_unix_time_from_system()),jar.get("return_report",{})]
	JavaScriptBridge.get_interface("window").hud(JSON.stringify(info))
func command(args):
	var cmd=str(args[0])
	pressed=false
	until=0
	goal_clock=-100.
	inspect_data={}
	if selling:return
	if cmd not in ["Rotate build","Lower build","Cancel build"] and not pending_build.is_empty():clear_build_preview()
	if cmd.begins_with("jar"):
		var s=int(cmd.substr(3))
		if s<0 or s>=jars.size():return
		if jars[s].get("vacant",false):
			var replacement=maxi(5,Workshop.COSTS[mini(int(jars[s].stage),4)])
			if gold<replacement:
				notify("Need "+str(replacement)+" coins for a replacement jar")
				sync_ui()
				return
			gold-=replacement
			jars[s].vacant=false
			jars[s].unlocked=true
			notify("Replacement container purchased")
		elif not jars[s].unlocked:
			var price=Workshop.COSTS[mini(s,4)]
			if not legacy_access and (s==0 or not bool(jars[s-1].get("ever_exhibited",jars[s-1].exhibited))):
				notify("Complete the previous terrarium first")
				sync_ui()
				return
			if gold<price:
				notify("Need "+str(price)+" coins for the next jar")
				sync_ui()
				return
			gold-=price
			jars[s].unlocked=true
			tier=maxi(tier,int(jars[s].stage))
			Commerce.grant(stock,tier)
		open_jar(s)
	elif cmd in ["Climate profile","Climate heat","Climate humidity","Climate cycle","Climate weather"]:
		if not legacy_access and tier<4:notify("Unlock the winter garden to install incubators")
		else:
			Climate.ensure(jar)
			match cmd:
				"Climate profile":Climate.set_profile(jar,int(args[1]))
				"Climate heat":jar.climate.target=clampf(float(jar.climate.target)+float(args[1]),-6.,35.)
				"Climate humidity":jar.climate.humidity=clampf(float(jar.climate.humidity)+float(args[1]),20.,95.)
				"Climate cycle":jar.climate.cycle=int(args[1])
				"Climate weather":
					var value=int(args[1])
					jar.climate.automatic=value==3
					if value<3:jar.climate.weather=value
			weather=Climate.weather(jar)
			dirty=true
			notify("Incubator environment updated")
	elif cmd=="Rotate build":
		if not pending_build.is_empty():prepare_build(int(pending_build.cell),str(pending_build.kind),(int(pending_build.turn)+1)%4)
	elif cmd=="Lower build":lower_build()
	elif cmd=="Cancel build":clear_build_preview()
	elif cmd=="Buy item":
		var n=str(args[1]) if args.size()>1 else ""
		if not Commerce.stock_item(n) or not permitted(n):notify("Not available yet")
		elif gold<Commerce.prices(n):notify("Not enough coins")
		else:
			gold-=Commerce.prices(n)
			previous.clear()
			redo.clear()
			stock[n]=int(stock.get(n,0))+1
			notify("Purchased "+n)
	elif cmd=="Accept":
		var c=Commerce.commission(str(args[1]) if args.size()>1 else "")
		if c.is_empty() or c.id in fulfilled or (int(c.tier)>tier and not legacy_access):notify("Commission unavailable")
		elif not contract.is_empty():notify("Finish your active commission")
		elif not jar.exhibited:notify("Exhibit this jar before accepting")
		else:
			contract={"id":c.id,"jar":slot,"held":0.}
			notify("Commission accepted · "+c.customer)
	elif cmd=="Cancel commission":
		contract={}
		notify("Commission withdrawn")
	elif cmd=="Claim commission":
		if not contract.is_empty():
			var c=Commerce.commission(contract.id)
			if not c.is_empty() and contract.held>=c.seconds and Commerce.eligible(jars[int(contract.jar)],c):
				gold+=int(c.reward)
				reputation+=int(c.rep)
				fulfilled.append(c.id)
				contract={}
				notify("Commission delivered · +"+str(c.reward)+" coins")
			else:notify("Commission requirements not met")
	elif cmd=="Archive":
		if web:JavaScriptBridge.get_interface("window").receiveArchive(JSON.stringify(archive))
	elif cmd=="Sell":
		if Commerce.sale_price(jar)<=0:notify("Exhibit a healthy mature terrarium first")
		elif not contract.is_empty() and int(contract.jar)==slot:notify("Finish or withdraw the commission first")
		elif archive.size()>=30:notify("Archive full · Export your save before future sales")
		else:
			selling=true
			if web:call_deferred("sell_with_photo")
			else:finish_sale("")
	elif cmd=="Expand":
		if jars.size()>=12:notify("Workshop at current maximum size")
		elif not jars[4].get("ever_exhibited",jars[4].exhibited):notify("Exhibit the winter garden first")
		elif gold<50:notify("Shelf expansion costs 50 coins")
		else:
			gold-=50
			var limit=8 if jars.size()<8 else 12
			while jars.size()<limit:
				var j=fresh(jars.size())
				Workshop.ensure(j,jars.size())
				jars.append(j)
			notify("Workshop shelf expanded")
	elif cmd=="Name":
		var label=str(args[1]).strip_edges().left(28) if args.size()>1 else ""
		if not label.is_empty():jar.name=label
	elif cmd=="Exhibit":
		var goals=Workshop.goals(jar,slot)
		if jar.exhibited:notify("Already on your windowsill")
		elif goals.ready or (legacy_access and Workshop.maturity(jar)>0 and jar.health>=80.):
			jar.exhibited=true
			jar.ever_exhibited=true
			if not jar.get("exhibit_reward",false):
				gold+=5+int(jar.stage)*10
				jar.exhibit_reward=true
				notify("Placed on windowsill · +"+str(5+int(jar.stage)*10)+" coins")
			else:notify("Placed on windowsill")
			mode="View"
			view()
			if web:call_deferred("capture_preview")
		else:notify("To exhibit: "+goals.next)
	elif cmd=="Watch":
		ambient=!ambient
		mode="View"
		selected_view=0
		view()
	elif cmd=="Camera":
		selected_view=(selected_view+1)%3
		mode="View"
		angle=.28
		view()
	elif cmd=="Bed":
		mode="Soil"
		view()
	elif cmd=="Seed source":
		if flora(mode):
			var data=seed_info()
			var count=int(data.get("count",0))
			seed_source+=1
			if seed_source>=count:seed_source=-1
			seed_info()
	elif cmd=="Open":
		if flora(mode):
			seed_open[mode]=true
			notify("Seeds ready · Tap suitable ground")
		elif mode in MATERIAL_TO_ID:
			opened[mode]=true
			notify("Ready · Hold over the jar to pour")
	elif cmd.begins_with("Flow"):
		flow=clampi(int(cmd.right(1)),1,3)
	elif cmd.begins_with("Zoom"):
		zoom=clampf(zoom+float(cmd.substr(4)),.85,1.8)
		camera()
	elif cmd=="Reset camera":
		zoom=1.
		angle=.28
		pitch=.292
		mode="View"
		camera()
	elif cmd=="Refill":
		var m=MATERIAL_TO_ID.get(mode,0)
		if m>0:
			if gold>=1:
				gold-=1
				supply[m]+=6000
				previous.clear()
				redo.clear()
				notify("Refilled · 6000 grains")
			else:notify("Refill costs 1 coin")
	elif cmd=="Redo":
		if redo.size():
			previous.append(snapshot())
			restore(redo.pop_back())
	elif cmd=="Boost":
		if not jar.items.any(func(a):return flora(a[0]) and a[2]<1):
			notify("Plant something first")
		elif boost>0:notify("Growth boost is active")
		elif slot==0 and not used and not completed:
			used=true
			boost_slot=slot
			boost_rate=240
			boost=25
			notify("Nature’s Touch · 240× growth for 25 seconds")
		elif not completed:notify("Finish your first bloom to unlock Grow light")
		elif gold>=3:
			gold-=3
			boost_slot=slot
			boost_rate=5
			boost=60
			notify("Grow light  ·  5× growth for one minute")
		else:notify("Grow light costs 3 coins")
	elif cmd=="Undo":
		clear_drops()
		if previous.size():
			redo.append(snapshot())
			restore(previous.pop_back())
	elif cmd=="Clear":
		if jar.get("vacant",false):return
		remember()
		clear_drops()
		for m in range(1,mini(supply.size(),sim.count.size())):supply[m]+=sim.count[m]
		clear_wildlife()
		var old_name=jar.name
		var rewarded=jar.get("exhibit_reward",false)
		var ever=jar.get("ever_exhibited",false)
		var old_season=jar.season
		jar=fresh(slot)
		Workshop.ensure(jar,slot)
		jar.unlocked=true
		jar.name=old_name
		jar.season=old_season
		Climate.ensure(jar)
		jar.exhibit_reward=rewarded
		jar.ever_exhibited=ever
		Eco.ensure(jar)
		inspect_data={}
		jars[slot]=jar
		load_sim()
		rebuild(true)
		mode="View"
		view()
	elif cmd=="Light":
		jar.env.light=90. if jar.env.light<65. else 25. if jar.env.light>75. else 70.
		notify("Light set to "+str(int(jar.env.light))+"%")
	elif cmd=="Mist":
		jar.wet=min(100.,jar.wet+12)
		jar.misted=true
		notify("Misted the soil")
	elif cmd=="Sky":
		if tier<4 and not legacy_access:notify("Seasonal weather unlocks with the winter garden")
		else:
			jar.climate.automatic=false
			jar.climate.weather=(weather+1)%3
			weather=Climate.weather(jar)
	elif cmd=="View" or cmd in MATERIAL_TO_ID or cmd in TOOLS or cmd in ROCKS or cmd in HOMES or cmd in ANIMALS or flora(cmd) or cmd in ["Inspect","Prune","Feed","Harvest","Select breeder"]:
		if jar.get("vacant",false) and cmd!="View":notify("Buy a replacement jar from the shelf")
		elif permitted(cmd):
			if mode!=cmd:seed_source=-1
			mode=cmd;view()
		else:notify("Unlock another terrarium to use "+cmd)
	save()
	sync_ui()
func seed_info()->Dictionary:
	if not flora(mode):return {}
	var lots:Array=seed_lots.get(mode,[])
	var plain=maxi(0,int(stock.get(mode,0))-lots.size())
	if seed_source>=lots.size() or (seed_source<0 and plain==0 and not lots.is_empty()):seed_source=0 if not lots.is_empty() else -1
	var gene=Genome.normalized(lots[seed_source]) if seed_source>=0 and seed_source<lots.size() else Genome.base()
	return {"count":lots.size(),"ordinary":plain,"source":seed_source,"label":Genome.label(mode,gene),"generation":gene.generation,"rarity":Genome.rarity(gene)}
func choose_seed()->Dictionary:
	var d=seed_info()
	var gene=Genome.base()
	gene_serial+=1
	if d.get("source",-1)>=0:
		gene=Genome.normalized(seed_lots[mode].pop_at(seed_source))
		seed_source=-1
	else:gene=Genome.founder(hash([gene_serial,mode,slot]),tier>=2 or legacy_access)
	return gene
func harvest_genes(a:Array):
	gene_serial+=1
	var other=a
	var parent=Genome.get_gene(a)
	var pool=jar.items.filter(func(b):return b!=a and b[0]==a[0] and b[2]>=1. and b[3].health>=85.)
	if not pool.is_empty():other=pool[gene_serial%pool.size()]
	var child=Genome.cross(parent,Genome.get_gene(other),hash([gene_serial,a[0],int(jar.age)]))
	if not seed_lots.has(a[0]):seed_lots[a[0]]=[]
	seed_lots[a[0]].append(child)
	stock[a[0]]=int(stock.get(a[0],0))+1
	return child
func record_variant(a:Array):
	var gene=Genome.get_gene(a)
	if gene.variant==0:return
	var label=Genome.label(a[0],gene)
	if not discoveries.has(label):
		discoveries[label]={"found":Time.get_unix_time_from_system(),"kind":"Wildlife" if a[0] in ANIMALS else "Plants","species":a[0],"rarity":Genome.rarity(gene),"gene":gene}
		notify("Discovered "+label+" · "+Genome.rarity(gene))
func tint_batch(starts:Array,item:Array):
	var gene=Genome.get_gene(item)
	if gene.variant==0:return
	for k in 3:
		for b in range(starts[k],batches[k].size()):
			batches[k][b][1]=Genome.tint(batches[k][b][1],gene,item[0] in ANIMALS,item[0] in TREES or item[0] in ["Moss","Fern","Grass","Clover","Bamboo","Bracken","Fescue","Succulent","Cactus","Aloe","Heather","Reeds"])
func snapshot():
	flush_sim()
	return [jar.duplicate(true),supply.duplicate(),stock.duplicate(true),seed_lots.duplicate(true)]
func restore(state):
	clear_wildlife()
	var rewarded=jar.get("exhibit_reward",false)
	var named=jar.name
	var exhibited=jar.exhibited
	var ever=jar.get("ever_exhibited",false)
	var credit=jar.credit
	jar=state[0]
	jar.exhibit_reward=rewarded
	jar.name=named
	jar.exhibited=exhibited
	jar.ever_exhibited=ever
	jar.credit=credit
	Eco.ensure(jar)
	Climate.ensure(jar)
	inspect_data={}
	supply=state[1]
	if state.size()>2:stock=state[2]
	if state.size()>3:seed_lots=state[3]
	seed_source=-1
	jars[slot]=jar
	load_sim()
	rebuild(true)
func remember():
	previous.append(snapshot())
	redo.clear()
	# Bounded across sessions to prevent a memory spike on mobile.
	if previous.size()>48:previous.pop_front()
func clear_drops():
	for d in drops.get_children():d.queue_free()
	falling.clear()
func target_at(screen):
	var origin=cam.project_ray_origin(screen)
	var dir=cam.project_ray_normal(screen)
	var p=origin+dir*((.18-origin.y)/dir.y)
	for k in 215:
		var q=p-dir*(10.7-.05*k)
		var i=index(q)
		if q.length_squared()-q.y*q.y<8.45 and neighbours.has(i):
			var support=0
			while support<sim.tops[i] and sim.grid[i+support*Sim.PLANE]!=0:support+=1
			if q.y<=.18+support*.082+.026:return i
	return -1
func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom=clampf(zoom+(.11 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.11),.85,1.8)
		camera()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pressed=event.pressed
		point=event.position
		if pressed and ambient:
			ambient=false
			pressed=false
			sync_ui()
		elif pressed and mode!="View":
			if mode!="Inspect" and mode not in HOMES:remember()
			apply_tool()
		elif not pressed:save()
	if event is InputEventMouseMotion and pressed:
		if mode=="View":
			angle-=(event.position.x-point.x)*.012
			pitch=clamp(pitch+(event.position.y-point.y)*.008,.12,1.36)
			camera()
		point=event.position
	if event is InputEventKey and event.pressed and not web:
		var keys=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_SPACE,KEY_M,KEY_Z]
		if event.keycode in keys:command([["View","Sand","Soil","Water","Pebbles","Daisy","Maple","Cabin","Koi","Dig","Watch","Mist","Undo"][keys.find(event.keycode)]])
func apply_tool():
	goal_clock=-100.
	last=time
	if jar.get("vacant",false):
		notify("Purchase a replacement container first")
		return
	if not permitted(mode):
		notify("Unlock another terrarium first")
		return
	var i=target_at(point)
	if i<0:
		notify("Aim at the ground inside the jar")
		return
	flush_sim()
	var stack=jar.layers[i]
	last_hit=i
	if mode in ["Inspect","Prune","Feed","Harvest","Select breeder"]:
		if mode=="Feed" and Wild.water_at(sim,i)>=0:
			food_points.append({"cell":Wild.water_at(sim,i),"time":time+40.})
			notify("Food dropped · Watch fish approach")
			return
		var closest=-1
		var dist=10.
		for a in jar.items.size():
			if not Eco.living(jar.items[a][0]) and not (mode=="Inspect" and jar.items[a][0] in HOMES):continue
			var d=pos(i).distance_to(pos(int(jar.items[a][1])))
			if d<dist:dist=d;closest=a
		if closest<0 or dist>.58:
			var h=Eco.habitat(i,jar.layers,jar.wet)
			inspect_data={"name":"Substrate","moisture":h.moisture,"fertility":h.fertility,"drainage":h.drainage,"depth":h.depth}
			if mode!="Inspect":notify("Aim near a living miniature")
		else:
			var a=jar.items[closest]
			var h=Eco.habitat(int(a[1]),jar.layers,jar.wet)
			if a[0] in HOMES:
				Architecture.ensure(a,sim)
				var st=a[3].structure
				inspect_data={"name":a[0],"health":st.health,"stage":"Collapsed" if st.collapsed else "Supported" if st.reason=="" else "Unstable","issue":st.reason,"moisture":h.moisture,"fertility":h.fertility,"drainage":h.drainage}
			elif mode=="Harvest":
				if not flora(a[0]) or a[2]<1. or a[3].health<85.:notify("Harvest a healthy mature plant")
				elif float(jar.age)-float(a[3].get("last_harvest",-86400.))<3600.:notify("Seeds regrow over an hour")
				else:
					a[3].last_harvest=jar.age
					var child=harvest_genes(a)
					notify("Collected "+Genome.label(a[0],child)+" seed · Generation "+str(child.generation))
			elif mode=="Select breeder":
				if a[0] not in AQUATIC:notify("Select a fish")
				else:
					a[3].breeding=not a[3].get("breeding",false)
					notify(Genome.label(a[0],Genome.get_gene(a))+(" selected for breeding" if a[3].breeding else " released from selection"))
			elif mode=="Prune":
				if not flora(a[0]):notify("Only plants can be pruned")
				elif a[3].health<=0:
					jar.items.remove_at(closest)
					notify("Dead plant removed")
					dirty=true
				elif a[2]>.12 and a[3].health<95:
					a[2]*=.92
					a[3].health=minf(100.,a[3].health+8.)
					dirty=true
					notify("Pruned damaged growth · Check substrate and moisture")
				else:notify("Pruning not needed")
			elif mode=="Feed":
				if flora(a[0]):notify("Plants need fertile substrate")
				elif a[0] in AQUATIC:
					var cell=Wild.water_at(sim,i)
					if cell>=0:
						food_points.append({"cell":cell,"time":time+40.})
						notify("Food dropped · Watch fish approach")
					else:notify("Drop food into the pond")
				else:a[3].hunger=minf(100.,a[3].hunger+30.);notify("Fed "+a[0])
			else:
				inspect_data={"name":a[0],"stage":Eco.stage(a),"health":a[3].health,"moisture":h.moisture,"fertility":h.fertility,"drainage":h.drainage,"roots":a[3].roots.size(),"root_cells":a[3].roots,"issue":a[3].issue,"age":a[3].age,"hunger":a[3].hunger,"duration":duration(a[0]) if flora(a[0]) else 0,"growth":a[2],"depth":h.depth,"gene":Genome.get_gene(a),"variant":Genome.label(a[0],Genome.get_gene(a)),"rarity":Genome.rarity(Genome.get_gene(a)),"breeding":a[3].get("breeding",false)}
		sync_ui()
		return
	if mode in MATERIAL_TO_ID:
		if not opened.has(mode):
			notify("Open the package first")
			return
		var m=MATERIAL_TO_ID[mode]
		var amount=mini(int(supply[m]),[0,18,54,108][flow])
		if amount<=0:
			notify("Package empty · Refill in the tools")
			return
		var added=sim.batch(i,m,[0,2,3,5][flow],amount,mini(60,max(42,sim.tops[i]+12)))
		supply[m]-=added
		if web and added>0:JavaScriptBridge.get_interface("window").pourSound(m)
		return
	if mode=="Spring":
		if not jar.springs.has(i):jar.springs.append(i)
		else:jar.springs.erase(i)
		notify("Recirculating spring placed" if jar.springs.has(i) else "Spring removed")
		return
	if mode in TOOLS:
		var radius=1 if mode=="Spoon" else 4
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				if x*x+z*z>radius*radius:continue
				var j=i+x+z*N
				if not neighbours.has(j) or pos(i).distance_to(pos(j))>STEP*radius+.001:continue
				var m=sim.surface(j)
				if m==0:continue
				if mode=="Drain" and m!=Sim.WATER:continue
				if mode in ["Dig","Spoon","Drain"]:
					if m in Sim.ROCK_IDS:
						if mode=="Dig":sim.remove_rock(j)
						continue
					if sim.dig(j) and m<supply.size():supply[m]+=1
					if mode=="Dig":jar.items=jar.items.filter(func(a):return int(a[1])!=j)
				elif mode=="Rake" and m<10:
					for k in sim.horizontal(j):
						if sim.tops[k]+1<sim.tops[j] and sim.add(k,sim.tops[k],m):
							sim.dig(j)
							break
				elif mode=="Tamper" and m in [1,3,6,7,8]:
					var top=sim.tops[j]-1
					for h in top:
						if sim.grid[j+h*Sim.PLANE]==0:
							sim.swap(j+top*Sim.PLANE,j+h*Sim.PLANE)
							break
		dirty=true
		return
	if Commerce.stock_item(mode) and int(stock.get(mode,0))<=0:
		notify("Out of stock · Visit the shop")
		return
	if mode in ROCKS:
		var placed=sim.rock(i,ROCKS.find(mode))
		if not placed:
			var candidates=Eco.nearby(i,3)
			candidates.sort_custom(func(a,b):return pos(a).distance_to(pos(i))<pos(b).distance_to(pos(i)))
			for p in candidates:
				if p!=i and neighbours.has(p) and sim.rock(p,ROCKS.find(mode)):placed=true;break
		if placed:
			stock[mode]=int(stock[mode])-1
			notify(mode+" dropped")
		else:notify("Choose more open space")
		return
	if jar.items.size()>=72:
		notify("Jar full · Dig to remove an object")
		return
	if mode in HOMES:
		prepare_build(i,mode)
		sync_ui()
		return
	if mode in AQUATIC and Wild.water_at(sim,i)<0:
		notify("Fish need at least three layers of water")
		return
	if flora(mode) and not seed_open.has(mode):
		notify("Open the seed packet first")
		return
	if flora(mode) and not valid_root(mode,stack):
		var best=-1
		var best_dist=99.
		for p in Eco.nearby(i,4):
			if not neighbours.has(p) or not valid_root(mode,jar.layers[p]) or jar.items.any(func(a):return int(a[1])==p):continue
			var d=pos(i).distance_to(pos(p))
			if d<best_dist:best=p;best_dist=d
		if best<0:
			notify("Choose water for lilies" if mode=="Lily" else "Plant in sand" if mode in ["Aloe","Cactus"] else "Plant in at least two layers of soil")
			return
		i=best
		stack=jar.layers[i]
	if (mode in HOMES or (mode in ANIMALS and mode not in AQUATIC)) and (stack.is_empty() or stack.ends_with("w")):
		notify("Choose dry land")
		return
	if (mode in HOMES or mode in TREES) and (pos(i).length()>1.83 or height(i)>2.31):
		notify("Choose lower ground near the centre")
		return
	if jar.items.any(func(a):return int(a[1])==i):
		notify("Already occupied  ·  Pick another spot")
		return
	jar.items.append([mode,i,0. if flora(mode) else 1.])
	Eco.ensure(jar)
	if flora(mode):jar.items[-1][3].gene=choose_seed()
	elif mode in ANIMALS:
		gene_serial+=1
		jar.items[-1][3].gene=Genome.founder(hash([gene_serial,mode,slot]),tier>=2 or legacy_access)
		record_discovery(mode)
		record_variant(jar.items[-1])
	if Commerce.stock_item(mode):stock[mode]=int(stock[mode])-1
	if jar.health<=0:jar.health=35.
	dirty=true
	if slot==0 and not completed and flora(mode):
		mode="View"
		view()
		pressed=false
	sync_ui()
func circulate():
	# Recirculate an actual water cell from the lowest reservoir to each spring.
	for source in jar.springs:
		var best=-1
		var lowest=Sim.H
		for p in cells:
			if sim.surface(p)==Sim.WATER and sim.tops[p]<lowest and p!=int(source):
				best=p
				lowest=sim.tops[p]
		if best>=0 and sim.tops[int(source)]<Sim.H-2:
			if sim.add(int(source),sim.tops[int(source)]+2,Sim.WATER):sim.dig(best)
func ecology():
	if jar.get("vacant",false):return
	if legacy_access or tier>=4:
		weather=Climate.weather(jar)
		if Climate.physical(sim,jar,1.)>0:
			flush_sim()
			dirty=true
	var result=evaluate_ecology(1.,boost_rate if boost>0 and slot==boost_slot else 1.)
	register_visitors(jar,Visitors.advance(jar,1.,Time.get_unix_time_from_system()),false)
	if int(jar.age)%30==0:
		var babies=Wild.breed(jar,sim)
		for baby in babies:
			jar.items.append(baby)
			record_discovery(baby[0]+" offspring")
			record_variant(baby)
			notify("New "+baby[0]+" fry discovered")
			dirty=true
	for a in jar.items:
		if a[0] in HOMES and Architecture.tick(a,sim,1.):
			dirty=true
			if not a[3].structure.reason.is_empty():notify(a[0]+": "+a[3].structure.reason)
	if result.matured:
		for a in jar.items:
			if flora(a[0]) and a[2]>=1:
				record_discovery(a[0])
				record_variant(a)

	if boost>0 and slot==boost_slot:boost=maxf(0.,boost-1.)
	gold+=Workshop.accrue(jar,1.)
	if not contract.is_empty() and int(contract.jar)==slot:Commerce.advance(contract,jar,1.)
	if int(jar.age)%30==0:settle_offline()
	if not jar.env.issues.is_empty() and time>=until:notify(jar.env.issues[0]+" · Inspect to diagnose")
	if int(jar.age)%5==0:save()
func record_discovery(n:String):
	if not discoveries.has(n):
		discoveries[n]={"found":Time.get_unix_time_from_system(),"kind":"Wildlife" if n.trim_suffix(" offspring") in ANIMALS else "Plants"}
func clear_wildlife():
	for child in wildlife_root.get_children():child.queue_free()
	fish.clear()
	food_points.clear()
func sync_wildlife():
	Eco.ensure(jar)
	var present={}
	for item in jar.items+Visitors.actor_items(jar):
		if item[0] not in ANIMALS or item[3].health<=0:continue
		var d:Dictionary=item[3]
		if not d.has("uid"):
			actor_uid+=1
			d.uid=actor_uid
		var id=int(d.uid)
		present[id]=true
		var known=false
		for f in fish:
			if f.id==id:
				f.item=item
				known=true
				break
		if known:continue
		var body=Node3D.new()
		wildlife_root.add_child(body)
		var water=item[0] in AQUATIC
		var p=int(item[1])
		var cell=Wild.water_at(sim,p) if water else p
		body.position=Wild.location(sim,cell,water) if cell>=0 else pos(p)+Vector3.UP*height(p)
		rng.seed=id*7469+27
		begin()
		creature(item[0])
		tint_batch([0,0,0],item)
		finish(body)
		var tail=Node3D.new()
		body.add_child(tail)
		if water:
			var small=item[0] in ["Shrimp","Neon tetra","Minnow"]
			tail.position=Vector3(-.115 if small else -.185,0,0)
			if small:tail.scale=Vector3.ONE*.65
			begin()
			var tint=Color("fff0cc") if item[0]=="Koi" else Color("df944f") if item[0]=="Goldfish" else Color("81c7d7")
			for side in [-1,1]:
				shape(Vector3(-.069,0,side*.038),Vector3(.155,.028,.085),tint,1,Vector3(0,side*.52,0))
				shape(Vector3(-.092,.025,side*.051),Vector3(.076,.018,.042),tint.lightened(.14),1)
			tint_batch([0,0,0],item)
			finish(tail)
		var wings=[]
		if item[0] in WINGS:
			for side in [-1,1]:
				var wing=Node3D.new()
				body.add_child(wing)
				wing.position=Vector3(0,.035,side*.041)
				begin()
				var c=Color("bde1d6") if item[0]=="Dragonfly" else Color("c1d98d") if item[0]=="Firefly" else Color("f4d380") if item[0]=="Bee" else Color("f6984c") if item[0]=="Butterfly" else Color("d85543")
				shape(Vector3(-.004,0,side*.073),Vector3(.10 if item[0]=="Dragonfly" else .15,.018,.21 if item[0]=="Dragonfly" else .16),c,1)
				if item[0]=="Dragonfly":shape(Vector3(-.085,0,side*.09),Vector3(.08,.018,.22),c,1)
				shape(Vector3(-.025,.012,side*.10),Vector3(.064,.018,.074),Color("ffe7a2") if item[0]!="Ladybird" else Color("422526"),1)
				finish(wing)
				wings.append(wing)
		var f={"id":id,"body":body,"tail":tail,"wings":wings,"item":item,"cell":cell,"route":[],"clock":0.,"wait":0.,"speed":0.,"heading":Vector3.RIGHT,"goal":body.position,"phase":float(id)*1.7,"serial":0}
		fish.append(f)
	for k in range(fish.size()-1,-1,-1):
		if not present.has(fish[k].id):
			fish[k].body.queue_free()
			fish.remove_at(k)
func animate_animals(dt:float):
	for k in range(food_points.size()-1,-1,-1):
		if time>food_points[k].time or not Wild.wet(sim,food_points[k].cell):food_points.remove_at(k)
	for f in fish:
		var a:Array=f.item
		var n:String=a[0]
		var d:Dictionary=a[3]
		var body:Node3D=f.body
		var water=n in AQUATIC
		var fly=n in WINGS
		f.clock+=dt
		var vitality=clampf(float(d.health)/100.,.15,1.)
		var scale_factor=clampf(.45+float(d.age)/172800.,.45,1.) if d.get("juvenile",false) else 1.
		body.scale=Vector3.ONE*scale_factor*float(d.gene.size)
		if fly:
			for k in f.wings.size():f.wings[k].rotation.x=(1. if k==0 else -1.)*(.35+sin(time*22.+f.phase)*.8)
			if f.clock>3.5:
				f.clock=0.
				var flowers=jar.items.filter(func(it):return flora(it[0]) and it[2]>.74 and it[3].health>65)
				var p:int=int(a[1]) if flowers.is_empty() else int(flowers[int(f.phase+time)%flowers.size()][1])
				f.goal=pos(p)+Vector3.UP*(height(p)+.48+fmod(f.phase+time,.5))
			var target:Vector3=f.goal
			body.position=body.position.move_toward(target+Vector3.UP*(.11*sin(time*3.+f.phase)),dt*.43*vitality)
			if body.position.distance_to(target)<.18:d.hunger=minf(100.,d.hunger+dt*.2)
			var v=target-body.position
			if v.length()>.03:body.rotation.y=lerp_angle(body.rotation.y,atan2(-v.z,v.x),dt*4.)
			continue
		var cell:int=f.cell
		if water and not Wild.wet(sim,cell):
			# A drained pond cannot teleport fish to another pond.
			cell=Wild.water_at(sim,int(a[1]))
			f.cell=cell
			f.route=[]
			if cell<0:
				body.position.y=height(int(a[1]))+.03
				body.rotation.z=.25
				continue
			body.position=Wild.location(sim,cell,true)
		elif not water and sim.surface(int(a[1])) in [0,Sim.WATER]:
			f.route=[]
			continue
		if not f.route.is_empty() and not f.route[0] in Wild.neighbours(sim,cell,water):
			f.route=[]
		var meal=-1
		if water and not food_points.is_empty() and d.hunger<98.:
			for idx in food_points.size():
				var food:int=food_points[idx].cell
				if body.position.distance_to(Wild.location(sim,food,true))<.2:
					d.hunger=minf(100.,d.hunger+30.)
					food_points.remove_at(idx)
					f.route=[]
					break
				if body.position.distance_to(Wild.location(sim,food,true))<1.8:meal=food
		if f.route.is_empty():
			f.wait-=dt
			if f.wait<=0.:
				f.serial+=1
				f.route=Wild.route(sim,cell,water,int(f.id)*671+int(f.serial)*7,f.heading,meal)
				f.wait=.15+fmod(f.phase+time,1.4)
		if f.route.is_empty():
			f.speed=move_toward(float(f.speed),0.,dt*.5)
			continue
		var desired=Wild.location(sim,int(f.route[0]),water)
		var delta=desired-body.position
		var horizontal=Vector3(delta.x,0,delta.z)
		var speed=(.12 if n=="Shrimp" else .22 if n=="Loach" else .31) if water else .055 if n=="Snail" else .19 if n=="Turtle" else .35
		f.speed=move_toward(float(f.speed),speed*vitality,dt*.55)
		if horizontal.length()>.005:
			f.heading=horizontal.normalized()
			body.rotation.y=lerp_angle(body.rotation.y,atan2(-horizontal.z,horizontal.x),minf(1.,dt*5.))
		body.rotation.z=lerpf(body.rotation.z,clampf(delta.y*.8,-.22,.22),minf(1.,dt*4.))
		body.position=body.position.move_toward(desired,dt*float(f.speed))
		if water:f.tail.rotation.y=sin(time*(5.+f.speed*16.)+f.phase)*(.17+f.speed)
		if body.position.distance_to(desired)<.012:
			f.cell=int(f.route.pop_front())
			a[1]=int(f.cell)%Sim.PLANE
			body.position=desired
			if f.route.is_empty():f.wait=.25+fmod(time+f.phase,1.4)
func _process(dt):
	time+=dt
	if ambient:
		angle+=dt*.075
		camera()
	if pressed and material_tool() and mode!="Spring" and time-last>.12:apply_tool()
	physics_clock+=dt
	spring_clock+=dt
	if spring_clock>.23:
		spring_clock=0.
		if jar.springs.size():
			for k in 5:circulate()
	if physics_clock>=.05:
		physics_clock=0.
		sim_moves=sim.tick(physics_budget)
		if sim.time_us>9000:physics_budget=maxi(900,physics_budget-250)
		elif sim.time_us<3500:physics_budget=mini(5000,physics_budget+100)
		flush_sim()
		if time-last_item_refresh>.7 and jar.items.size() and sim_moves>0:
			last_item_refresh=time
			dirty=true
	mesh_clock+=dt
	if mesh_clock>=.085:
		mesh_clock=0.
		terrain.flush(mesh_budget)
		if terrain.build_us>10000:mesh_budget=maxi(1,mesh_budget-1)
		elif terrain.build_us<3500:mesh_budget=mini(8,mesh_budget+1)
	if is_instance_valid(lid):
		lid_pos=move_toward(lid_pos,lid_target,dt*2.8)
		lid.position=cam.global_basis.x*6.35*lid_pos+Vector3.DOWN*5.92*lid_pos
		lid.rotation.z=-.12*sin(lid_pos*PI)
		lid.visible=true
	save_clock+=dt
	if save_clock>=12.:
		save_clock=0.
		save()
	animate_animals(dt)
	for p in lift.keys():
		if time-float(lift[p])>1.6:lift.erase(p)
		dirty=true
	glints.queue_redraw()
	tick+=dt
	if tick>.125:
		tick-=.125
		if time-last_eco>=1:
			last_eco=time
			ecology()
		if dirty:rebuild()
		particles()
		room.clock=time
		room.night=Climate.night(jar,time) if tier>=4 or legacy_access else .5-.5*cos(time*.0052)
		RenderingServer.global_shader_parameter_set("daylight",1.-room.night*.75)
		room.queue_redraw()
		sync_ui()
func particles():
	for child in motes.get_children():child.queue_free()
	begin()
	for f in fish:
		if f.item[0] not in AQUATIC or f.cell<0:continue
		if height(int(f.item[1]))-f.body.position.y>.19:continue
		for k in 4:
			var ang=k*TAU/4
			var t=fmod(time*.58+f.phase,1.)
			shape(Vector3(f.body.position.x,height(int(f.item[1]))+.007,f.body.position.z)+Vector3(cos(ang)*(.12+.22*t),0,sin(ang)*(.12+.15*t)),Vector3(.036,.009,.021),"94e2dd")
	for food in food_points:
		var p=Wild.location(sim,food.cell,true)
		shape(Vector3(p.x,height(food.cell%Sim.PLANE)+.015,p.z),Vector3(.04,.028,.04),"d6ae6a",1)
	for k in ((0 if jar.items.is_empty() else 12) if weather==0 else 100):
		var a=k*37.72
		var p=Vector3(sin(a),0,cos(a))*(.3+fmod(k*1.492,2.35))
		var rain=weather==1
		var snow=weather==2 or (int(jar.season)==3 and weather==0)
		p.y=5.82-fmod(k*2.328+time*(5.8 if rain else .48),5.82)
		if p.y<height(index(p)):continue
		if not rain:p.x+=.2*sin(time+a)
		shape(p,Vector3(.025,.22,.025) if rain else Vector3(.071,.049,.045),"abd5e7" if rain else "f3fdffaa" if snow else ["ff9a36","ffc4cd","f9f892","ffffff"][int(jar.season)%4],0,Vector3(0,time,a))
	finish(motes)
