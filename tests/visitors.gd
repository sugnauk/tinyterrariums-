extends SceneTree
const V=preload("res://visitors.gd")
const E=preload("res://ecology.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var j=g.jar
	var stamp=2000000000.
	j.layers[1200]="rrdddd"
	j.items=[["Daisy",1200,1.]]
	E.ensure(j)
	assert(V.site(j,"Ladybird")==-1,"starter must exhibit first")
	j.exhibited=true
	j.health=100.
	assert(V.site(j,"Ladybird")==1200)
	assert(V.site(j,"Butterfly")==-1)
	var r=V.advance(j,899.,stamp)
	assert(r.arrivals.is_empty() and j.visitors.progress.Ladybird==899.)
	j.items[0][3].health=60.
	V.advance(j,1.,stamp+1.)
	assert(j.visitors.progress.Ladybird==0.,"sustained habitat qualification")
	j.items[0][3].health=100.
	r=V.advance(j,900.,stamp+901.)
	assert(r.arrivals.size()==1 and r.arrivals[0].name=="Ladybird")
	g.register_visitors(j,r,false)
	g.rebuild()
	assert(g.fish.size()==1 and g.fish[0].item[0]=="Ladybird","animated actual visitor")
	assert(j.items.size()==1,"not owned; no economy impact")
	assert(g.discoveries.Ladybird.habitat and g.discoveries.Ladybird.sightings==1)
	r=V.advance(j,601.,stamp+1502.)
	assert(r.changed and j.visitors.active.is_empty(),"visitor leaves")
	g.rebuild()
	assert(g.fish.is_empty())
	assert(V.advance(j,900.,stamp+2402.).arrivals.is_empty(),"daily cooldown")
	j.layers[1204]="rrdddd"
	j.items.append(["Lavender",1204,1.])
	E.ensure(j)
	assert(V.site(j,"Butterfly")>=0 and V.site(j,"Bee")>=0)
	r=V.advance(j,1800.,stamp+4202.,true)
	assert(r.arrivals.size()==1 and r.arrivals[0].name=="Bee" and r.arrivals[0].offline)
	g.register_visitors(j,r,true)
	assert(g.discoveries.Bee.habitat)
	var copy=JSON.parse_string(JSON.stringify(j))
	assert(copy.visitors.history.Bee.offline and copy.visitors.active.item[0]=="Bee")
	assert(V.report(copy,stamp+4202.).active=="Bee")
	var dormant=g.fresh(1)
	g.Workshop.ensure(dormant,1)
	g.Climate.ensure(dormant)
	dormant.unlocked=true
	dormant.exhibited=true
	dormant.layers[1200]="rrdddd"
	dormant.items=[["Daisy",1200,1.]]
	dormant.stamp=Time.get_unix_time_from_system()-1000.
	g.jars[1]=dormant
	g.settle_offline()
	assert(dormant.visitors.history.Ladybird.offline and dormant.return_report.visits.has("Ladybird"),"actual offline return digest")
	assert(dormant.return_report.earned>=0)
	print("PASS: visitor requirements, mature plants, real-time qualification, cooldown, temporary animation, offline discovery and serialization")
	quit()
