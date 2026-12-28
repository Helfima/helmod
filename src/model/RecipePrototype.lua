---
---Description of the module.
---@class RecipePrototype : Prototype
---@field object_name string
---@field lua_type string
---@field is_voider any
---@field is_support_quality boolean
---@field is_support_burned_quality boolean
---@field is_support_factory boolean
---@field is_customized boolean
---@field has_quality_limit boolean
---@field quality_min LuaQualityPrototype
local Orbit = require "model.Orbit"

RecipePrototype = newclass(Prototype, function(base, object, object_type)
    base.classname = "HMRecipePrototype"
    base.is_voider = nil
    base.is_support_quality = false
    base.is_support_fuel_quality = false
    base.is_support_factory = true
    base.has_quality_limit = false
    base.is_customized = RecipePrototype.isCustomized(object)
    if object ~= nil then
        if type(object) == "string" then
            base.object_name = object
            base.lua_type = object_type
        elseif object.name ~= nil then
            base.object_name = object.name
            base.lua_type = object_type or object.type
        end
        if base.lua_type == nil or base.lua_type == defines.mod.recipes.recipe.name then
            local recipe = nil
            if base.is_customized then
                recipe = Player.getCustomizedRecipe(base.object_name)
            else
                recipe = Player.getRecipe(base.object_name)
            end
            if recipe == nil and base.object_name ~= nil then
                -- if recipe is null try find 
                recipe = Player.findFirstRecipe(base.object_name)
            end
            if recipe == nil and base.object_name ~= nil then
                recipe = Player.getCustomizedRecipe(base.object_name)
                base.is_customized = true
            end
            Prototype.init(base, recipe)
            base.lua_type = defines.mod.recipes.recipe.name
            if Player.hasFeatureQuality() and base.is_customized == false then
                if base.lua_prototype ~= nil and base.lua_prototype.ingredients ~= nil then
                    base.is_support_quality = base.lua_prototype.can_set_quality
                    local quality_min = nil
                    for index, ingredient in pairs(base.lua_prototype.ingredients) do
                        if ingredient.type == "item" then
                            local current_quality = base.lua_prototype.get_ingredient_quality(index)
                            if quality_min == nil or current_quality.level < quality_min.level then
                                quality_min = current_quality
                            end
                            if ingredient.quality_min ~= nil or ingredient.quality_max then
                                base.has_quality_limit = true
                            end
                        end
                    end
                    base.quality_min = quality_min
                end
            end
        elseif base.lua_type == defines.mod.recipes.burnt.name then
            Prototype.init(base, Player.getBurntRecipe(base.object_name))
        elseif base.lua_type == defines.mod.recipes.energy.name then
            Prototype.init(base, Player.getEnergyRecipe(base.object_name))
        elseif base.lua_type == defines.mod.recipes.resource.name then
            Prototype.init(base, Player.getResourceRecipe(base.object_name))
        elseif base.lua_type == defines.mod.recipes.fluid.name then
            Prototype.init(base, Player.getFluidRecipe(base.object_name))
        elseif base.lua_type == defines.mod.recipes.boiler.name then
            local recipe = Player.getBoilerRecipe(base.object_name)
            Prototype.init(base, recipe)
            base.input_fluid_name = recipe.input_fluid_name
            base.output_fluid_temperature = recipe.output_fluid_temperature
            base.output_fluid_name = recipe.output_fluid_name
        elseif base.lua_type == defines.mod.recipes.technology.name then
            Prototype.init(base, Player.getTechnology(base.object_name))
        elseif base.lua_type == defines.mod.recipes.orbit.name then
            local factory
            if type(object) == "table" then
                factory = object.factory
            end
            Prototype.init(base, Orbit.recipe(base.object_name, factory))
            base.is_support_quality = Player.hasFeatureQuality()
        elseif base.lua_type == defines.mod.recipes.rocket.name then
            local recipe = Player.getRocketRecipe(base.object_name)
            Prototype.init(base, recipe)
        elseif base.lua_type == defines.mod.recipes.agricultural.name then
            Prototype.init(base, Player.getAgriculturalRecipe(base.object_name))
        elseif base.lua_type == defines.mod.recipes.spoiling.name then
            Prototype.init(base, Player.getSpoilableRecipe(base.object_name))
            base.is_support_factory = false
            if Player.hasFeatureQuality() then
                base.is_support_quality = true
            end
        elseif base.lua_type == defines.mod.recipes.constant.name then
            Prototype.init(base, Player.getCustomizedRecipe(base.object_name))
            base.is_support_quality = false
            base.is_support_factory = false
        else
            Prototype.init(base, Player.getCustomizedRecipe(base.object_name))
            base.is_support_factory = false
            base.is_customized = true
        end
        if base.lua_prototype == nil then
            Logging:error("HMRecipePrototype", "recipe not found", type(object), object)
            Logging:line("HMRecipePrototype", 3)
            Logging:line("HMRecipePrototype", 4)
            Logging:line("HMRecipePrototype", 5)
            Logging:line("HMRecipePrototype", 6)
        end
    end
end)

--- Return allowed machines
---@return table
function RecipePrototype:getAllowedMachines()
    if self.lua_type == "orbit" then
        return Orbit.machines(self.object_name)
    end
    local all_productions = {}
    if self.lua_type == defines.mod.recipes.energy.name then
        all_productions[self.lua_prototype.name] = self.lua_prototype
    elseif self.lua_type == defines.mod.recipes.boiler.name then
        all_productions = Player.getBoilersForRecipe(self)
    else
        local recipe_ingredient_count = self:getIngredientCount()
        local all_ready = {}
        local categories = self:getAllCategories()
        local categories_machines = Player.getCategoriesMachines()
        for _, category in pairs(categories) do
            local productions = categories_machines[category]
            if productions ~= nil then
                for _, production in pairs(productions) do
                    if all_ready[production.name] == nil  then
                        local is_valid = false
                        local factory_prototype = EntityPrototype(production)
                        local factory_ingredient_count = factory_prototype:getIngredientCount()
                        --- check ingredient limitation
                        if factory_ingredient_count >= recipe_ingredient_count then
                            is_valid = true
                        end
                        --- check mineable require
                        if self.lua_prototype.name ~= nil and self.lua_type == defines.mod.recipes.resource.name then
                            local lua_entity_filter = Player.getEntityPrototype(self.lua_prototype.name)
                            if lua_entity_filter ~= nil then
                                if production.resource_categories ~= nil and not (production.resource_categories[lua_entity_filter.resource_category]) then
                                    is_valid = false
                                elseif lua_entity_filter.mineable_properties and lua_entity_filter.mineable_properties.required_fluid then
                                    local fluidboxes = factory_prototype:getFluidboxPrototypes()
                                    if #fluidboxes == 0 then
                                        is_valid = false
                                    end
                                end
                            end
                        end
                        --- check agricultural seed limitation
                        if is_valid and self.lua_type == defines.mod.recipes.agricultural.name then
                            local accepted_seeds = factory_prototype:native().accepted_seeds
                            if accepted_seeds ~= nil then
                                is_valid = false
                                for _, seed_name in pairs(accepted_seeds) do
                                    if seed_name == self.lua_prototype.name then
                                        is_valid = true
                                        break
                                    end
                                end
                            end
                        end
                        --- check offshore pump filter
                        if is_valid and self.lua_type == defines.mod.recipes.fluid.name then
                            local filter_name = Player.getOffshorePumpFilter(factory_prototype:native())
                            if filter_name ~= nil then
                                is_valid = filter_name == self.lua_prototype.name
                            else
                                is_valid = self.lua_prototype.is_tile_fluid == true
                            end
                        end
                        -- check fixed recipe
                        if is_valid and self.lua_type == defines.mod.recipes.recipe.name then
                            local fixed_recipe = factory_prototype:getFixedRecipe()
                            if fixed_recipe ~= nil  then
                                is_valid = self.lua_prototype.name == fixed_recipe.name
                            end
                        end
                        if is_valid == true then
                            table.insert(all_productions, production)
                            all_ready[production.name] = true
                        end
                    end
                end
            end
        end
    end
    return all_productions
end

-------------------------------------------------------------------------------
---Check if the machine can make the recipe
---@param machine_name string
---@return boolean
function RecipePrototype:isAllowedMachine(machine_name)
    if self.lua_prototype == nil then return false end
    for _, machine in pairs(self:getAllowedMachines()) do
        if machine.name == machine_name then return true end
    end
    return false
end

-------------------------------------------------------------------------------
---Check customized
---@param object table --prototype
---@return boolean
function RecipePrototype.isCustomized(object)
    if object == nil then return false end
    return object.name ~= nil and string.find(object.name, defines.mod.recipe_customized_prefix, 0, true) ~= nil
end

-------------------------------------------------------------------------------
---Try to find prototype
---@param object table --prototype
---@return RecipePrototype
function RecipePrototype.find(object)
    local object_name = nil
    if type(object) == "string" then
        object_name = object
    elseif object.name ~= nil then
        object_name = object.name
    end
    local lua_prototype = Player.getPlayerRecipe(object_name)
    local lua_type = defines.mod.recipes.recipe.name
    if lua_prototype == nil then
        lua_prototype = Player.getPlayerTechnology(object_name)
        lua_type = defines.mod.recipes.technology.name
    end
    if lua_prototype == nil then
        lua_prototype = Player.getEntityPrototype(object_name)
        lua_type = defines.mod.recipes.resource.name
    end
    if lua_prototype == nil then
        lua_prototype = Player.getFluidPrototype(object_name)
        lua_type = defines.mod.recipes.fluid.name
    end
    return RecipePrototype(lua_prototype, lua_type)
end

-------------------------------------------------------------------------------
---Return support factory
---@return boolean
function RecipePrototype:isSupportFactory()
    return self.is_support_factory
end

-------------------------------------------------------------------------------
---Return type Prototype
---@return string
function RecipePrototype:getType()
    return self.lua_type
end

-------------------------------------------------------------------------------
---Return Allowed Effects
---@return table
function RecipePrototype:getAllowedEffects()
    if self.lua_prototype == nil then return {} end
    if self.lua_prototype.object_name == "LuaTechnologyPrototype" then return {} end
    return self.lua_prototype.allowed_effects
end

-------------------------------------------------------------------------------
---Return Allowed Effects
---@return table | nil
function RecipePrototype:getAllowedEffectMessage(effect_name)
    if self.lua_prototype == nil then return nil end
    if self.lua_prototype.object_name == "LuaTechnologyPrototype" then return nil end
    if self.lua_prototype.effect_limitation_messages ~= nil then
        local message_name = string.format("allow_%s_message", effect_name)
        local effect_limitation_messages = self.lua_prototype.effect_limitation_messages
        return effect_limitation_messages[message_name]
    else
        local message_name = string.format("item-limitation.%s-effect", effect_name)
        return {message_name}
    end
    return nil
end

-------------------------------------------------------------------------------
---Return Allowed Module Categories
---@return table
function RecipePrototype:getAllowedModuleCategories()
    if self.lua_prototype == nil then return nil end
    if self.lua_prototype.object_name == "LuaTechnologyPrototype" then return nil end
    return self.lua_prototype.allowed_module_categories
  end

  -------------------------------------------------------------------------------
---Return if recipe void ingredient
---for flare stack/clarifier ect...
---@return boolean
function RecipePrototype:isVoid()
    if self.is_voider == nil then self:getProducts() end
    return self.is_voider
end

-------------------------------------------------------------------------------
---Return category of Prototype
---@return string | nil
function RecipePrototype:getCategory()
    if self.lua_prototype ~= nil then
        local categories = self:getAllCategories()
        if table.size(categories) == 0 then return "crafting" end
        local index = next(categories, nil)
        return categories[index]
    end
    return nil
end

-------------------------------------------------------------------------------
---Return category used to save the default factory and beacons
---Pumping and mining are split because their recipes do not share the same machines
---@return string
function RecipePrototype:getDefaultCategory()
    local category = self:getCategory()
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.fluid.name then
            return string.format("%s/%s", category, self.lua_prototype.name)
        elseif self.lua_type == defines.mod.recipes.resource.name then
            local resource = Player.getEntityPrototype(self.lua_prototype.name)
            return string.format("%s/%s", category, resource.resource_category)
        end
    end
    return category
end

-------------------------------------------------------------------------------
---Return additonnal categories of Prototype
---@return {[uint]:string}
function RecipePrototype:getAllCategories()
    if self.lua_prototype ~= nil then
        if self.lua_prototype.type == "recipe" then
            return self.lua_prototype.categories or {"crafting"}
        else
            if defines.mod.recipes[self.lua_type] ~= nil and defines.mod.recipes[self.lua_type].category ~= nil then
                return {defines.mod.recipes[self.lua_type].category}
            end
            return {self.lua_prototype.category}
        end
    end
    return {}
end

-------------------------------------------------------------------------------
---Return products array of Prototype (duplicates are combined into one entry)
---@param factory table
---@return table
function RecipePrototype:getProducts(factory)
    local raw_products = self:getRawProducts(factory)
    ---if recipe is a voider
    if #raw_products == 1 and Product(raw_products[1]):getElementAmount() == 0 then
        self.is_voider = true
        return {}
    else
        self.is_voider = false
    end
    local factory_prototype = EntityPrototype(factory)
    local energy_type = factory_prototype:getEnergyTypeInput()

    if self.lua_type == defines.mod.recipes.energy.name then
        if factory_prototype:getType() == "generator" then
            if energy_type == "fluid" then
                local spent_value = 1
                local spent_fluid =  factory_prototype:getSpentFluid()
                if spent_fluid ~= nil then
                    spent_value = spent_value - spent_fluid.amount
                end
                local fluid_fuel = factory_prototype:getFluidConsumptionFilter()
                local fluid_product = factory_prototype:getFluidProductionFilter()
                if fluid_product ~= nil then
                    local amount = factory_prototype:getFluidConsumption()
                    local factor = self:getEnergy()
                    local ratio = fluid_fuel.heat_capacity / fluid_product.heat_capacity
                    local fluid_product = { name = fluid_product.name, type = "fluid", amount = amount * factor * spent_value * ratio,
                        temperature = fluid_product.max_temperature }
                    table.insert(raw_products, fluid_product)
                end
            end
        end
    end

    local lua_products = {}
    for index, raw_product in pairs(raw_products) do
        local product_id = raw_product.type .. "/" .. raw_product.name
        if raw_product.temperature then
            product_id = product_id .. "#" .. raw_product.temperature
        end
        if lua_products[product_id] ~= nil then
            ---make a new product table for the combined result
            ---combine product amounts, averaging in variable and probabilistic outputs
            local amount_a = Product(lua_products[product_id]):getElementAmount()
            local amount_b = Product(raw_product):getElementAmount()
            lua_products[product_id] = { type = raw_product.type, name = raw_product.name, amount = amount_a + amount_b }
        else
            lua_products[product_id] = raw_product
        end
        if self.lua_type == defines.mod.recipes.burnt.name and raw_product.type == "item" then
            local item = ItemPrototype(raw_product.name)
            local burnt_result = item:getBurntResult()
            if burnt_result ~= nil then
                local burnt_id = burnt_result.type .. "/" .. burnt_result.name
                lua_products[burnt_id] = { type = burnt_result.type, name = burnt_result.name,
                    amount = lua_products[product_id].amount }
            end
        end
        if factory ~= nil and factory_prototype:getType() == defines.mod.recipes.boiler.name then
            local fluid_name = "steam"
            local fluid_production = factory_prototype:getFluidProductionFilter()
            if fluid_production ~= nil and fluid_production.name ~= nil then
                fluid_name = fluid_production.name
            end
            if lua_products[product_id] ~= nil and fluid_name == raw_product.name then
                local amount = factory_prototype:getFluidProductionOfBoiler()
                lua_products[product_id].amount = amount
                lua_products[product_id].temperature = factory_prototype:getTargetTemperature()
            end
        end
        lua_products[product_id].index = index
    end

    ---convert map to array
    local raw_products = {}
    for _, lua_product in pairs(lua_products) do
        table.insert(raw_products, lua_product)
    end

    if self.lua_type == defines.mod.recipes.energy.name then
        if factory_prototype:getType() == "reactor" then
            local bonus = factory_prototype:getNeighbourBonus()
            for _, raw_product in pairs(raw_products) do
                if raw_product.name == "steam-heat" then
                    raw_product.amount = raw_product.amount * (1 + bonus)
                end
            end
        end
    end

    ---insert burnt
    if factory ~= nil and factory_prototype:getEnergyType() == "burner" then
        local energy_prototype = factory_prototype:getEnergySource()
        if energy_prototype ~= nil and energy_prototype:getFuelCount() ~= nil then
            local fuel_count = energy_prototype:getFuelCount()
            if fuel_count ~= nil and fuel_count.type == "item" then
                local item = ItemPrototype(fuel_count.name)
                local burnt_result = item:getBurntResult()
                if burnt_result ~= nil then
                    local factor = 1
                    if self.lua_type ~= defines.mod.recipes.energy.name then
                        local consumption_effect = 1
                        if factory.effects ~= nil then
                            consumption_effect = 1 + (factory.effects.consumption or 0)
                        end
                        factor = self:getEnergy(factory) * consumption_effect / factory.speed
                    end
                    table.insert(raw_products,
                        { type = burnt_result.type, name = burnt_result.name, amount = fuel_count.count * factor,
                            catalyst_amount = fuel_count.count * factor, burnt = true })
                end
            end
        end
    end
    return raw_products
end

-------------------------------------------------------------------------------
---Return products array of Prototype
---@param recipe_data RecipeData
---@return table
function RecipePrototype:getQualityProducts(recipe_data)
    local factory = recipe_data ~= nil and recipe_data.factory or nil
    local beacons = recipe_data ~= nil and recipe_data.beacons or nil
    local quality = recipe_data ~= nil and recipe_data.quality or nil
    if self.lua_type == "orbit" then
        if self.lua_prototype == nil then
            return {}
        end
        local products = self:getProducts(factory)
        for _, product in pairs(products) do
            if product.burnt == true then
                product.quality = factory.fuel_quality or "normal"
            else
                product.quality = quality or "normal"
            end
        end
        return products
    end
    local raw_products = self:getProducts(factory)
    if quality == nil then
        quality = "normal"
    end
    -- can't do use greater quality
    if self.is_support_quality == false then
        quality = "normal"
    end

    local quality_effect = 0 
    if factory ~= nil and factory.effects ~= nil then
        quality_effect = factory.effects.quality or 0
    end

    -- insert all in quality_products to group item with their quality chain
    local quality_products = {}
    for _, raw_product in pairs(raw_products) do
        if raw_product.type == "item" then 
            -- Quality from recipe
            local lua_quality = Player.getQualityPrototype(quality)
            local quality_max = Player.getQualityPrototype(raw_product.quality_max)
            if raw_product.burnt == true then
                -- fuel burnt
                lua_quality = Player.getQualityPrototype(factory.fuel_quality or "normal")
            elseif self.lua_type == defines.mod.recipes.recipe.name and raw_product.index ~= nil and self.is_customized == false then
                -- Min quality of product
                lua_quality = self.lua_prototype.get_product_quality(raw_product.index, quality)
            end
            -- not chain probability for fuel
            if quality_effect > 0 and raw_product.burnt ~= true then
                -- Compute quality chain
                local probability_results = ModelCompute.computeQualityProbability(lua_quality, quality_effect, quality_max)
                if probability_results ~= nil then
                    for key, probability_result in spairs(probability_results, function(t, a, b) return t[b]["level"] > t[a]["level"] end) do
                        local quality_product = Product(raw_product):clone()
                        if self.lua_type == defines.mod.recipes.spoiling.name then
                            quality_product.quality = ItemPrototype({name = self.lua_prototype.name, quality = probability_result.name}):getSpoilQuality()
                        else
                            quality_product.quality = probability_result.name
                        end
                        quality_product.quality_probality = probability_result.probability
                        table.insert(quality_products, quality_product)
                    end
                else
                    -- It's must be never go here
                    raw_product.quality = lua_quality.name
                    table.insert(quality_products, raw_product)
                end
            else
                -- Insert minal quality product
                raw_product.quality = lua_quality.name
                table.insert(quality_products, raw_product)
            end
        else
            -- Insert product without quality
            table.insert(quality_products, raw_product)
        end
    end
    return quality_products
end

-------------------------------------------------------------------------------
---Return ingredients array of Prototype
---@param recipe_data RecipeData
---@param with_energy? boolean
---@return table
function RecipePrototype:getQualityIngredients(recipe_data, with_energy)
    local factory = recipe_data ~= nil and recipe_data.factory or nil
    local beacons = recipe_data ~= nil and recipe_data.beacons or nil
    local quality = recipe_data ~= nil and recipe_data.quality or nil
    if self.lua_type == "orbit" then
        local ingredients = self:getIngredients(factory, beacons)
        if ingredients[1] ~= nil then
            ingredients[1].quality = quality or "normal"
        end
        for _, ingredient in pairs(ingredients) do
            if ingredient.burnt == true and ingredient.type == "item" then
                ingredient.quality = factory.fuel_quality or "normal"
            end
        end
        return ingredients
    end
    local raw_ingredients = self:getIngredients(factory, beacons, with_energy)
    for _, raw_ingredient in pairs(raw_ingredients) do
        if raw_ingredient.type == "item" then
            if self.is_support_fuel_quality == true and raw_ingredient.burnt == true then
                raw_ingredient.quality = factory.fuel_quality or "normal"
            elseif self.lua_type == defines.mod.recipes.recipe.name and self.is_customized == false then
                raw_ingredient.quality = self.lua_prototype.get_ingredient_quality(raw_ingredient.index, quality).name
            elseif self.is_support_quality == true then
                raw_ingredient.quality = quality
            end
        end
    end
    return raw_ingredients
end

-------------------------------------------------------------------------------
---Return products array of Prototype (may contain duplicate products)
---@param factory table
---@return table
function RecipePrototype:getRawProducts(factory)
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.energy.name then
            return self:getEnergyProducts(factory)
        elseif self.lua_type == defines.mod.recipes.technology.name then
            return { { name = self.lua_prototype.name, type = "technology", amount = 1 } }
        else
            return self.lua_prototype.products
        end
    end
    return {}
end

-------------------------------------------------------------------------------
---Return products array of Prototype (may contain duplicate products)
---@param factory table
---@return table
function RecipePrototype:getEnergyProducts(factory)
    if self.lua_prototype ~= nil then
        local products = {}
        local prototype
        if factory ~= nil then
            prototype = EntityPrototype(factory)
        else
            prototype = EntityPrototype(self.lua_prototype.name)
        end
        local prototype_type = prototype:getType()
        if prototype_type == "solar-panel" or prototype_type == "electric-energy-interface" then
            local amount = prototype:getEnergyProduction()
            if amount > 0 then
                local product = { name = "energy", type = "energy", amount = amount }
                table.insert(products, product)
            end
        elseif prototype_type == "accumulator" then
            local energy_prototype = prototype:getEnergySource()
            local capacity = energy_prototype:getBufferCapacity()
            ---vanilla day=25000,dusk=5000,night=2500,dawn=5000
            local day, dusk, night, dawn = Player.getGameDay()
            local t1 = day - dusk - night - dawn
            local t2 = night
            local t3 = (dusk + dawn) / 2
            local T = day
            ---E_acc = P * (t2 + t2 + 2 * (t3 * P/P')) / 2 = P * (t2 + t3*P/P')
            ---P' = P * T / (t1 + t3)
            ---@see https://forums.factorio.com/viewtopic.php?f=5&t=5594
            local R = 60 / (t2 + t3 * (t1 + t3) / T)
            local amount = capacity * R

            local product = { name = "energy", type = "energy", amount = amount }
            table.insert(products, product)
        elseif prototype_type == "generator" or prototype_type == "burner-generator" then
            local amount = prototype:getEnergyProduction()
            local product = { name = "energy", type = "energy", amount = amount }
            table.insert(products, product)
        elseif prototype_type == "reactor" then
            local amount = prototype:getEnergyProduction()
            local product = { name = "steam-heat", type = "energy", amount = amount }
            table.insert(products, product)
        elseif prototype_type == "fusion-reactor" then
            local fluid_name = "fusion-plasma"
            local fluid_production = prototype:getFluidProductionFilter()
            if fluid_production ~= nil and fluid_production.name ~= nil then
                fluid_name = fluid_production.name
            end
            if fluid_name ~= nil then
                local amount = prototype:getFluidProductionFusionReactor()
                local product = { name = fluid_name, type = "fluid", amount = amount }
                table.insert(products, product)
            end
        elseif prototype_type == "fusion-generator" then
            -- value per tick
            local amount = prototype:getMaxEnergyProduction() * 60
            local product = { name = "energy", type = "energy", amount = amount }
            table.insert(products, product)

            if prototype_type == "fusion-generator" then
                local fluid_name = "fluoroketone-hot"
                local fluid_consumption = prototype:getFluidProductionFilter()
                if fluid_consumption ~= nil and fluid_consumption.name ~= nil then
                    fluid_name = fluid_consumption.name
                end
                if fluid_name ~= nil then
                    local amount = prototype:getFluidConsumptionFusionGenerator()
                    local ingredient = { name = fluid_name, type = "fluid", amount = amount }
                    table.insert(products, ingredient)
                end
            end
        end
        return products
    end
    return {}
end

-------------------------------------------------------------------------------
---Return products array of Prototype (may contain duplicate products)
---@param factory FactoryData
---@return table
function RecipePrototype:getRawIngredients(factory)
    if self.lua_type == "orbit" then
        if self.lua_prototype == nil then
            return {}
        end
        return Orbit.ingredients(self.object_name, factory)
    end
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.technology.name then
            return self.lua_prototype.research_unit_ingredients
        elseif self.lua_type == defines.mod.recipes.energy.name then
            local ingredients = {}
            local prototype
            if factory ~= nil then
                prototype = EntityPrototype(factory)
            else
                prototype = EntityPrototype(self.lua_prototype.name)
            end
            local prototype_type = prototype:getType()

            if prototype_type == "accumulator" then
                local energy_prototype = prototype:getEnergySource()
                local capacity = energy_prototype:getBufferCapacity()
                ---vanilla day=25000,dusk=5000,night=2500,dawn=5000
                local day, dusk, night, dawn = Player.getGameDay()
                local t1 = day - dusk - night - dawn
                local t2 = night
                local t3 = (dusk + dawn) / 2
                local T = day
                ---E_acc = P * (t2 + t2 + 2 * (t3 * P/P')) / 2 = P * (t2 + t3*P/P')
                ---P' = P * T / (t1 + t3)
                ---@see https://forums.factorio.com/viewtopic.php?f=5&t=5594
                local R = 60 / (t2 + t3 * (t1 + t3) / T)
                local amount = capacity * R * T / (t1 + t3)
                local ingredient = { name = "energy", type = "energy", amount = amount }
                table.insert(ingredients, ingredient)
            end

            local energy_type = prototype:getEnergyTypeInput()
            if prototype_type  ~= "accumulator" and energy_type == "electric" then
                local amount = prototype:getEnergyConsumption()
                if amount > 0 then
                    local ingredient = { name = "energy", type = "energy", amount = amount }
                    table.insert(ingredients, ingredient)
                end
            elseif energy_type == "heat" then
                local amount = prototype:getEnergyConsumption()
                local ingredient = { name = "steam-heat", type = "energy", amount = amount }
                table.insert(ingredients, ingredient)
            end

            if prototype_type == "fusion-reactor" then
                local fluid_name = "fluoroketone-cold"
                local fluid_production = prototype:getFluidConsumptionFilter()
                if fluid_production ~= nil and fluid_production.name ~= nil then
                    fluid_name = fluid_production.name
                end
                if fluid_name ~= nil then
                    local amount = prototype:getFluidProductionFusionReactor()
                    local product = { name = fluid_name, type = "fluid", amount = amount }
                    table.insert(ingredients, product)
                end
                local amount = prototype:getEnergyConsumption()
                if amount > 0 then
                    local ingredient = { name = "energy", type = "energy", amount = amount }
                    table.insert(ingredients, ingredient)
                end
            end

            if prototype_type == "fusion-generator" then
                local fluid_name = "fusion-plasma"
                local fluid_consumption = prototype:getFluidConsumptionFilter()
                if fluid_consumption ~= nil and fluid_consumption.name ~= nil then
                    fluid_name = fluid_consumption.name
                end
                if fluid_name ~= nil then
                    local amount = prototype:getFluidConsumptionFusionGenerator()
                    local ingredient = { name = fluid_name, type = "fluid", amount = amount }
                    table.insert(ingredients, ingredient)
                end
            end

            return ingredients
        else
            return self.lua_prototype.ingredients
        end
    end
    return {}
end

-------------------------------------------------------------------------------
---Return solid ingredient number of Prototype
---@return number
function RecipePrototype:getIngredientCount()
    local count = 0
    local ingredients = self:getIngredients()
    if self.lua_prototype ~= nil and ingredients ~= nil then
        for _, lua_ingredient in pairs(ingredients) do
            if Product(lua_ingredient):getType() == "item" then
                count = count + 1
            end
        end
    end
    return count
end

function RecipePrototype:getRocketPenalty(factory)
    local factory_prototype = EntityPrototype(factory)
    local rocket_prototype = factory_prototype:native()
    local energy = RecipePrototype:getRocketRecipeEnergy(rocket_prototype.fixed_recipe)
    local factory_speed = factory.speed_total
    local cycles_time = energy * rocket_prototype.rocket_parts_required / factory_speed
    cycles_time = cycles_time / (1 + factory.effects.productivity)
    local total_time = defines.constant.rocket_deploy_delay + cycles_time 
    local factor = cycles_time / total_time
    return factor
end

function RecipePrototype:getRocketEnergy(factory)
    local factory_prototype = EntityPrototype(factory)
    local rocket_prototype = factory_prototype:native()
    local energy = RecipePrototype:getRocketRecipeEnergy(rocket_prototype.fixed_recipe)
    local rocket_energy = energy * rocket_prototype.rocket_parts_required
    return rocket_energy
end
function RecipePrototype:getRocketRecipeEnergy(recipe)
    local energy = 1
    if recipe ~= nil then
        local rocket_part_prototype = RecipePrototype(recipe):native()
        energy = rocket_part_prototype.energy
    end
    return energy
end
-------------------------------------------------------------------------------
---Return ingredients array of Prototype
---@param factory? FactoryData
---@param beacons? {[uint] : BeaconData}
---@param with_energy? boolean
---@return table
function RecipePrototype:getIngredients(factory, beacons, with_energy)
    local raw_ingredients = self:getRawIngredients(factory)
    if self.lua_prototype ~= nil and factory ~= nil then
        local factory_prototype = EntityPrototype(factory)
        local energy_prototype = factory_prototype:getEnergySource()
        local energy_type = factory_prototype:getEnergyTypeInput()

        if factory_prototype:getType() == "offshore-pump" then
            return {}
        end

        if self.lua_type == defines.mod.recipes.boiler.name then
            local fluid_name = "water"
            local fluid_consumption = factory_prototype:getFluidConsumptionFilter()
            if fluid_consumption ~= nil and fluid_consumption.name ~= nil then
                fluid_name = fluid_consumption.name
            end
            if fluid_name ~= nil then
                local amount = factory_prototype:getFluidConsumptionOfBoiler()
                local ingredient = { name = fluid_name, type = "fluid", amount = amount }
                raw_ingredients = {}
                table.insert(raw_ingredients, ingredient)
            end
        end

        if self.lua_type == defines.mod.recipes.rocket.name then
            -- if allready added, skip
            if self.is_appended == nil then
                local rocket_prototype = factory_prototype:native()
                -- fixed_recipe is a recipe not the name
                if rocket_prototype.fixed_recipe then
                    local rocket_part_prototype = rocket_prototype.fixed_recipe
                    local ingredients = rocket_part_prototype.ingredients
                    for _, ingredient in pairs(ingredients) do
                        ingredient.amount = ingredient.amount * rocket_prototype.rocket_parts_required
                        table.insert(raw_ingredients, ingredient)
                    end
                end
            end
            self.is_appended = true
        elseif self.lua_type ~= defines.mod.recipes.energy.name then
            local consumption_effect = 1
            local factory_speed = 1
            if factory ~= nil then
                if factory.effects ~= nil then
                    consumption_effect = 1 + (factory.effects.consumption or 0)
                end
                factory_speed = factory.speed or 1
                if factory_speed == 0 then
                    factory_speed = 1
                end
            end
            ---recipe
            if energy_type == "burner" then
                if energy_prototype ~= nil and energy_prototype:getFuelCount() ~= nil then
                    local fuel_count = energy_prototype:getFuelCount()
                    local factor = self:getEnergy(factory) * consumption_effect / factory_speed
                    local burner_ingredient = { name = fuel_count.name, type = fuel_count.type,
                        amount = fuel_count.count * factor, burnt = true }
                    table.insert(raw_ingredients, burner_ingredient)
                    if fuel_count.type == "item" then
                        self.is_support_fuel_quality = true
                    end
                end
            elseif energy_type == "heat" then
                local amount = factory_prototype:getEnergyConsumption()
                local factor = self:getEnergy(factory) * consumption_effect / factory_speed
                local ingredient = { name = "steam-heat", type = "energy", amount = amount * factor }
                table.insert(raw_ingredients, ingredient)
            elseif energy_type == "fluid" then
                local fluid_fuel = factory_prototype:getFluidFuelPrototype()
                if fluid_fuel ~= nil and fluid_fuel:native() ~= nil then
                    local amount = factory_prototype:getFluidConsumption()
                    local factor = self:getEnergy(factory) * consumption_effect / factory_speed
                    local burner_ingredient = { name = fluid_fuel:native().name, type = "fluid", amount = amount * factor,
                        burnt = true, temperature = fluid_fuel.temperature }
                    table.insert(raw_ingredients, burner_ingredient)
                end
            end

        else
            ---recipe energy
            if energy_type == "burner" then
                if energy_prototype ~= nil and energy_prototype:getFuelCount() ~= nil then
                    local fuel_count = energy_prototype:getFuelCount()
                    local factor = self:getEnergy()
                    local burner_ingredient = { name = fuel_count.name, type = fuel_count.type,
                        amount = fuel_count.count * factor, burnt = true }
                    table.insert(raw_ingredients, burner_ingredient)
                end
            elseif energy_type == "fluid" then
                local fluid_fuel = factory_prototype:getFluidFuelPrototype()
                if fluid_fuel ~= nil and fluid_fuel:native() ~= nil then
                    local amount = factory_prototype:getFluidConsumption()
                    local factor = self:getEnergy()
                    local burner_ingredient = { name = fluid_fuel:native().name, type = "fluid", amount = amount * factor,
                        burnt = true, temperature = fluid_fuel.temperature }
                    table.insert(raw_ingredients, burner_ingredient)
                end
            end
        end
        if with_energy == true and energy_type == "electric" and beacons ~= nil then
            local factory_energy = factory.energy / factory.speed
            local factor = self:getEnergy(factory)
            local beacon_energy = 0
            for _, beacon in pairs(beacons) do
                if Model.countModulesModel(beacon) > 0 then
                    local variant = beacon.per_factory or 0
                    beacon_energy = beacon_energy + beacon.energy * variant / factory.speed
                end
            end
            local product = { name = "energy", type = "energy", amount = (factory_energy + beacon_energy) * factor }
            table.insert(raw_ingredients, product)
        end
    end
    for index, raw_ingredient in pairs(raw_ingredients) do
        raw_ingredient.index = index
    end
    return raw_ingredients
end

-------------------------------------------------------------------------------
---Return energy of Prototype
---@param factory? table
---@return number
function RecipePrototype:getEnergy(factory)
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.energy.name then
            return 1
        elseif self.lua_type == defines.mod.recipes.technology.name then
            return self.lua_prototype.research_unit_energy / 60
        elseif self.lua_type == "orbit" then
            return Orbit.energy(self.object_name, factory)
        elseif self.lua_type == defines.mod.recipes.rocket.name then
            return self:getRocketEnergy(factory)
        elseif self.lua_type == defines.mod.recipes.resource.name then
            local recipe_prototype = EntityPrototype(self.lua_prototype.name)
            local mining_time = recipe_prototype:getMineableMiningTime()
            return mining_time
        else
            return self.lua_prototype.energy
        end
    end
    return 0
end

-------------------------------------------------------------------------------
---Return maximum_productivity of Prototype
---@return number
function RecipePrototype:getMaximumProductivity()
    if self.lua_type == defines.mod.recipes.technology.name then
        return 3
    end
    if self.lua_prototype ~= nil then
        return self.lua_prototype.maximum_productivity or 3
    end
    return 3
end

-------------------------------------------------------------------------------
---Return enable of Prototype
---@return boolean
function RecipePrototype:getEnabled()
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.recipe.name or self.lua_type == defines.mod.recipes.burnt.name then
            local lua_recipe = Player.getPlayerRecipe(self.lua_prototype.name)
            if lua_recipe == nil then return false end
            return lua_recipe.enabled
        elseif self.lua_type == defines.mod.recipes.resource.name or self.lua_type == defines.mod.recipes.fluid.name then
            return self.lua_prototype.enabled
        elseif self.lua_type == defines.mod.recipes.technology.name then
            return true
        end
    end
    return true
end

-------------------------------------------------------------------------------
---Return unlock of Prototype
---@return boolean
function RecipePrototype:getUnlock()
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.recipe.name or self.lua_type == defines.mod.recipes.burnt.name then
            local unlock_recipes = Cache.getData("other", "unlock_recipes") or {}
            return unlock_recipes[self.lua_prototype.name]
        end
        return true
    end
    return false
end

-------------------------------------------------------------------------------
---Return hidden of Prototype
---@return boolean
function RecipePrototype:getHidden()
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.recipe.name or self.lua_type == defines.mod.recipes.burnt.name 
        or self.lua_type == defines.mod.recipes.resource.name or self.lua_type == defines.mod.recipes.energy.name then
            return self.lua_prototype.hidden
        elseif self.lua_type == defines.mod.recipes.technology.name then
            return false
        elseif self.lua_type == defines.mod.recipes.fluid.name then
            local fluid = Player.getFluidPrototype(self.lua_prototype.name)
            if fluid ~= nil then
                return fluid.hidden
            end
            return false
        elseif self.lua_type == defines.mod.recipes.boiler.name then
            for _, entity in pairs(Player.getBoilersForRecipe(self.lua_prototype.name)) do
                return false
            end
            return false
        end
    end
    return false
end

-------------------------------------------------------------------------------
---Return hidden player crafting of Prototype
---@return boolean
function RecipePrototype:getHiddenPlayerCrafting()
    if self.lua_prototype ~= nil then
        if self.lua_type == defines.mod.recipes.recipe.name or self.lua_type == defines.mod.recipes.burnt.name then
            return self.lua_prototype.hidden_from_player_crafting
        else
            return false
        end
    end
    return false
end

-------------------------------------------------------------------------------
---Return emissions multiplier of Prototype
---@return number
function RecipePrototype:getEmissionsMultiplier()
    if self.lua_prototype ~= nil then
        local prototype = Player.getRecipe(self.lua_prototype.name)
        if prototype == nil then return 1 end
        return prototype.emissions_multiplier or 1
    end
    return 1
end

-------------------------------------------------------------------------------
---Return true if result item has a burnt result
---@return boolean
function RecipePrototype:getHasBurntResult()
    if self.lua_prototype ~= nil then
        for key, raw_product in pairs(self:getRawProducts(self.lua_prototype)) do
            local product = Product(raw_product)
            if product:hasBurntResult() == true then
                return true
            end
        end
    end
    return false
end

---@return any, string
function RecipePrototype:getCustomizedIcon()
    local icon_name = {type="virtual", name="signal-no-entry"}
    local icon_type = "signal"
    if self.lua_prototype ~= nil then
        local _,product = next(self.lua_prototype.products)
        local _,ingredient = next(self.lua_prototype.ingredients)
        if product ~= nil then
            icon_name = product.name
            icon_type = product.type
        elseif ingredient ~= nil  then
            icon_name = ingredient.name
            icon_type = ingredient.type
        end
    end
    return icon_name, icon_type
end

---@return string, string
function RecipePrototype:getIcon()
    if self.lua_prototype == nil then return "utility","warning_icon" end
    local icon_name = self.lua_prototype.name
    local icon_type = self.lua_type
    
    if self.lua_type == defines.mod.recipes.recipe.name then
        if self.is_customized then
            icon_name, icon_type = self:getCustomizedIcon()
        else
            icon_type = "recipe"
        end
    elseif self.lua_type == defines.mod.recipes.burnt.name then
        if self.is_customized then
            icon_name, icon_type = self:getCustomizedIcon()
        else
            icon_type = "recipe"
        end
    elseif self.lua_type == defines.mod.recipes.resource.name then
        icon_type = "entity"
    elseif self.lua_type == defines.mod.recipes.rocket.name or self.lua_type == defines.mod.recipes.orbit.name then
        icon_type = "item"
    elseif self.lua_type == defines.mod.recipes.energy.name then
        icon_type = "entity"
    elseif self.lua_type == defines.mod.recipes.boiler.name then
        icon_type = "fluid"
        icon_name = self.output_fluid_name
    elseif self.lua_type == defines.mod.recipes.agricultural.name then
        icon_type = "item"
    elseif self.lua_type == defines.mod.recipes.spoiling.name then
        icon_type = "item"
    elseif self.lua_type == defines.mod.recipes.constant.name then
        icon_name, icon_type = self:getCustomizedIcon()
    elseif self.is_customized then
        icon_name, icon_type = self:getCustomizedIcon()
    end

    return icon_type, icon_name
end