extends SceneTree
const Eco=preload("res://ecology.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var j=g.jar
	var center=1200
	for p in Eco.nearby(center,5):j.layers[p]="rrdddd"
	j.items=[["Daisy",center,0.],["Maple",center+3,0.]]
	Eco.ensure(j)
	var first=Eco.step(j,60.,0,0)
	assert(j.items[0][2]<.025 and j.items[1][2]<.001,"real-time slow growth")
	for k in 5:Eco.step(j,60.,0,0)
	assert(j.items[0][3].roots.size()>0,"connected roots")
	assert(j.items[0][3].roots.all(func(r):return Eco.ROOT_MEDIA.has(j.layers[r[0]][r[1]])),"root cells match actual substrate")
	for k in 25:Eco.step(j,1.,0,0,240.)
	assert(j.items[0][2]>=1. and j.items[1][2]<.05,"tutorial accelerates a flower but not a tree to maturity")
	var age=j.items[0][3].age
	j.wet=0.
	for k in 10:Eco.step(j,60.,0,0)
	assert(j.items[0][3].health<85. and j.items[0][3].issue=="Dry roots","dry stress")
	j.wet=62.
	for k in 10:Eco.step(j,60.,0,0)
	assert(j.items[0][3].health>85. and j.items[0][3].age>age,"recovery")
	j.layers[center]="wwww"
	Eco.step(j,3600.,0,0,1.,true)
	assert(j.items[0][3].health>=18. and j.items[0][2]==1.,"offline safeguard")
	Eco.step(j,3600.,0,0)
	assert(j.items[0][3].health==0. and Eco.stage(j.items[0])=="Dead","online failure")
	for k in 4:j.items.append(["Koi",center,1.])
	Eco.ensure(j)
	Eco.step(j,300.,0,0)
	assert(j.env.oxygen<100. and j.env.quality<100.,"water oxygen and quality reflect stocking")
	# Compatible legacy plant records and real save/reload.
	j.items[1][3].health=65.
	g.sim.load_columns(j.layers)
	g.save()
	var g2=load("res://jar.tscn").instantiate()
	root.add_child(g2)
	await process_frame
	assert(g2.jar.items[0][3].health==0. and g2.jar.items[1][3].health>=64.,"dead and stressed states persist")
	print("PASS: real-time growth, connected roots, tutorial, individual stress/recovery, offline protection, death, water quality, persistence")
	quit()
