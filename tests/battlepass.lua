-- Run the same parser as the installed client.
local s={B={},ITEM_DATA=dofile("dark_carnival/modern/build_data.lua")().ITEM_DATA,
	ITEM_IDS=dofile("dark_carnival/shared/items.lua")()}
dofile("dark_carnival/shop/synergies.lua")(s)
local file=assert(io.open(arg[1],"rb"))
local raw=file:read("a")
file:close()
local data,stamp=s.B.decode_meta(raw)
assert(data,"incomplete or incompatible Battlepass database")
local heroes,routes=0,0
for hero,rows in pairs(data) do
	assert(#rows==#s.B.meta_routes[hero])
	heroes,routes=heroes+1,routes+#rows
end
assert(heroes==31 and routes==117)
assert(not s.B.decode_meta(raw:sub(1,-8)))
assert(not s.B.decode_meta((raw:gsub("arc_warden","bad",1))))
print(stamp,heroes,routes)
