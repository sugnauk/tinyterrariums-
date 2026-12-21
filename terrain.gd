extends Node3D
## Rebuild only chunks whose visible faces could have changed.
const Sim=preload("res://granular.gd")
const DX=.12
const DY=.082
const BASE=.18
const FACES=[
	[Vector3(-.5,-.5,-.5),Vector3(-.5,-.5,.5),Vector3(-.5,.5,.5),Vector3(-.5,.5,-.5)],
	[Vector3(.5,-.5,.5),Vector3(.5,-.5,-.5),Vector3(.5,.5,-.5),Vector3(.5,.5,.5)],
	[Vector3(-.5,-.5,.5),Vector3(-.5,-.5,-.5),Vector3(.5,-.5,-.5),Vector3(.5,-.5,.5)],
	[Vector3(-.5,.5,-.5),Vector3(-.5,.5,.5),Vector3(.5,.5,.5),Vector3(.5,.5,-.5)],
	[Vector3(.5,-.5,-.5),Vector3(-.5,-.5,-.5),Vector3(-.5,.5,-.5),Vector3(.5,.5,-.5)],
	[Vector3(-.5,-.5,.5),Vector3(.5,-.5,.5),Vector3(.5,.5,.5),Vector3(-.5,.5,.5)]]
const NORMALS=[Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN,Vector3.UP,Vector3.FORWARD,Vector3.BACK]
const DELTAS=[-1,1,-Sim.PLANE,Sim.PLANE,-Sim.N,Sim.N]
var sim
var nodes={}
var earth=ShaderMaterial.new()
var liquid=ShaderMaterial.new()
var build_us=0
var face_count=0
var chunks_built=0
func _ready():
	earth.shader=preload("res://earth.gdshader")
	liquid.shader=preload("res://water.gdshader")
func reset(source):
	for n in nodes.values():n.queue_free()
	nodes.clear()
	sim=source
func flush(limit:int=10):
	if sim==null:return
	var start=Time.get_ticks_usec()
	chunks_built=0
	for c in sim.chunks.keys():
		rebuild_chunk(c)
		sim.chunks.erase(c)
		chunks_built+=1
		if chunks_built>=limit or (limit<64 and Time.get_ticks_usec()-start>6500):break
	build_us=Time.get_ticks_usec()-start
func rebuild_chunk(c:Vector2i):
	if not nodes.has(c):
		var node=MeshInstance3D.new()
		add_child(node)
		nodes[c]=node
	var vv=[PackedVector3Array(),PackedVector3Array()]
	var nn=[PackedVector3Array(),PackedVector3Array()]
	var cc=[PackedColorArray(),PackedColorArray()]
	var ii=[PackedInt32Array(),PackedInt32Array()]
	for z in range(c.y*Sim.CHUNK,mini((c.y+1)*Sim.CHUNK,Sim.N)):
		for x in range(c.x*Sim.CHUNK,mini((c.x+1)*Sim.CHUNK,Sim.N)):
			var p=x+z*Sim.N
			if not sim.bounds[p]:continue
			for y in sim.tops[p]:
				var i=p+y*Sim.PLANE
				var m=sim.grid[i]
				if m==0:continue
				var typ=1 if m==Sim.WATER else 0
				var mid=Vector3((x-24)*DX,BASE+(y+.5)*DY,(z-24)*DX)
				var hue=Color(Sim.COLORS[m])
				var noise=(float(hash(Vector3i(x,y,z))%23)-11.)*.008
				hue=hue.lightened(maxf(0.,noise)).darkened(maxf(0.,-noise))
				if m in [21,22,27]:hue=hue.lightened(.15 if y%3==0 else 0.).darkened(.11 if y%3==1 else 0.)
				if m==25:hue=hue.lerp(Color("b1cf93"),.32 if (x+y+z)%4==0 else 0.)
				if m==20 and (x*7+z*3+y*5)%11==0:hue=hue.lerp(Color("4a4542"),.45)
				for f in 6:
					if f==2 and y==0:continue
					var j=i+DELTAS[f]
					var inside=sim.valid(j) and not (f==0 and x==0 or f==1 and x==Sim.N-1 or f==4 and z==0 or f==5 and z==Sim.N-1)
					var a=sim.grid[j] if inside else 0
					if a!=0 and (typ==1 or a!=Sim.WATER):continue
					var v=vv[typ].size()
					for q in FACES[f]:
						vv[typ].append(mid+q*Vector3(DX,DY,DX))
						nn[typ].append(NORMALS[f])
						cc[typ].append(hue)
					ii[typ].append_array(PackedInt32Array([v,v+1,v+2,v,v+2,v+3]))
	var mesh=ArrayMesh.new()
	for typ in 2:
		if vv[typ].is_empty():continue
		var arr=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=vv[typ]
		arr[Mesh.ARRAY_NORMAL]=nn[typ]
		arr[Mesh.ARRAY_COLOR]=cc[typ]
		arr[Mesh.ARRAY_INDEX]=ii[typ]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		mesh.surface_set_material(mesh.get_surface_count()-1,liquid if typ==1 else earth)
	nodes[c].mesh=mesh
