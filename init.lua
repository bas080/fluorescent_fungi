local modname = core.get_current_modname()
local modpath = minetest.get_modpath(modname)
local input_file = modpath .. "/serialized_nodes.lua"

-- Load the list of serialized node definitions
local serialized_list = dofile(input_file)

for _, item in ipairs(serialized_list) do
    core.log(dump(item))
    local def = minetest.deserialize(item.def, true)
    minetest.register_node(modname..":"..item.name:gsub(":", "_", 1), def)
end
