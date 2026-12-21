extends RefCounted
# New families are deliberately different silhouettes, not palette-only copies.
const TREES=["Birch","Willow","Spruce","Cypress","Cedar","Wisteria","Dogwood","Palm","Baobab","Bonsai"]
const PLANTS=["Succulent","Bluebell","Poppy","Iris","Orchid","Lotus","Bamboo","Clover","Strawberry","Bracken","Heather","Daffodil","Snowdrop","Water hyacinth","Fescue","Button mushroom"]
const ANIMALS=["Betta","Loach","Shubunkin","Neon tetra","Minnow","Shrimp","Dragonfly","Firefly","Gecko","Crab","Beetle","Hedgehog"]
const ROCKS=["Granite","Limestone","Slate","Obsidian","Rose quartz","Malachite","Pumice","Agate"]
const STRUCTURES=["Stone cottage","Alpine chalet","Pagoda","Greenhouse","Waterwheel","Gazebo","Stone arch","Bench","Barrel","Fence","Log","Signpost"]
const DECOR=["Bench","Barrel","Fence","Log","Signpost","Lantern","Campfire","Stone arch"]
const ALL=TREES+PLANTS+ANIMALS+ROCKS+STRUCTURES
static func tier(n:String)->int:
	if n in ["Clover","Fescue","Bluebell","Button mushroom"]:return 0
	if n in ["Succulent","Poppy","Iris","Orchid","Lotus","Bamboo","Strawberry","Bracken","Heather","Daffodil","Snowdrop","Water hyacinth","Granite","Limestone","Slate","Pumice","Dragonfly","Firefly","Gecko","Crab","Beetle","Hedgehog"]:return 1
	if n in TREES or n in ANIMALS or n in ROCKS:return 2
	if n in STRUCTURES:return 3
	return -1
