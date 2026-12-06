--[[ Rubberduck TTS Framework - module core
Essential helpers all other modules build on: nested table access (setTable/getTable), preferences (prefsRTF),
persistent data (saved with the game), the save/load hook list (onSaveLoadFuncsRTF), parameter normalization
(argsRTF) and exceptions (collected notes and errors). Documentation: docs/core.md
Included into a game's Global script with:  -- include "core"
A function the Global script defines itself (e.g. its own onLoad) wins over the one here; see INCLUDE.md.
--]]

--==== Member variables ====--
prefsRTF = prefsRTF or {}                                   -- user settings: prefsRTF.<function>.<parameter>
persistentDataRTF = persistentDataRTF or {}                 -- the default persistent table (survives save and load)
persistentDataVarsRTF = {"persistentDataRTF"}               -- names of all variables saved with the game
onSaveLoadFuncsRTF = {order = {persistent = 0}}             -- .<name> = function(event) ... end; .order.<name> = number
exceptionsRTF = {}                                          -- the exceptions collected since the last clearExceptions()
exceptionTypesRTF = {                                       -- per type: severity (the higher the worse), title and color of its message
    error = {severity = 2, title = "Error", color = {0.8, 0.4, 0.4, 0.99}},
    note  = {severity = 1, title = "Note",  color = {0.8, 0.8, 0.3, 0.99}},
    info  = {severity = 0, title = "Info"},
}
showExceptionRTF = nil                                      -- function(entry) that shows an exception; set with regShowException

--==== Nested tables ====--

--[[ The key list for setTable/getTable: a table is taken as is (copied, the functions consume it), a string "a.b.c"
is split at the dots into {"a", "b", "c"}. --]]
function table.keys(keys)
    if type(keys) == "string" then
        local list = {}
        for part in string.gmatch(keys, "[^%.]+") do table.insert(list, part) end
        return list
    elseif type(keys) == "table" then
        local list = {}
        for i, k in ipairs(keys) do list[i] = k end
        return list
    end
    return keys
end

--[[ Sets or joins one or more values into a nested table and returns the table; see core.md for the insert modes
(0/nil add or replace, 1 join, 2 join unique, 3 join strict, 4 replace, 5 remove, 6 add/replace but not nil, 7 add only)
and the MULTI assignment (last key a table of keys, val a table of values, AUTOREPEAT of the last value). --]]
function setTable(var, val, keys, insert)
    keys = table.keys(keys)
    if insert == 1 then insert = true end
    if insert == 0 then insert = nil end
    if var == nil then var = {} end
    if not keys then                                        -- no keys: var is a flat list, val is inserted into it
        local var2 = {}
        keys = {"##dummy##"}
        for _, vv in ipairs(var) do table.insert(var2, vv) end
        var = {}
        var["##dummy##"] = var2
    end
    local num = #keys
    if num == 1 then
        if type(keys[1]) == "table" then                    -- MULTI assignment with AUTOREPEAT
            if type(val) ~= "table" then val = {val} end
            local lastval = nil
            for i, k in ipairs(keys[1]) do
                if val[i] ~= nil or lastval == nil or (type(insert) == "number" and insert >= 4 and insert <= 6) then lastval = val[i] end
                setTable(var, lastval, k, insert)
            end
        else
            if insert and insert ~= 4 and insert ~= 6 and insert ~= 7 then      -- join modes
                if keys[1] ~= nil and type(var[keys[1]]) == "nil" and insert ~= 5 then
                    if insert ~= 3 and type(val) ~= "table" then val = {val} end
                    var[keys[1]] = val
                else
                    local keywastable = true
                    if type(var[keys[1]]) ~= "table" then
                        var[keys[1]] = {var[keys[1]]}
                        keywastable = false
                    end
                    if insert == 3 then
                        table.insert(var[keys[1]], val)
                    elseif insert == 5 then
                        if type(val) ~= "table" then val = {val} end
                        local newval, isempty = {}, true
                        for kk, vv in pairs(var[keys[1]]) do
                            if not table.find(val, vv) then
                                if type(kk) == "number" then table.insert(newval, vv) else newval[kk] = vv end
                                isempty = false
                            end
                        end
                        if isempty and not keywastable then
                            var[keys[1]] = nil
                        elseif keywastable then
                            var[keys[1]] = newval
                        else
                            var[keys[1]] = newval[1]
                        end
                    else
                        if type(val) ~= "table" then val = {val} end
                        for _, vv in ipairs(val) do
                            if insert ~= 2 or not table.find(var[keys[1]], vv) then
                                table.insert(var[keys[1]], vv)
                            end
                        end
                    end
                end
            elseif insert == 6 then
                if val ~= nil then var[keys[1]] = val end
            elseif insert == 7 then
                if var[keys[1]] == nil then var[keys[1]] = val end
            else
                var[keys[1]] = val
            end
        end
        if var["##dummy##"] then var = var["##dummy##"] end
        return var
    else
        if keys[1] ~= nil then
            if var[keys[1]] == nil then var[keys[1]] = {} end
            local nk = keys[1]
            table.remove(keys, 1)
            if next(setTable(var[nk], val, keys, insert)) == nil then var[nk] = nil end
        end
    end
    if var["##dummy##"] then var = var["##dummy##"] end
    return var
end

--[[ The value behind a key path in a nested table, nil if any level is missing (no error). The last key may be a
table of keys: then a table with their values (in that order) is returned. --]]
function getTable(var, keys)
    keys = table.keys(keys)
    if type(var) ~= "table" or type(keys) ~= "table" then return nil end
    if #keys == 1 then
        if type(keys[1]) == "table" then
            local vartab = {}
            for i, kk in ipairs(keys[1]) do vartab[i] = var[kk] end
            return vartab
        end
        return var[keys[1]]
    end
    local nk = keys[1]
    table.remove(keys, 1)
    return getTable(var[nk], keys)
end

--[[ The first argument that is not nil (unlike "a or b", which skips false). --]]
function nilOR(...)
    for i = 1, select("#", ...) do
        local p = (select(i, ...))
        if p ~= nil then return p end
    end
    return nil
end

--[[ True (and the index) if val is in the flat table T; strings compare case-insensitive. emptytrue: a nil T or val
counts as found. --]]
function table.find(T, val, emptytrue)
    if T == nil or val == nil then return emptytrue and true or false end
    local doupper = type(val) == "string"
    if doupper then val = string.upper(val) end
    for i, v in ipairs(T) do
        if doupper and type(v) == "string" then v = string.upper(v) end
        if v == val then return true, i end
    end
    return false
end

--[[ A shallow copy of a table. --]]
function table.copy(T)
    local T2 = {}
    for k, v in pairs(T) do T2[k] = v end
    return T2
end

--==== Preferences ====--

--[[ Sets a preference: path "getSnapPos.relative" or {"getSnapPos", "relative"}; nil deletes it. --]]
function setPref(path, value)
    setTable(prefsRTF, value, table.keys(path), 4)
end

--[[ The preference at the path, nil if not set. --]]
function getPref(path)
    return getTable(prefsRTF, table.keys(path))
end

--==== Parameters ====--

--[[ Normalizes the parameters of a function to a keyed table: params may be a single value, a flat list in the order
of the keys, or a keyed table (a mixed table: list part by order, keyed part as is). specs lists the keys in order and
holds the default values as keyed entries. Value: given >>> prefsRTF.<name>.<key> >>> default >>> nil.
settings: false ignores prefsRTF, a table of keys limits it to those keys, true/nil honors them for every key. --]]
function argsRTF(params, specs, settings, name)
    local out, keys = {}, {}
    for _, k in ipairs(specs or {}) do table.insert(keys, k) end
    if type(params) ~= "table" then
        if params ~= nil and keys[1] then out[keys[1]] = params end
    else
        for k, v in pairs(params) do
            if type(k) == "number" then
                if keys[k] then out[keys[k]] = v end
            else
                out[k] = v
            end
        end
    end
    for _, k in ipairs(keys) do
        if out[k] == nil and settings ~= false and name then
            local allowed = type(settings) ~= "table" or table.find(settings, k)
            if allowed then out[k] = getPref({name, k}) end
        end
        if out[k] == nil and specs[k] ~= nil then
            out[k] = type(specs[k]) == "table" and table.copy(specs[k]) or specs[k]
        end
    end
    return out
end

--==== Persistent data and save/load hooks ====--

--[[ Registers a global variable (by name) to be saved with the game and restored on load. --]]
function regPersistentData(varname)
    if type(varname) == "string" and not table.find(persistentDataVarsRTF, varname) then
        table.insert(persistentDataVarsRTF, varname)
    end
end

--[[ Persistent data in persistentDataRTF, see setTable / getTable. --]]
function setPersist(val, keys, insert)
    return setTable(persistentDataRTF, val, keys, insert)
end

function getPersist(keys)
    return getTable(persistentDataRTF, keys)
end

--[[ The save/load hook of the persistent data: on "save" all registered variables are combined into one table and
JSON encoded (the string onSave returns), on "load" they are restored from that string. --]]
onSaveLoadFuncsRTF.persistent = function(event, saved)
    if event == "save" then
        local all = {}
        for _, name in ipairs(persistentDataVarsRTF) do all[name] = _G[name] end
        return JSON.encode(all)
    elseif type(saved) == "string" and saved ~= "" then
        local ok, all = pcall(JSON.decode, saved)
        if ok and type(all) == "table" then
            for _, name in ipairs(persistentDataVarsRTF) do
                if all[name] ~= nil then _G[name] = all[name] end
            end
        end
    end
end

--[[ The hooks in their order: load ascending (persistent first), save descending (persistent last); functions
without an order come last on load and first on save. --]]
function saveLoadOrderRTF(event)
    local order, names = onSaveLoadFuncsRTF.order or {}, {}
    for name, fn in pairs(onSaveLoadFuncsRTF) do
        if name ~= "order" and type(fn) == "function" then
            local o = tonumber(order[name])
            if name == "persistent" then o = 0 elseif o == nil then o = math.huge end
            table.insert(names, {name = name, order = o})
        end
    end
    table.sort(names, function(a, b)
        if a.order == b.order then return a.name < b.name end
        return a.order < b.order
    end)
    if event == "save" then
        local rev = {}
        for i = #names, 1, -1 do table.insert(rev, names[i]) end
        names = rev
    end
    return names
end

--[[ Runs every hook for "load" with the saved string; call it from onLoad. --]]
function loadRTF(saved_data)
    for _, e in ipairs(saveLoadOrderRTF("load")) do onSaveLoadFuncsRTF[e.name]("load", saved_data) end
end

--[[ Runs every hook for "save" and returns the string to be saved; call it from onSave and return its value. --]]
function saveRTF()
    local result = ""
    for _, e in ipairs(saveLoadOrderRTF("save")) do
        local r = onSaveLoadFuncsRTF[e.name]("save")
        if e.name == "persistent" then result = r or "" end
    end
    return result
end

function onLoad(saved_data)
    loadRTF(saved_data)
end

function onSave()
    return saveRTF()
end

--==== Exceptions ====--

--[[ Registers the function that shows an exception to the players: function(entry) with the entry below. Without
one the text is broadcast to all players in the type's color. --]]
function regShowException(fn)
    showExceptionRTF = fn
end

--[[ Records an exception and shows it. typ: a key of exceptionTypesRTF ("error", "note", "info") or a table
{severity=, title=, color=}; text: the message; data: anything to keep with it (e.g. an object).
Returns the entry {type=, severity=, title=, color=, text=, data=} that was added to exceptionsRTF. --]]
function addException(typ, text, data)
    local def = type(typ) == "table" and typ or exceptionTypesRTF[typ] or {}
    local entry = {type = type(typ) == "string" and typ or (typ and typ.type) or "unspecified",
                   severity = def.severity or 1, title = def.title or "Message", color = def.color,
                   text = text or "", data = data}
    table.insert(exceptionsRTF, entry)
    if type(showExceptionRTF) == "function" then
        showExceptionRTF(entry)
    elseif broadcastToAll then
        broadcastToAll(entry.title .. ": " .. entry.text, entry.color or {1, 1, 1})
    end
    return entry
end

--[[ The exceptions collected so far and the highest severity among them (0 if none). --]]
function getExceptions()
    local sev = 0
    for _, e in ipairs(exceptionsRTF) do
        if e.severity > sev then sev = e.severity end
    end
    return exceptionsRTF, sev
end

function clearExceptions()
    exceptionsRTF = {}
end
