local rocket_silo_2 = table.deepcopy(data.raw["item"]["rocket-silo"])
rocket_silo_2.name = "rocket-silo-2"
rocket_silo_2.fixed_recipe = nil

local fuel=table.deepcopy(data.raw.item.coal)
fuel.name="triage-coal"; fuel.localised_name="Coal with iron residue"; fuel.burnt_result="iron-plate"; fuel.fuel_value="4MJ"
data:extend({
    rocket_silo_2,
    fuel
})