extends SceneTree
const C=preload("res://catalogue.gd")
const E=preload("res://ecology.gd")
const S=preload("res://granular.gd")
const W=preload("res://workshop.gd")
const P=preload("res://commerce.gd")
func _initialize():call_deferred("run")
func run():
	var g=load("res://jar.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var unique={}
	for n in C.ALL:
		assert(not unique.has(n))
		unique[n]=true
		assert(P.stock_item(n) and P.prices(n)>0 and C.tier(n)>=0,"valid inventory and gate "+n)
		g.begin()
		if n in C.TREES:
			assert(E.SPECIES.has(n))
			g.tree(Vector3.ZERO,1.,n)
		elif n in C.PLANTS:
			assert(E.SPECIES.has(n))
			g.herb(Vector3.ZERO,1.,n)
		elif n in C.ANIMALS:
			assert(E.living(n))
			g.creature(n)
		elif n in C.STRUCTURES:
			assert(n in g.HOMES)
			g.home(Vector3.ZERO,n)
		else:g.mineral(Vector3.ZERO,n)
		var pieces=0
		for batch in g.batches:
			for entry in batch:
				assert(entry[0].is_finite(),"finite model "+n)
				pieces+=1
		assert(pieces>=3,"model has geometry "+n)
	assert(S.MATERIALS.size()==S.REPOSE.size() and S.COLORS.size()==S.REPOSE.size())
	for k in range(8,16):
		var sim=S.new()
		var columns=[]
		columns.resize(S.PLANE)
		columns.fill("")
		sim.load_columns(columns)
		assert(sim.rock(1200,k))
		var count=sim.count[S.ROCK_IDS[k]]
		assert(count>0)
		for t in 12:sim.tick()
		assert(count==sim.count[S.ROCK_IDS[k]],"solid conservation")
		sim.write_columns(columns)
		var copy=S.new()
		copy.load_columns(columns)
		assert(copy.grid==sim.grid,"new material serialization")
	print("PASS: ",unique.size()," new individually modelled, stocked and gated variants; all 8 new solid materials conserved and serialized")
	quit()
