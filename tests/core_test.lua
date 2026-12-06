--[[ Rubberduck TTS Framework - test harness for module core
Run it in the game (Execute in Global) after core.lua is present; every case prints PASS or FAIL with its name.
It changes prefsRTF, persistentDataRTF and exceptionsRTF, so run it on a dev save only. --]]

local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local function dump(t, ind)
    if type(t) ~= "table" then return tostring(t) end
    local keys = {}
    for k in pairs(t) do table.insert(keys, k) end
    table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
    local parts = {}
    for _, k in ipairs(keys) do table.insert(parts, tostring(k) .. "=" .. dump(t[k])) end
    return "{" .. table.concat(parts, ", ") .. "}"
end

local pass, fail = 0, 0
local function check(name, got, want)
    if same(got, want) then
        pass = pass + 1
        print("PASS " .. name)
    else
        fail = fail + 1
        print("FAIL " .. name .. ": got " .. dump(got) .. " want " .. dump(want))
    end
end

-- setTable: the examples of core.md
check("0a", setTable({b=1, d=7}, 2, "b"), {b=2, d=7})
check("0b", setTable({b=1, d=7}, {2}, "b"), {b={2}, d=7})
check("0c", setTable({b=1, d=7}, 2, "c"), {b=1, c=2, d=7})
check("0e", setTable({b={c=1, d=3}}, 5, {"b", "e", "f"}), {b={c=1, d=3, e={f=5}}})
check("0f", setTable({b={c=1, d=3}}, {5, 6, 7}, {"b", "e", {"f", "g", "h"}}), {b={c=1, d=3, e={f=5, g=6, h=7}}})
check("0g", setTable({b={c=1, d=3}}, {5, 6}, {"b", "e", {"f", "g", "h"}}), {b={c=1, d=3, e={f=5, g=6, h=6}}})
check("0h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h"}}), {b={c=1, d=3, e={g=8, h=8}}})
check("1a", setTable({b=1, d=7}, 1, "b", 1), {b={1, 1}, d=7})
check("1b", setTable({b=1, d=7}, {1}, "b", 1), {b={1, 1}, d=7})
check("1c", setTable({b=1, d=7}, 1, "c", 1), {b=1, c={1}, d=7})
check("1h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {7, 8, nil}, {"b", "e", {"f", "g", "h"}}, 1), {b={c=1, d=3, e={f={4, 7}, g={8}, h={6, 8}}}})
check("1i", setTable({b={c=1, d=3, e={1}}}, {1, 5, 6, 7}, {"b", "e"}, true), {b={c=1, d=3, e={1, 1, 5, 6, 7}}})
check("2i", setTable({b={c=1, d=3, e={1}}}, {1, 5, 6, 7}, {"b", "e"}, 2), {b={c=1, d=3, e={1, 5, 6, 7}}})
check("3a", setTable({b=1, d=7}, 2, "b", 3), {b={1, 2}, d=7})
check("3b", setTable({b=1, d=7}, {2}, "b", 3), {b={1, {2}}, d=7})
check("3c", setTable({b=1, d=7}, 2, "c", 3), {b=1, c=2, d=7})
check("3d", setTable({b=1, d=7}, {2}, "c", 3), {b=1, c={2}, d=7})
check("3h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {7, 8, nil}, {"b", "e", {"f", "g", "h"}}, 3), {b={c=1, d=3, e={f={4, 7}, g=8, h={6, 8}}}})
check("3j", setTable({b={c=1, d=3, e={1}}}, {5, 6}, {"b", "e"}, 3), {b={c=1, d=3, e={1, {5, 6}}}})
check("3k", setTable({b={c=1, d=3, e={1}}}, {5, 6}, {"b", "f"}, 3), {b={c=1, d=3, e={1}, f={5, 6}}})
check("4a", setTable({b=1, d=7}, 2, "b", 4), {b=2, d=7})
check("4b", setTable({b=1, d=7}, {2}, "b", 4), {b={2}, d=7})
check("4h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h"}}, 4), {b={c=1, d=3, e={g=8}}})
check("4j", setTable({b={c=1, d=3, e={1}}}, {5, 6}, {"b", "e"}, 4), {b={c=1, d=3, e={5, 6}}})
check("5a", setTable({b=1, d=7}, 2, "b", 5), {b=1, d=7})      -- core.md shows {d=7}, but b=1 is not the value 2 to remove: the key stays (as the description says)
check("5a2", setTable({b=1, d=7}, 1, "b", 5), {d=7})
check("5b", setTable({b=1, d=7}, 2, "c", 5), {b=1, d=7})
check("5h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {4, 8, nil}, {"b", "e", {"f", "g", "h"}}, 5), {b={c=1, d=3, e={h=6}}})
check("5l", setTable({b={c=1, d=3, e={1, 5, 6, 7}}}, {5, 6, 7}, {"b", "e"}, 5), {b={c=1, d=3, e={1}}})
check("5m", setTable({b={c=1, d=3, e={1, 5, 6, 7}}}, {1, 5, 6, 7}, {"b", "e"}, 5), {b={c=1, d=3, e={}}})
check("6h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h"}}, 6), {b={c=1, d=3, e={f=4, g=8, h=6}}})
check("7h", setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h", "i"}}, 7), {b={c=1, d=3, e={f=4, g=8, h=6, i=8}}})
check("path string", setTable({}, 1, "a.b.c"), {a={b={c=1}}})
check("remove by nil", setTable({a={b=1, c=2}}, nil, {"a", "b"}), {a={c=2}})
check("remove last empties parent", setTable({a={b=1}}, nil, {"a", "b"}), {})

-- getTable
local g = {b={c=1, d=3, e=5}}
check("getTable 1", getTable(g, {"b", "e"}), 5)
check("getTable 2", getTable(g, {"b", {"d", "e"}}), {3, 5})
check("getTable missing", getTable(g, {"x", "y"}), nil)
check("getTable path", getTable(g, "b.c"), 1)
check("getTable keeps keys", (function() local k = {"b", "c"} getTable(g, k) return k end)(), {"b", "c"})
check("nilOR", {nilOR(nil, false, 3), nilOR(nil, nil), nilOR(0, 1)}, {false, nil, 0})

-- preferences
prefsRTF = {}
setPref("getSnapPos.relative", true)
check("pref set/get", getPref("getSnapPos.relative"), true)
check("pref table path", getPref({"getSnapPos", "relative"}), true)
setPref("getSnapPos.offset", {x=2})
check("pref table value", getPref("getSnapPos.offset"), {x=2})
setPref("getSnapPos.relative", nil)
check("pref delete", getPref("getSnapPos.relative"), nil)
check("pref missing", getPref("nothing.here"), nil)

-- argsRTF
local specs = {"sid", "obj", "relative", "offset", obj="GLOBAL", relative=false}
check("args single", argsRTF(1, specs, true, "getSnapPos"), {sid=1, obj="GLOBAL", relative=false, offset={x=2}})
check("args list", argsRTF({1, "763234"}, specs, true, "getSnapPos"), {sid=1, obj="763234", relative=false, offset={x=2}})
check("args keyed", argsRTF({sid=1, obj="763234", relative=true}, specs, true, "getSnapPos"), {sid=1, obj="763234", relative=true, offset={x=2}})
check("args no prefs", argsRTF({1}, specs, false, "getSnapPos"), {sid=1, obj="GLOBAL", relative=false})
check("args prefs limited", argsRTF({1}, specs, {"obj"}, "getSnapPos"), {sid=1, obj="GLOBAL", relative=false})
check("args mixed", argsRTF({1, relative=true}, specs, false), {sid=1, obj="GLOBAL", relative=true})
check("args nil", argsRTF(nil, specs, false), {obj="GLOBAL", relative=false})
check("args default copied", (function() local a = argsRTF(nil, {"o", o={1}}, false) a.o[1] = 9 return argsRTF(nil, {"o", o={1}}, false).o end)(), {1})

-- persistent data and hooks
local keepVars, keepHooks = table.copy(persistentDataVarsRTF), onSaveLoadFuncsRTF
persistentDataRTF = {}
TestPersistRTF = {n=1}
regPersistentData("TestPersistRTF")
regPersistentData("TestPersistRTF")
check("reg once", (function() local c = 0 for _, v in ipairs(persistentDataVarsRTF) do if v == "TestPersistRTF" then c = c + 1 end end return c end)(), 1)
setPersist(5, "a.b")
check("setPersist", getPersist("a.b"), 5)
local calls = {}
onSaveLoadFuncsRTF = {order={persistent=0, late=50, early=10}}
onSaveLoadFuncsRTF.persistent = keepHooks.persistent
onSaveLoadFuncsRTF.early = function(ev) table.insert(calls, "early-" .. ev) end
onSaveLoadFuncsRTF.late = function(ev) table.insert(calls, "late-" .. ev) end
onSaveLoadFuncsRTF.noorder = function(ev) table.insert(calls, "noorder-" .. ev) end
local saved = saveRTF()
check("save order", calls, {"noorder-save", "late-save", "early-save"})
check("save is json", type(saved) == "string" and saved:sub(1, 1) == "{", true)
persistentDataRTF, TestPersistRTF, calls = {}, nil, {}
loadRTF(saved)
check("load order", calls, {"early-load", "late-load", "noorder-load"})
check("load restores", {getPersist("a.b"), TestPersistRTF}, {5, {n=1}})
calls = {}
loadRTF("")
check("load empty string", calls, {"early-load", "late-load", "noorder-load"})
onSaveLoadFuncsRTF, persistentDataVarsRTF = keepHooks, keepVars
TestPersistRTF = nil

-- exceptions
clearExceptions()
local shown = {}
regShowException(function(e) table.insert(shown, e.type) end)
check("exceptions empty", {select(2, getExceptions())}, {0})
local e1 = addException("note", "a note", {x=1})
check("exception entry", {e1.type, e1.severity, e1.title, e1.text, e1.data}, {"note", 1, "Note", "a note", {x=1}})
addException("error", "an error")
addException("info", "an info")
addException({severity=3, title="Fatal", type="fatal"}, "custom")
local list, sev = getExceptions()
check("exceptions count", #list, 4)
check("exceptions severity", sev, 3)
check("exceptions shown", shown, {"note", "error", "info", "fatal"})
check("exception unknown type", addException("bogus", "x").severity, 1)
clearExceptions()
check("exceptions cleared", {#(getExceptions()), select(2, getExceptions())}, {0, 0})
regShowException(nil)

print(string.format("core_test: %d passed, %d failed", pass, fail))
