extends SceneTree
const Sim=preload("res://granular.gd")
func _initialize():call_deferred("run")
func check(b:bool,msg:String):
	if not b:
		push_error(msg)
		quit(1)
		assert(b,msg)
func run():
	var sim=Sim.new()
	var layers=[]
	layers.resize(Sim.PLANE)
	layers.fill("")
	sim.time_budget_us=50000
	sim.load_columns(layers)
	var center=24+Sim.N*24
	var total=0
	for k in 18:total+=sim.batch(center,1,3,65,34)
	for k in 90:sim.tick(7000)
	check(sim.count[1]==total,"sand conservation")
	check(sim.tops[center]<34,"sand settles")
	check(sim.units()==total,"total conservation")
	var peak=0
	for t in sim.tops:peak=max(peak,t)
	check(peak>0 and peak<34,"hill settles")
	var water=0
	# Paint a cohesive dam / basin; pour water into it.
	for z in range(16,33):
		for x in range(16,33):
			var p=z*Sim.N+x
			for y in 2:sim.put(p+y*Sim.PLANE,5)
			if x in [16,32] or z in [16,32]:
				for y in range(2,10):sim.put(p+y*Sim.PLANE,5)
	for k in 22:water+=sim.batch(center,4,3,42,28)
	for k in 120:sim.tick(7000)
	check(sim.count[4]==water,"water conservation")
	check(sim.tops[center]<28,"water falls")
	sim.write_columns(layers)
	var clone=Sim.new()
	clone.load_columns(layers)
	check(clone.grid==sim.grid,"roundtrip including cavities")
	var cavity=center+4
	clone.put(cavity,0)
	clone.put(cavity+Sim.PLANE,2)
	clone.put(cavity+Sim.PLANE*2,4)
	for k in 10:clone.tick()
	# Gravity must preserve total material after the cavity collapses.
	check(clone.grid[cavity]!=0,"material falls into dug cavity")
	var rock_w=clone.count[4]
	check(clone.rock(center,4),"drop crystal")
	var rock_qty=clone.count[14]
	for k in 70:clone.tick(7000)
	check(clone.count[14]==rock_qty and clone.count[4]==rock_w,"solid rock and water displacement conservation")
	check(clone.rocks[0].size()==rock_qty,"coherent solid body")
	print("PASS: sand, water, collision, conservation, cavity, serialization; ",sim.units()," cells; last step ",sim.time_us,"us")
	var u=Sim.new()
	u.load_columns(layers.map(func(a):return ""))
	# Two wells connected at the bottom, isolated by clay everywhere else.
	for x in range(-1,6):
		for z in range(-1,2):
			for h in 8:
				var p=center+x+z*Sim.N+h*Sim.PLANE
				if z!=0 or x==-1 or x==5 or (x in [1,2,3] and h>0):u.put(p,5)
	for x in range(0,5):u.put(center+x,4)
	for h in range(1,7):u.put(center+h*Sim.PLANE,4)
	var before=u.count[4]
	for k in 6:u.equalize()
	check(u.count[4]==before,"communicating reservoir water conserved")
	check(u.tops[center+4]>=3 and u.tops[center]<7,"connected well rises")
	print("PASS: communicating reservoirs")
	var game=load("res://jar.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.sim.units()==0,"fresh empty jar")
	game.legacy_access=true
	game.sim.time_budget_us=50000
	game.command(["Gravel"])
	game.command(["Open"])
	game.point=Vector2(180,375)
	game.remember()
	for k in 22:game.apply_tool()
	for k in 60:game.sim.tick(6000)
	game.flush_sim()
	check(game.sim.count[2]>100,"physical gravel deposit")
	var supply2=game.supply[2]
	var units2=game.sim.units()
	game.command(["Undo"])
	check(game.sim.units()==0,"undo physics")
	game.command(["Redo"])
	check(game.sim.units()==units2 and game.supply[2]==supply2,"redo inventory")
	game.command(["Soil"])
	game.command(["Open"])
	for k in 20:game.apply_tool()
	for k in 60:game.sim.tick(6000)
	game.flush_sim()
	check(game.sim.count[3]>100,"physical soil deposit")
	game.command(["Water"])
	game.command(["Open"])
	game.point=Vector2(230,405)
	for k in 10:game.apply_tool()
	for k in 40:game.sim.tick(6000)
	game.flush_sim()
	var water2=game.sim.count[4]
	game.jar.springs=[center]
	for k in 10:game.circulate()
	check(game.sim.count[4]==water2,"spring conserves water")
	game.save()
	var reload=load("res://jar.tscn").instantiate()
	root.add_child(reload)
	await process_frame
	check(reload.sim.units()==game.sim.units(),"saved material")
	print("PASS: game tools, undo, redo, inventory, recirculation, save")
	quit()
