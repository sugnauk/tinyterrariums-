extends SceneTree
const Genome=preload("res://genetics.gd")
const Eco=preload("res://ecology.gd")
const Wild=preload("res://wildlife.gd")
const Sim=preload("res://granular.gd")
func _initialize():call_deferred("run")
func run():
	var parent=Genome.base()
	parent.variant=4
	parent.moisture=9.
	parent.temperature=-4.
	parent.size=1.18
	parent.pace=1.16
	parent.generation=2
	var count=0
	var variants={}
	for i in 400:
		var child=Genome.cross(parent,parent,i*191)
		assert(child.generation==3 and child.moisture>=7. and child.temperature<-3. and child.size>1.1)
		if child.variant==4:count+=1
		variants[child.variant]=true
	assert(count>330 and variants.size()>=3,"inherits with bounded mutations")
	assert(Genome.rarity(parent)=="Epic")
	var game=load("res://jar.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.jar.items=[["Daisy",1200,1.]]
	Eco.ensure(game.jar)
	game.jar.items[0][3].gene=parent
	var old=int(game.stock.Daisy)
	var propagated=game.harvest_genes(game.jar.items[0])
	assert(game.stock.Daisy==old+1 and game.seed_lots.Daisy.size()==1 and propagated.generation==3)
	var snapshot=game.snapshot()
	game.mode="Daisy"
	game.seed_source=0
	var chosen=game.choose_seed()
	assert(chosen==propagated and game.seed_lots.Daisy.is_empty(),"actual selected seed consumed")
	game.stock.Daisy-=1
	game.restore(snapshot)
	assert(game.seed_lots.Daisy.size()==1 and game.stock.Daisy==old+1,"snapshot restores exact seed")
	game.record_variant(game.jar.items[0])
	assert(game.discoveries.has("Amethyst Daisy"))
	game.save()
	var f=FileAccess.get_file_as_string("user://jars3.json")
	var data=JSON.parse_string(f)
	assert(data.seed_lots.Daisy.size()==1 and data.jars[0].items[0][3].gene.variant==4,"genes persist")
	assert(Genome.tint(Color("fff5cf"),parent,false,false)!=Color("fff5cf"))
	var sim=game.sim
	for z in range(-6,7):
		for x in range(-6,7):
			for h in 5:sim.put(1200+x+z*49+h*Sim.PLANE,4)
	game.flush_sim()
	game.jar.items=[["Koi",1198,1.],["Koi",1200,1.],["Koi",1202,1.]]
	Eco.ensure(game.jar)
	for a in game.jar.items:
		a[3].age=90000.
		a[3].health=100.
		a[3].hunger=100.
		a[3].gene=parent.duplicate(true)
	game.jar.items[0][3].breeding=true
	game.jar.health=100.
	game.jar.env.oxygen=100.
	game.jar.env.quality=100.
	assert(Wild.breed(game.jar,sim).is_empty(),"one selected breeder prevents random pairing")
	game.jar.items[1][3].breeding=true
	var babies=Wild.breed(game.jar,sim)
	assert(babies.size()==1 and babies[0][3].gene.generation==3 and babies[0][3].gene.size>1.1)
	assert(game.jar.items[2][3].offspring==0,"unselected fish not used")
	print("PASS: bounded genetics, mutation, inherited visual and habitat traits, harvested seed selection, undo, save, rarity journal, selective pond breeding")
	quit()
