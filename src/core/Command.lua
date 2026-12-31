---
-- Description of the module.
-- @class Command
--
local Command = {
    -- single-line comment
    classname = "HMCommand"
}

-------------------------------------------------------------------------------
-- Start
--
function Command.start()
    commands.add_command("helmod", {"helmod-messages.command-help"}, Command.run)
end

-------------------------------------------------------------------------------
-- Run
--
function Command.run(event)
    -- do nothing
end

-------------------------------------------------------------------------------
-- Parse
--
-- @param event table
--
function Command.parse(event)
    if event.command == "helmod" then
        if event.parameters == "" then
            Command.help()
        else
            Command.execute(event.parameters)
        end
    end
end

function Command.help()
    local commands = Command.initialize()
    local names = {}
    for _, cmd in pairs(commands) do
        table.insert(names, cmd.name)
    end
    Player.print({"helmod-messages.valid-arguments", table.concat(names, " | ")})
end

function Command.execute(parameters)
    local commands = Command.initialize()
    local cmd = commands[string.lower(parameters)]
    if cmd ~= nil then
        cmd.action();
    else
        Command.help()
    end
end

function Command.initialize()
    local commands = {}
    commands["close"] = {
        name = "CloseUI",
        description = {"helmod-messages.close-help"},
        action = function()
            for _, location in pairs({ "top", "left", "center", "screen", "goal" }) do
                for _, element in pairs(Player.getGui(location).children) do
                    if element.get_mod() == "helmod" and element.name ~= "mod_gui_top_frame" then
                        element.destroy()
                    end
                end
            end
            Player.print({"helmod-messages.closed"})
        end
    }
    commands["resetuserall"] = {
        name = "ResetUserAll",
        description = {"helmod-messages.reset-all-help"},
        action = function()
            User.resetAll()
            Player.print({"helmod-messages.reset-all"})
        end
    }
    commands["resetuser"] = {
        name = "ResetUser",
        description = {"helmod-messages.reset-user-help"},
        action = function()
            User.reset()
            Player.print({"helmod-messages.reset-user"})
        end
    }
    commands["resetuserexplorer"] = {
        name = "ResetUserExplorer",
        description = {"helmod-messages.reset-explorer-help"},
        action = function()
            User.setParameter("explore_recipe", nil)
            User.setParameter("explore_recipe_id", nil)
            Player.print({"helmod-messages.reset-explorer"})
        end
    }
    return commands
end

return Command
