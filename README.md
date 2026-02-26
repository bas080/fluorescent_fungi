# Fluorescent Fungi


```conf
modname = Fluorescent Fungi
```

My main challange with this mod is not to make an extensive mod. It is to extract nodes from another repository.

The mod I am refering to the [Age of Mending][aom] game.

The simplest thing I can think of is to:

## Clone AoM

```bash
cd ~/.minetest/games

test -d Age_of_Mending || {
  git clone 'https://codeberg.org/Age_of_Mending/Age_of_Mending.git'
} && {
  cd Age_of_Mending
  git checkout stable
  git pull
}
```
```
/home/blue/.minetest/games/Age_of_Mending
Your branch is up to date with 'origin/stable'.
Already up to date.
```

## Create a node dump mod.

First create the folder in the game.

```bash
mkdir -p ~/.minetest/games/Age_of_Mending/mods/node_dump
```

Then we define the init.lua

```lua

local modpath = minetest.get_modpath("node_dump")
local worldpath = minetest.get_worldpath()
local output_file = worldpath.. "/serialized_nodes.lua"
local textures_txt= worldpath.. "/textures.txt"
local tiles_target_dir = worldpath.. "/textures"

local texture_set = {}

local function filter(name, def)
    return name:find("mushroom") and def.light_source ~= nil
end

local function write_set_to_file(set, path)

    -- Convert set to list
    local list = {}
    for tex, _ in pairs(set) do
        table.insert(list, tex)
    end

    local f, err = io.open(path, "w")
    if not f then
        minetest.log("error", "Failed to open file: "..err)
        return
    end
    for _, line in ipairs(list) do
        f:write(line.."\n")
    end
    f:close()
end


local function collect_node_tiles(def)
    local function add_tile(tile)
        if type(tile) == "string" then
            texture_set[tile] = true
        elseif type(tile) == "table" then
            for _, t in ipairs(tile) do
                add_tile(t)
            end
        end
    end
    if def.tiles then add_tile(def.tiles) end
    if def.inventory_image then add_tile(def.inventory_image) end
end

minetest.register_on_mods_loaded(function()
    minetest.after(2, function()
        local serialized_list = {}

        for name, def in pairs(minetest.registered_nodes) do
            if filter(name, def) then
                collect_node_tiles(def)
                table.insert(serialized_list, {
                    name = name,
                    def = minetest.serialize(def)
                })            
            end
        end

        local f = io.open(output_file, "w")
        if not f then
            minetest.log("error", "Failed to open output file")
            return
        end

        f:write("return ")
        -- Serialize the whole thing.
        f:write(dump(serialized_list))  -- write list of serialized strings
        f:close()

        write_set_to_file(texture_set, textures_txt)

        minetest.request_shutdown("Filtered node list written")
    end)
end)
```

## Run the server and get serialized node defintions and texture names.

We'll keep the world in this directory but we do not want to check it into the repo.

```gitignore
node_dump
```

```bash
minetest --server --gameid Age_of_Mending ./node_dump

cp ./node_dump/serialized_nodes.lua ./
```

## Find textures and copy them.

```bash
mkdir -p textures

cat ./node_dump/textures.txt | while read -r texture; do
    cp "$(find ~/.minetest/games/Age_of_Mending -name "$texture")" ./textures
done
```

## Use serialized node definitions to register nodes.


```lua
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
```

[aom]:https://codeberg.org/Age_of_Mending/Age_of_Mending
