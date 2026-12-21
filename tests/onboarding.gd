extends SceneTree
const Workshop=preload("res://workshop.gd")
const Eco=preload("res://ecology.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	assert(g.tier==0 and g.jars.size()==5 and not g.jars[1].unlocked)
	g.command(["Water"])
	assert(g.mode=="View","advanced content locked")
	g.command(["jar1"])
	assert(g.slot==0,"cannot bypass first exhibition")
	for p in Eco.nearby(1200,5):
		g.jar.layers[p]="rrdddd"
	g.jar.layers[1199]+="1"
	g.load_sim()
	g.jar.items=[["Daisy",1200,0.]]
	Eco.ensure(g.jar)
	g.command(["Mist"])
	g.command(["Boost"])
	assert(g.boost>0 and g.used)
	for k in 25:g.ecology()
	assert(g.jar.items[0][2]>=1. and g.completed,"tutorial bloom")
	assert(Workshop.goals(g.jar,0).ready,"first exhibition goals")
	g.command(["Name","Little Meadow"])
	g.command(["Exhibit"])
	assert(g.jar.exhibited and g.gold>=10 and g.jar.name=="Little Meadow")
	var old=g.gold
	g.command(["Exhibit"])
	assert(g.gold==old,"no repeat payout")
	assert(Workshop.hourly(g.jar)>0.)
	g.command(["jar1"])
	assert(g.slot==1 and g.tier==1 and g.permitted("Water") and not g.permitted("Koi"))
	var price=g.gold
	g.jars[0].stamp=Time.get_unix_time_from_system()-3600.
	g.settle_offline()
	assert(g.gold>price,"inactive exhibit earns income")
	g.save()
	var g2=load("res://jar.tscn").instantiate()
	root.add_child(g2)
	await process_frame
	assert(g2.slot==1 and g2.jars[0].name=="Little Meadow" and g2.jars[0].exhibited and g2.tier==1)
	print("PASS: gated starter, tutorial, objectives, naming, exhibition, one-time reward, next jar, inactive income and save")
	quit()
