-- Access describes the collection. Player grants and round access belong on the server.
local definitions = {
	{ id = "garden_minis", name = "Garden Minis", order = 50, access = "Earnable", unlockItem = "garden_pack",
		description = "Little moments from a garden walk." },
	{
		id = "starter", name = "Starter Collection", order = 10, access = "Free",
		description = "Get started with friendly animals, sweet treats, and peaceful views.",
	},
	{
		id = "cute_animals", name = "Cute Animals", order = 20, access = "Free",
		description = "Paint furry friends and tiny creatures together.",
	},
	{
		id = "sweet_treats", name = "Sweet Treats", order = 30, access = "Free",
		description = "Fill a bakery with colorful desserts.",
	},
	{
		id = "dreamy_landscapes", name = "Dreamy Landscapes", order = 40, access = "Free",
		description = "Explore quiet lakes, mountain skies, and sunset colors.",
	},
	{ id = "cozy_nature", name = "Cozy Nature", order = 60, access = "Free", description = "Wildflowers, woodland paths and little garden wonders." },
	{ id = "under_the_sea", name = "Under the Sea", order = 70, access = "Free", description = "Discover brilliant creatures and treasures beneath the waves." },
	{ id = "space_and_stars", name = "Space & Stars", order = 80, access = "Free", description = "Dream among moons, planets and distant galaxies." },
	{ id = "fantasy", name = "Fantasy", order = 90, access = "Free", description = "Tiny worlds of imagination and magic." },
	{ id = "cozy_living", name = "Cozy Living", order = 100, access = "Free", description = "Warm corners, favorite objects and everyday comforts." },
	{ id = "seasonal", name = "Seasonal", order = 110, access = "Free", description = "Celebrate the colors of every season, all year long." },
	{ id = "advanced_art", name = "Advanced Art", order = 120, access = "Free", description = "Intricate compositions for a long, relaxing painting session." },
	-- Reserved future collections. Premium artwork remains unavailable while
	-- there is no approved permanent-grant purchase integration.
	{ id = "storybook_deluxe", name = "Storybook Atelier", order = 130, access = "Premium", description = "Illustrated scenes from imaginary storybooks." },
	{ id = "starlight_deluxe", name = "Starlight Atelier", order = 140, access = "Premium", description = "Detailed celestial illustrations and magical night views." },
}

local accessTypes = { Free = true, Premium = true, Earnable = true }
local registry = {}
for _, collection in ipairs(definitions) do
	local id = collection.id
	assert(type(id) == "string" and id:match("^[a-z][a-z0-9_]*$"), "Invalid collection ID")
	assert(not registry[id], "Duplicate collection ID: " .. id)
	assert(type(collection.name) == "string" and #collection.name > 0, "Missing name for " .. id)
	assert(type(collection.description) == "string", "Missing description for " .. id)
	assert(type(collection.order) == "number", "Missing display order for " .. id)
	assert(accessTypes[collection.access], "Invalid access for " .. id)
	registry[id] = table.freeze(collection)
end
return table.freeze(registry)
