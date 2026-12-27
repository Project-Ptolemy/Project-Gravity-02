-- Which group each shipped shape belongs to. Both shape selectors, the web gallery
-- and the docs read this one list, so a shape is filed in exactly one place.
-- tests/shape_categories.lua fails when a shipped shape is missing or filed twice.
local M = {}

M.order = {
	{ id = "server", name = "Server-wide", desc = "Fill the whole server: every player at once, or the entire map.", shapes = {
		"Coronation", "Crane Flight", "Crossfire", "Dragon Dance", "Eternal Sakura",
		"Falling Galaxy", "Grand Colosseum", "Heaven's Mandala", "Hive Mind", "Judgement Pillars",
		"Koi Heaven", "Living Planets", "Living Tide", "Meteor Census", "Mirror City",
		"Monarch Migration", "Moonfall", "Nine-Tailed Fox", "Peacock Throne", "Roll Call",
		"Serpent of Souls", "Server Eclipse", "Server Siege", "Sky Whale", "Skyfall Cascade",
		"Skyline Weave", "Soul Chain", "Spirit Stag", "Thousand Hands", "Twister Outbreak",
		"World Turtle",
	} },
	{ id = "disasters", name = "Disasters", desc = "Storms, waves, eruptions and falling rock.", shapes = {
		"Avalanche Front", "Eruption", "Extinction Comet", "Faultline", "Floodgate", "Killer",
		"Maelstrom Spire", "Meteor Dominion", "Meteor Shower", "Polar Rift", "Razorgrass Expanse",
		"Sandstorm Wall", "Shockwave Barrage", "Storm Gyre", "Thunderhead Armada", "Tsunami", "Vortex Funnel",
	} },
	{ id = "creatures", name = "Creatures", desc = "Things that swim, fly, slither and charge.", shapes = {
		"Abyssal Jellyfish", "Abyssal Maw", "Astral Kraken", "Cataclysm Dragon", "Celestial Manta",
		"Celestial Ribbon", "Hollow Worm", "Infernal Skull", "Leviathan Coil", "Megalodon", "Ouroboros",
		"Phoenix Ascendant", "Seraphim", "Thunderbird", "Titan Stampede", "World Serpent",
	} },
	{ id = "cosmic", name = "Cosmic", desc = "Black holes, stars, orbits and portals.", shapes = {
		"Aurora Borealis", "Black Hole", "Black Hole v2", "Constellation Lattice", "Cosmic Comet",
		"Cosmic Lotus", "Cosmic Strings", "Dyson Sphere", "Event Horizon Array", "Galactic Web",
		"Nebula Highway", "Pulsar Vortex", "Quantum Atoms", "Quantum Core", "Quantum Entanglement",
		"Rift Gate", "Solar Flare", "Supernova",
	} },
	{ id = "machines", name = "Machines & ships", desc = "Engines, vehicles and moving machinery.", shapes = {
		"Alien Mothership", "Arcane Orrery", "Astral Clockwork", "Continental Conveyor", "Dreadnought",
		"Ghost Galleon", "Graviton Engine", "Iron Procession", "Oblivion Drill", "Railstorm Battery",
		"Rocket Engine", "Space Station", "Starforge Crucible", "Worldbreaker Wheel",
	} },
	{ id = "weapons", name = "Weapons", desc = "Blades, hammers, beams and launchers.", shapes = {
		"Big Bad Broom", "Crown of Ruin", "Eclipse Scythe", "Guillotine Array", "Meteor Hammer",
		"Pendulum Court", "Point Impact", "Ragnarok Hammer", "Rift Reaper", "Siege Meridian",
		"Singularity Trident", "Slingshot", "Twin Core Beam",
	} },
	{ id = "structures", name = "Structures", desc = "Walls, towers, bridges and shields.", shapes = {
		"Aegis Bastion", "Bastion Carousel", "Chrono Hourglass", "Continental Shelf", "Eldritch Binding",
		"Obsidian Causeway", "Shield Wall", "Void Cathedral", "World Tree",
	} },
	{ id = "geometry", name = "Geometry", desc = "Rings, knots, lattices and higher dimensions.", shapes = {
		"Big Ring Things", "DNA Helix", "Dense Spin", "Fractal Dominion", "Fractal Web", "Halo Ring",
		"Hopf Fibration", "Hypercube Nexus", "Infinity Weave", "Klein Bottle", "Möbius Strip",
		"Parallax Grid", "Prism Cascade", "Reality Shatter", "Spinning Cube", "Tesseract", "Torus Knot",
	} },
	{ id = "anime", name = "Anime", desc = "Techniques and powers from anime.", shapes = {
		"Cursed Technique Red", "Domain Expansion Infinite Void", "Goro Goro no Mi", "Light Light no Mi",
		"Mochi Mochi no Mi", "ROOM Ope Ope no Mi", "Raigo", "Ymir's Flesh",
	} },
	{ id = "tools", name = "Tools & utility", desc = "Ride, build, write and wear.", shapes = {
		"Gods Call", "Hover Text", "Mech Suit", "Platform", "Sculptor",
	} },
}

M.custom = { id = "custom", name = "Custom", desc = "Shapes you added." }

M.of, M.info = {}, { custom = M.custom }
for _, group in ipairs(M.order) do
	M.info[group.id] = group
	for _, shape in ipairs(group.shapes) do M.of[shape] = group.id end
end

function M.category(name)
	return M.of[name] or "custom"
end

-- Plain find: a typed "(" is not a Lua pattern. The category name matches too,
-- so searching "creature" lists every creature.
function M.matches(name, filter)
	if not filter or filter == "" then return true end
	filter = filter:lower()
	if name:lower():find(filter, 1, true) then return true end
	return M.info[M.category(name)].name:lower():find(filter, 1, true) ~= nil
end

-- Ordered groups for a selector: favourites first, then the categories above,
-- then anything unfiled. selected is nil or "all" for every group, "favorites",
-- or a category id. Empty groups are left out.
function M.group(shapes, favorites, filter, selected)
	favorites = favorites or {}
	if selected == "all" then selected = nil end
	local buckets, starred = {}, {}
	for name in pairs(shapes) do
		if M.matches(name, filter) then
			local id = M.category(name)
			if favorites[name] and (not selected or selected == "favorites" or selected == id) then
				starred[#starred + 1] = name
			elseif not selected or selected == id then
				buckets[id] = buckets[id] or {}
				table.insert(buckets[id], name)
			end
		end
	end
	local result = {}
	local function add(id, title, names)
		if names and #names > 0 then
			table.sort(names)
			result[#result + 1] = { id = id, name = title, names = names }
		end
	end
	add("favorites", "Favourites", starred)
	for _, group in ipairs(M.order) do add(group.id, group.name, buckets[group.id]) end
	add("custom", M.custom.name, buckets.custom)
	return result
end

return M
