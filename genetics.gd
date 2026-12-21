extends RefCounted
## Fictional, bounded genetics designed for collection gameplay, not a biological simulator.
const VARIANTS=["Natural","Ivory","Golden","Silver","Amethyst"]
const COLORS=["ffffff","f7e7d9","f9bc4e","a9d9df","b183d9"]
static func base()->Dictionary:
	return {"variant":0,"size":1.,"pace":1.,"moisture":0.,"temperature":0.,"generation":0}
static func normalized(g:Dictionary)->Dictionary:
	var b=base()
	for k in b:
		if g.has(k):b[k]=g[k]
	b.variant=clampi(int(b.variant),0,VARIANTS.size()-1)
	b.size=clampf(float(b.size),.75,1.25)
	b.pace=clampf(float(b.pace),.80,1.20)
	b.moisture=clampf(float(b.moisture),-12.,12.)
	b.temperature=clampf(float(b.temperature),-5.,5.)
	b.generation=clampi(int(b.generation),0,9999)
	return b
static func get_gene(a:Array)->Dictionary:
	if a.size()<4:return base()
	return normalized(a[3].get("gene",{}))
static func founder(seed:int,variation:bool)->Dictionary:
	if not variation:return base()
	var r=RandomNumberGenerator.new()
	r.seed=seed
	var g=base()
	g.size=r.randf_range(.92,1.08)
	g.pace=r.randf_range(.96,1.04)
	g.moisture=r.randf_range(-3.,3.)
	g.temperature=r.randf_range(-1.,1.)
	# Rare founders are intentionally uncommon; breeding becomes the main route.
	var roll=r.randf()
	if roll<.025:g.variant=1
	elif roll<.035:g.variant=2
	elif roll<.038:g.variant=3
	return normalized(g)
static func cross(a:Dictionary,b:Dictionary,seed:int)->Dictionary:
	a=normalized(a)
	b=normalized(b)
	var r=RandomNumberGenerator.new()
	r.seed=seed
	var g=base()
	g.variant=a.variant if r.randf()<.5 else b.variant
	g.size=(a.size+b.size)*.5+r.randf_range(-.037,.037)
	g.pace=(a.pace+b.pace)*.5+r.randf_range(-.025,.025)
	g.moisture=(a.moisture+b.moisture)*.5+r.randf_range(-2.,2.)
	g.temperature=(a.temperature+b.temperature)*.5+r.randf_range(-.6,.6)
	g.generation=maxi(a.generation,b.generation)+1
	var roll=r.randf()
	if roll<.012:g.variant=4
	elif roll<.034:g.variant=3
	elif roll<.067:g.variant=2
	elif roll<.12:g.variant=1
	return normalized(g)
static func rarity(g:Dictionary)->String:
	return ["Common","Uncommon","Rare","Rare","Epic"][int(g.variant)]
static func label(n:String,g:Dictionary)->String:
	return n if int(g.variant)==0 else VARIANTS[int(g.variant)]+" "+n
static func tint(c:Color,g:Dictionary,animal:bool,canopy:bool)->Color:
	var v=int(g.variant)
	if v==0 or c.v<.25:return c
	var green=c.h>.18 and c.h<.47 and c.s>.20
	var wood=c.h>.035 and c.h<.14 and c.s>.29 and c.v<.72
	# Keep eyes, bark, substrate and shadows intact. Tint colourful foliage or body patches.
	if not animal and (wood or (green and not canopy)):return c
	if animal and c.v<.44:return c
	var target=Color(COLORS[v])
	return c.lerp(target*(.5+c.v*.5),.68 if animal else .60)
