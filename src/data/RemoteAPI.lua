---
---Description of the module.
---@class RemoteAPI
local RemoteAPI = {
  ---single-line comment
  classname = "HMRemoteAPI"
}

-------------------------------------------------------------------------------
---Open the production panel on a model for a connected player,
---as if the player had picked the model in the model list
---The model must be one the player's model list shows (own, shared, or all for an admin with display_all_sheet)
---@param player_id string|uint --player name or index
---@param model_id string
---@return table --{ ok = true } or { ok = false, error = message }
local function open_model(player_id, model_id)
    local player = game.get_player(player_id or "")
    if player == nil or not player.valid then
        return { ok = false, error = "No player " .. tostring(player_id) }
    end
    if not player.connected then
        return { ok = false, error = player.name .. " is not in the game" }
    end
    if storage.models == nil or storage.models[model_id or ""] == nil then
        return { ok = false, error = "No model " .. tostring(model_id) }
    end
    local previous = Player.native()
    Player.set(player)
    local ok, result = pcall(function()
        if Model.getModels()[model_id] == nil then
            return model_id .. " is not in " .. player.name .. "'s model list"
        end
        -- views are bound on the first GUI event of a session (Controller:prepare), bind them if not done yet
        Controller:getViews()
        -- same event as the model list button, opens the main panel if it is closed
        Controller:send("on_gui_open", { name = "OPEN", player_index = player.index, tick = game.tick, item1 = model_id }, "HMProductionPanel")
        if not Controller:isOpened() then
            return "The main panel did not open"
        end
    end)
    Player.set(previous)
    if not ok then
        return { ok = false, error = "Helmod error: " .. tostring(result) }
    end
    if result ~= nil then
        return { ok = false, error = result }
    end
    return { ok = true }
end

-------------------------------------------------------------------------------
---Expose
function RemoteAPI.expose()
    remote.add_interface("helmod_interface", {
        get_models = function() return storage.models end,
        get_recipe = function(recipe)
            recipe.products = {}
            recipe.ingredients = {}
            local prototype = RecipePrototype(recipe)
            for _, lua_product in pairs(prototype:getQualityProducts(recipe)) do
                local product_prototype = Product(lua_product)
                local product = product_prototype:clone()
				product.count = product_prototype:countProduct(recipe)
				product.count_limit = product_prototype:countLimitProduct(recipe)
				product.count_deep = product_prototype:countDeepProduct(recipe)
                table.insert(recipe.products, product)
            end
            for _, lua_ingredient in pairs(prototype:getQualityIngredients(recipe)) do
                local ingredient_prototype = Product(lua_ingredient)
                local ingredient = ingredient_prototype:clone()
				ingredient.count = ingredient_prototype:countIngredient(recipe)
				ingredient.count_limit = ingredient_prototype:countLimitIngredient(recipe)
				ingredient.count_deep = ingredient_prototype:countDeepIngredient(recipe)
                table.insert(recipe.ingredients, ingredient)
            end
            return recipe
        end,
        open_model = open_model
    })
end

RemoteAPI.expose()