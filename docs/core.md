# Core

The core module has essential helper functions often used in other modules, but may be helpful on their own.

This and many other modules are designed to allow addons to be loaded into the game (e.g. additional card decks or a whole new expansion). Addons can have their own code and can integrate into the core code without the need to change it (e.g. new states for the SM, additional steps in a setup procedure, or even a completely different setup procedure). For more info see [**`addons`**](addons.md).

This is a module of the "Rubberduck TTS Framework" with basic functions, so all other modules of the framework depend on.

## Core Concepts

* **Persistence**: By default TTS does not save variables and thus their values are lost after a reload. The only way is to explicitely tell TTS to store them when the game is saved and they must be retrieved after loading. This is handled by this module. All relevant data from the framework is persistently stored automatically, but you can easily add your variables to the list of persistently stored data (see [`regPersistentData`](#regPersistentData)).
* **onSave & onLoad**: As many modules of this framework run code on those events you cannot overwrite those functions with your own code. But you can register your code in a function table (which is also used by the modules), and all those functions are run upon save and load automatically (see [`onSaveLoadFuncsRTF`](#onSaveLoadFuncsRTF)).
* [**Preferences**](#PrefsRTF): Primary use is to specify default values for function parameters (applied automatically).
* [**Presets**](#PresetsRTF): Allow to store sets of data (e.g. function parameters) for one or more functions under a preset name (applied only when the preset name is specified).
* [**Function Calls**](README.md#functioncalls): Most functions take their parameters in several ways (a sequence, a keyed table, a preset name). If you want to use this for your functions see [`argsRTF`](#argsRTF).
* [**Exceptions**](#Exceptions): Notes and errors for the players, collected and shown; the state machine controls its flow by them.
* [**Debug Messages**](#debug): Notifications, warnings and errors for the coder, written to the console only.

### Preferences<a id="PrefsRTF"></a>

The main purpose is to specify default values for framework functions, which are applied automatically. However, it is built in a generic way, so that you can use it for your own functions too (see below). Basically this is just a [**persistent**](#persistentDataRTF) nested table (`PrefsRTF`), where each level has a certain meaning (`PrefsRTF.<function name>.<parameter name>`).

The default value of a parameter is automatically used, if this parameter is not specified when the function is called. Note: this concept differs from usual preferences, which are set upfront and are not changed during usage. The default values can be (re)defined anywhere/anytime in the code (e.g. only for a certain code section, where a functions is called repeately with similar parameters).

The order of precedence is: **Given parameter** >>> **preset** >>> **preference** >>> **default of the function** >>> **`nil`**.

This feature is only supported by functions where it makes sense. To see, which functions/parameters support this feature, look at the "Function Summary" tables in column "Pres".

#### setPref & getPref<a id="setPref"></a><a id="getPref"></a>

While you can assign the values directly to table `PrefsRTF`, it is recommended to use `setPref` and `getPref` to set and get the values (e.g. it avoids the "attempt to index a nil value" error for non-existing keys):

* **`setPref(path, value)`**:
  * **`path`** [str/str{}]: The key path to the parameter as string in dot notation (e.g. "placeObj.dest.type"), or as list of strings (e.g. {"placeObj", "dest", "type"}) (without `PrefsRTF`). It has to use this structure:
    * `<function name>.<parameter name>` for a single parameter, or just
    * `<function name>` for multiple parameters (value must be a table)
  * **`value`** [var]: The value to assign.
    * Assign one parameter: provide value, e.g. `setPref("placeObj.dest.type", "snap")`
    * Assign multiple parameters: provide a (keyed) table, e.g. `setPref("placeObj.dest", {type="snap", dest="guid"})`
    * Use `nil` to delete a preference.
* **`getPref(path)`**: Returns the value of the path (last key).

```lua
PrefsRTF = {
  placeObj = {options = {shuffle=true}},
  getObj = {takeout = true}
}
setPref("getSnapPos.relative", true)
--PrefsRTF.getSnapPos.relative = true  would be the same, but causes an error as getSnapPos is not defined (as a table)
setPref("getSnapPos", {obj="guid", relative=true}) -- setting multiple values at once
getPref("getSnapPos.relative") -- Returns true
getPref("getSnapPos") -- Returns {obj="guid", relative=true}
```

A word of **WARNING**: As useful as this may be, you should rememeber that this is a formidable source of issues you might experience. If a function just does not behave as you expect it to do, better check if there is a preference you were not aware of. (Note: If you use Sublime Text with the Tabletop Simulator Editor package you can do so from within the editor by executing `getPref("function.param")` in the Sublime console (or in the script: type it, select it and choose "Execute" in the context menu.)

**How it works for Function Parameters**

* The persistent table `PresetsRTF` holds the preference data in the the defined structure.
* Every function, which takes its parameters as a table, goes through [`argsRTF`](#argsRTF) (parameter normalization), which takes the parameter values from `PrefsRTF.<function name>`, if a parameter (and a [preset](#PresetsRTF)) was not specified with the function call. Functions may prevent this when calling `argsRTF` (e.g. too dangerous or does not make sense).

**How to Use for Your own Purposes**

* If you want to use the preference system (and some more features) for your functions see [`argsRTF`](#argsRTF).
* You can use this feature to store preferences for other purposes than default values for functions. Just make sure to use a key on the first level (where the function name is), which is different from any function name to avoid conflicts.

### Presets<a id="PresetsRTF"></a>

A preset is a named bundle of parameter values for one or even more functions, i.e. under the same preset name multiple parameters for multiple functions can be defined. A preset is only used when it is explicitly named in a function call. This not only allows to use the same preset name for different function calls, but even more importantly it allows to define presets for wrapper functions, which call other functions (see e.g. [exceptions](#Exceptions)). Like preferences this also basically a [**persistent**](#persistentDataRTF) nested table (`PresetsRTF`), where each level has a certain meaning (`PresetsRTF.<preset name>.<function name>`).

The order of precedence is: **Given parameter** >>> **preset** >>> **preference** >>> **default of the function** >>> **`nil`**.

If presets are supported in a function is shown in the "Function Summary" tables in column "Pres".

#### setPreset & getPreset<a id="setPreset"></a><a id="getPreset"></a>

**Note**: Some modules have already defined some default presets, which is noted under the heading "Presets" (e.g. [**statemachine**](statemachine.md#Presets)). Therefore directly assigning presets to `PresetsRTF` will overwrite them. This does not cause issues by itself, as they are not used by any modules. So overwriting is OK, if you do not need the default presets. Otherwise, or if you want to edit the presets during runtime use the following functions:

* **`setPreset(preset, path, value)`**:
  * **`preset`** [str]: The preset name (note: this is for convenience only, as internally the preset name is dot-chained with the path `<preset>.<path>`; so you could also leave this empty and specify the preset name with the path).
  * ***`path`** [str/str{}] (optional)*: The key path to the parameter as string in dot notation (e.g. `placeObj.obj`), or as list of strings (e.g. `{"placeObj", "obj"}`). It has to use this structure: `<function name>[.<parameter name>]`. This can be left out (see first example below): if the second parameter is not a list of strings it is interpreted as value parameter.
  * **`value`** [var]: The value to assign, typically a keyed table with all parameters for one or more function.
    * One function: provide parameter table, e.g. `setPreset("preset1.placeObj", {obj="guid", dest={type="snap", dest="guid"}})`
    * Multiple functions: provide nested table, e.g. `setPreset("preset1", {placeObj = {obj="guid", dest={type="snap", dest="guid"}}, func2 = {...}})`
    * Use `nil` with path `<preset name>` to delete a preference.
* **`getPreset(path)`**: Returns the value of last key of the path, typically a table. In contrast to `setPreset` the path includes the preset name, as typically this is the only thing specified (e.g. `getPreset("preset1")`). However, you can specify more parts of the path as string (e.g. `getPreset("preset1.placeObj")` or list of strings `getPreset({"preset1", "placeObj"})`). 

```lua
-- Setting Presets
PresetsRTF = {
  auto   = {setFlowSM = {restart=true, onload=false}},
  hold   = {setFlowSM = {advance=false, restart=false, onload=false},
            addException = {severity=2, type="error"}},
}
setPreset("warning", {addException = {severity=1, type="warning"},
                      showNote = {title="This", body="happened"}})
-- setPreset("warning", "", {addException...}) would be the same as above
setPreset("warning.showNote.body", "happened really") -- overwrites the body value
-- Retrieving Values
getPreset("warning.addException.severity") -- Returns 1
getPreset("auto")    -- Returns {setFlowSM = {restart=true, onload=false}}
getPreset("warning") -- Returns {addException = {severity=1, type="warning"}, showNote = {title="This", body="happened really"}}
```

**How it works for Function Parameters**

* The persistent table `PresetsRTF` holds the preset data in the defined structure.
* Every function, which takes its parameters as a table, goes through [`argsRTF`](#argsRTF) (parameter normalization), which takes the parameter values from `PresetsRTF.<preset>.<function name>`, if a preset was specified (additionally specified parameters will overwrite the preset) with the function call.

**How to Use for Your own Purposes**

* If you want to use the preset system (and some more features) for your functions see [`argsRTF`](#argsRTF).
* You can use this feature to store presets for other purposes too. Just make sure to use a key on the second level (where the function name is), which is different from any function name to avoid conflicts.

### Exceptions<a id="Exceptions"></a>

An exception is when something goes wrong or something unexpected happens while the code runs, e.g. a note, warning or error. Typically this is notified to the players and requires some action from them. Exceptions are collected in a list, so that they can be dealt with later (e.g. after a state has finished and is set to be rerun, where it is only checked if the exceptions have been resolved yet). Exceptions are cleared only when done deliberately (with `clearExceptions`). If using a state machine (see module [statemachine](statemachine.md)) also when a state is started.

####  regException(...) / addException<a id="regException"></a>

Registers a new exception (`addException` does only this), displays notification (optional), and controls the flow of the state machine (if used; optional) all at once. Basically this a wrapper function for three functions and therefore the parameters for this are mainly the parameters for those wrapped functions. It is recommended to use [presets](#PresetsRTF) for this.

**Parameters**

For each used feature the corresponding function with its parameters is specified. The functions are:

* **`addException`**: Has the following parameters:
  * **`severity`** [num]: The higher the number the worse (e.g. `error=2`, `note=1`, `info=0`).
  * ***`data`** [var] (optional)*: Any type of data, which should be kept for later with the exception (e.g. an object, text, table). It has no function within the module. It can be a mere label for the severity or be used to run different code depending on its value.
* *[**`showNote`**](#showNote)(optional)*: Shows a graphical dialog to all players (optional). See the function's parameter description.
* *[**`setFlowSM`**](statemachine.md#setFlowSM) (optional)*: Changes the flow of the state machine (optional). See the function's parameter description.

```lua
regException({addException={type="error", severity=2},
              showNoteDlg={title="OMG", body="body"},
              setFlowSM={advance=false}})
```

#### getExceptions(...)<a id="getExceptions"></a>

"max": `getExceptions` returns the highest severity of all collected exceptions.


* **Type** [str]: A key of `exceptionTypesRTF`: `error`, `note` or `info` by default; add your own types to the table. The type defines the severity, the title and the color of the message.
* **Severity** [num]: The higher the number the worse (`error=2`, `note=1`, `info=0`). `getExceptions` returns the highest severity of all collected exceptions.
* **Display**: Register the function which shows an exception to the players with `regShowException(fn)`; it is called with the entry. Without a registered function the title and text are broadcast to all players in the type's color.
* **Entry**: `{type=, severity=, title=, color=, text=, data=}`; `data` is anything the caller wants to keep with the exception (e.g. the object concerned).


* A function key which is present (even as empty table `{}`) means: this function is part of the preset and is called with these parameters (or its defaults). A missing function key means: this function is not part of the preset.




```lua
exceptionTypesRTF = {
  error = {severity=2, title="Error", color={0.8, 0.4, 0.4, 0.99}},
  note  = {severity=1, title="Note",  color={0.8, 0.8, 0.3, 0.99}},
  info  = {severity=0, title="Info"},
}
addException{type="error", text="No location could be found. Please place one manually on the setup board."}
local list, severity = getExceptions()   -- severity: 2
clearExceptions()
```

### Debug Messages<a id="debug"></a>

Debug messages are for the coder during development, not for the players: they go to the console only (TTS's system console and, with the Tabletop Simulator Editor package, the panel in Sublime Text) through `log`. Nothing is collected or shown in the game; for that see [Exceptions](#Exceptions).

* **Level** [str]: one of `notification`, `warning`, `error` (hardcoded, no own levels). The message is prefixed with the level in upper case.
* **`error`**: the message is written with a stack trace, so the place of the call can be found.
* **`data`** [var]: anything to be logged with the message (a table is logged with `log`'s formatting).

```lua
addDebug("warning", "preset 'mirror' has no entry for getSnapPos", p)
-- WARNING: preset 'mirror' has no entry for getSnapPos
-- {sid=1, preset="mirror"}
```

## Member Variables

| Variable | Description | Type
|---|---|---|
| [`boardsRTF={}`](#Places) | A table of base objects for placesRTF, mostly boardsRTF or mats with snap points. Those may have multiple states. | [tab]
| [`onSaveLoadFuncsRTF={}`](#onSaveLoadFuncsRTF) | A table holding functions to be all run upon game save and load. | [func{}]
| [`persistentDataRTF={}`](#persistentDataRTF) [tab] | A table to store persistent data in (survives save and load). | [tab]
| [`placesRTF={}`](#Places) | A table of keyed items, where the key is the place and the value specifies a snap point, a container, or a zone. | [tab]
| [`exceptionTypesRTF`](#Exceptions) | The exception types (`error`, `note`, `info` by default) with their severity, title and color. | [tab{}]
| [`PrefsRTF`](#PrefsRTF) | A table holding the user settings for the framework | [tab]
| [`PresetsRTF`](#PresetsRTF) | A table of named presets, each holding parameters for one or more functions. | [tab{}]

### onSaveLoadFuncsRTF<a id="onSaveLoadFuncsRTF"></a>

Upon game save and load (TTS functions `onSave` and `onLoad`) all functions in it are run (e.g. `persistent`, which saves persistent data) in the specified order. This way other modules can add code, which needs to run upon save or load. You can add your own code/function too (without overwriting other functionality).

**Details**

* **`.<function name> = function(event) ... end`**: 
* **`.order.<function name> = order`**: Specifies the order to run the functions. The key is the function name and the value the order.
  * Forbidden: Value **0** and values from **101 to 200** are reserved for the framework. Do **NOT** use one of those!
  * On Load: The functions are executed as defined by order from low to high; [`persistent`](#regPersistentData) is always first (0).
  * On Save: The functions are executed in **reverse** order from high to low; [`persistent`](#regPersistentData) is always last (ensuring that persistent data changed by other onSaveLoad functions is also saved).
  * You do not have to specify an order for your functions, they are still run (at the end on load, at the beginning on save).

**Parameter for each Function**

* **`event`**: Each function must accept one string parameter, which is either "load" or "save" to run the specific code each event.

**Example**

```lua
onSaveLoadFuncsRTF.myFunction = function(event)
  if event="load" then
    --...
  else
    --...
  end
end
onSaveLoadFuncsRTF.order.myFunction = "10"
```

## Function Summary

Table legend: ***Pres: `Y`** = Prefs & Presets supported (all params); **`{params}`** = Presets all & named Prefs parameters supported; **`Preset`** = Only Presets, no Prefs; **`-`** = None supported*

### Base

| Function | Description | Return | Pres
|---|---|---|---|
| [`argsRTF(specs [tab], settings [bool/tab], name [str], ...)`](#argsRTF) | A helper function used by most functions to normalize the given parameters (the varargs of the function) as table with honoring `PresetsRTF` and `PrefsRTF`. | [tab] | -
| [`getPersist`](#getPersist) | Retrieves persistent data from `persistentData` with [`getTable`](#getTable). | [tab] | -
| [`getPref(path [str/str{}])`](#getPref) | Gets a preference with the specified path (`<function>.<parameter>`, either as string e.g. "placeObj.options", or as list e.g. {"placeObj", "options"}). | [tab] | -
| [`getPreset(path [str/str{}])`](#PresetsRTF) | Gets a preset with the specified path (typically just `<preset>`, but can be any level, e.g. `<preset>.<function>.<parameter>`), either as string e.g. "hold.setFlowSM.advance", or as list e.g. {"hold", "setFlowSM", "advance"}. | [tab] | -
| [`onSaveLoadFuncsRTF={order={persistent=0}, persistent=func(event [str])}`](#onSaveLoadFuncsRTF) | A table holding functions to be all run upon game save and load. Add your own functions if you need to run code then. | [func{}] | -
| [`regPersistentData(varname [str])`](#regPersistentData) | Register a variable to be persistent over saving and loading (otherwise the value is lost). | - | -
| [`setPersist`](#setPersist) | Retrieves persistent data from `Opts` with [`setTable`](#setTable). | [tab] | -
| [`setPreset(path [str/str{}], value [var])`](#PresetsRTF) | Defines a preset of function (or other) parameters by specifying the path (`<preset>.<function>.<parameter>`, either as string e.g. "hold.setFlowSM.advance", or as list e.g. {"hold", "setFlowSM", "advance"}). To **delete** specify `<preset name>`as path and the value as `nil`. | - | -
| [`setPref(path [str/str{}], value [var])`](#setPref) | Sets a preference with the specified path (`<function>.<parameter>`, either as string e.g. "placeObj.options", or as list e.g. {"placeObj", "options"}). To **delete** a preference specify the value as `nil`. | - | -

### Tables

| Function | Description | Return | Pres
|---|---|---|---|
| [`getTable(var [tab], keys [str{}/str])`](#getTable) | This function gets a value of a key-value table regardless on which nested level. This is an alternative to a[k1][k2], or a.k1.k2, but avoids an error if any nest key is nil. `keys` as in `setTable` (list, or path "a.b.c"). | [var] | -
| [`setTable(tgt [var{}], src [var/var{}], keys [str{}], insert [bool/num])`](#setTable) | Sets a value into a key-value table regardless on which nested level with different options how the value(s) are joined with existing values for flat lists. | [tab] | -
| `table.keys(keys [str{}/str])` | The key list for `setTable`/`getTable`: a list is copied, a path string "a.b.c" is split at the dots. | [str{}] | -

### Exceptions & Debug

| Function | Description | Return | Pres
|---|---|---|---|
| [`addException{severity [num], data [var]}`](#regException) | Adds an exception with additional data. Generally it is advised to use `regException`. | - | Y
| [`addDebug(level [str], text [str], data [var])`](#debug) | Writes a debug message for the coder to the console: level `notification`, `warning` or `error` (with stack trace). | - | -
| [`clearExceptions()`](#clearExceptions) | Empties the list of collected exceptions. | - | -
| [`getExceptions()`](#getException) | Returns 1) the collected exceptions as list of entries and 2) the highest severity of them (0 if none). | 1) [tab{}]<br>2) [num] | -
| [`regException(...)`](#regException) | Registers an exception with `addException`, `showNote`, and `setFlowSM` at once, typically used with a preset. | - | Y
|[`showNote(type)]

## Function Details

### argsRTF(...)<a id="argsRTF"></a>

The parameters are normalized to become a keyed table with a preset, `PrefsRTF` and the defaults applied. Used by most framework functions. This allows [several ways to call functions](README.md#functioncalls).

The function hands its varargs (`...`) to argsRTF, which converts every form listed under [Function Calls](README.md#functioncalls) into one keyed table: exactly one argument that is a table whose named keys are parameter names is taken as the parameter table (list part by order, keyed part as is), a lone table without such keys is the first parameter, anything else is a sequence of positional values (`table.pack`, so a `nil` in the middle keeps its position). When calling argsRTF the function provides keys to get a keyed table (note: it is also possible to not provide keys to get a flat list, but then no default values can be assigned by argsRTF; not recommended).

The order of precedence is: **Given parameter** >>> **preset** >>> **preference** >>> **default of the function** >>> **`nil`**.

Every framework function which takes its parameters as a table uses argsRTF, so all of them support presets; whether preferences are honored (and for which parameters) is shown in the function tables (column "Pres", see [`PrefsRTF`](#PrefsRTF)).

**Parameters**

* **`specs`** [tab]: Holds two things:
  * The keys for the parameters as flat list (in the order they should be provided)
  * The default values as keyed items
* **`settings=true`** [bool/tab]: If `false` values in `PrefsRTF` are ignored, thus preventing this functionality. Instead of true/false a table can be provided with the keys of the parameters, which are supported (settings for unlisted keys are ignored).
* **`name`** [str]: The function name to get the values from `PrefsRTF` and to find the function's part in a preset. Without it neither is applied. (Note: Unfortunately there is no way to get the name of the current function, so it is necessary to provide it.)
* **`...`** [var]: The arguments of the function as it received them (see [Function Calls](README.md#functioncalls)).

**Example**

```lua
-- Definitions
setPref("getSnapPos.offset", {x=2})
setPreset("mirror", "getSnapPos", {relative=true, offset={x=-2}})
function getSnapPos(...)
  local p = argsRTF({"sid", "obj", "relative", "offset", obj=Global, relative=false}, true, "getSnapPos", ...)
  -- ...
end

-- Sample Calls
getSnapPos(1, "763234")                   -- p = {sid=1, obj="763234", relative=false, offset={x=2}}
getSnapPos{sid=1, obj="763234"}           -- the same
getSnapPos{1, obj="763234"}               -- the same (mixed table)
getSnapPos(1)                             -- p = {sid=1, obj=Global, relative=false, offset={x=2}}
getSnapPos("mirror")                      -- p = {obj=Global, relative=true, offset={x=-2}}  (a preset with a getSnapPos key)
getSnapPos{preset="mirror", sid=3}        -- p = {sid=3, obj=Global, relative=true, offset={x=-2}}
getSnapPos("763234")                      -- p = {sid="763234", ...}  (no preset of that name: the first parameter)
getSnapPos{preset="none", sid=3}          -- p = {sid=3, preset="none", ...} and a warning on the console (no such preset for getSnapPos)
```

### setTable(...)<a id="setTable"></a>
Sets or joins one or multiple values into a table and returns the final table. This is rather a complex function (which lies in the nature of the complexity to join tables), but also powerful. The major concepts are:
* MULTI Assignment: You can assign multiple values to multiple keys (within the same table) at once.
* AUTOREPEAT: For MULTI assignment you do not have to specify a value for each key, as the last provided value will be repeated until all keys do have a value.

**Parameters**

* **`tgt`** [tab]: The table to be changed (is changed as it is given as reference)
* **`src`** [var]: The value to be set into the table. Use value "nil" (with insert=nil) to remove a nested table. Use "{}" to create an empty nested table. The default behavior is that existing keys are replaced with val, new keys are created and val is assigned. This can be changed with "insert"
* **`src{}`** [var{}]: MULTI assignment: If you provide multiple values as flat table (no key-val), you can set values to multiple keys at once. The last key in "keys" MUST be a table (see examples "g"). All those keys are getting assigned the corresponding value form the "val" table. AUTOREPEAT: If there are less values than keys, the last value will be assigned to the remaining keys (see examples "f" and "h"), except if insert=4 or 6. Note: val={1}/key={"a","b","c"} will fill {"a","b","c"} with {1,1,1}, but if val={nil,1}, then it will fill with {nil,1,1}
* **`keys`** [str{}]: Any number of keys (at least 1) as table, where each subsequent key defines a nested table of the key before. NOTE: If you pass keys as variable it is overwritten by the function. To prevent this pass a copy (see table.copy).
* **`keys`** [str]: Alternatively to a key list you can specify a key path as string, e.g. "opts.players.white".
* **`keys=nil`**: If keys is nil then var must be a flat array (no key=val pairs, just values). val will be inserted as specified by insert.
* **`insert`** [bool/num]: How to insert val in var.
    * 0/nil: Add/Replace: Add new values, replace existing. Use this to remove a key completely (e.g. {var, nil, {"a", "b"}} to remove key "b" in sub-table "a")
    * 1/true: Join: The values from val (flat table) are inserted into the existing table (see example 1d), or a new table is created, i.e. the result is always a table (for the last key), regardless if val is a table or not:
        * If the last key does not exist, then a new table(!) is created and then the new values are inserted into this (see example 1c).
        * If the existing value is not a table it is converted to a table and then the new values are inserted.
        * If val is not a table it is just inserted, if it is a table, all items from the table are inserted (both are joined, but may have double entries).
    * 2:  Join Unique: Like 1, but values are not inserted if val already present, nor replaced if key is already present (no double entries).
    * 3:  Join strict: Like 1, but "val" is inserted into the table of the last key as is, i.e. if val is a table the values are not joined, but the val-table is inserted as sub-table. See example 3. However, the result is also always a table (for the last key). If val is nil the key will be removed. If the key to which val should be assigned is not a table, it is converted to a table and then val is inserted as is (see example 3a and 3b).
    * 4:  Replace: Existing values of the last key are removed, "val" is inserted instead (if nil the entry will be removed (this is different to insert=nil), i.e. AUTOREPEAT does not work). See example 4. Otherwise it is like 0, e.g. if the last key is not a table, val is inserted as is.
    * 5:  Remove: val (value or table of values) is removed from table of the last key (of if not a table then the key is removed if current value = val). If val=nil then nothing is removed (use insert=4)! See example 5. If all elements are removed from a sub-table then an empty sub-table is returned (not nil), so use #sub-table==0 to check if it is empty. See example 5m.
    * 6:  Add/Replace, but not if nil (w/o AUTOREPEAT): Like nil (overwrites existing values), but without AUTOREPEAT, i.e. does not update existing items if val is nil (therefore you can update multiple values (MULTI assign), but still avoid to overwrite existing values if new one are not set (=nil)).
    * 7:  Add only (do not overwrite): Like insert=nil, but does not update existing items (AUTOREPEAT is supported, i.e. setTable({a=false}, {true, nil}, {{"a", "b"}}, 7) results in {a=false, b=true})

**Examples**

Examples are grouped with the number of the insert mode. Examples with the same letter use the same input data, but different modes.
```
* Ex 0: Insert=0/nil: Add/Replace
    * 0a: setTable({b=1, d=7}, 2, "b")  --->  result: a={b=2, d=7}
    * 0b: setTable({b=1, d=7}, {2}, "b")  --->  result: a={b={2}, d=7}
    * 0c: setTable({b=1, d=7}, 2, "c")  --->  result: a={b=1, c=2, d=7}
    * 0e: setTable({b={c=1, d=3}}, 5, {"b", "e", "f"})  --->  result: a={b={c=1, d=3, e={f=5}}}
    * 0f: setTable({b={c=1, d=3}}, {5, 6, 7}, {"b", "e", {"f", "g", "h"}})  --->  result: a={b={c=1, d=3, e={f=5, g=6, h=7}}}
    * 0g: setTable({b={c=1, d=3}}, {5, 6}, {"b", "e", {"f", "g", "h"}})  --->  result: a={b={c=1, d=3, e={f=5, g=6, h=6}}}
    * 0h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h"}})  --->  result: a={b={c=1, d=3, e={g=8, h=8}}}
* Ex 1: Insert=1/true: Join
    * 1a: setTable({b=1, d=7}, 1, "b", 1)  --->  result: a={b={1, 1}, d=7}
    * 1b: setTable({b=1, d=7}, {1}, "b", 1)  --->  result: a={b={1, 1}, d=7}
    * 1c: setTable({b=1, d=7}, 1, "c", 1)  --->  result: a={b=1, c={1}, d=7} -- same result if val={1} (instead of 1)
    * 1h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {7, 8, nil}, {"b", "e", {"f", "g", "h"}}, 1)  --->  result: a={b={c=1, d=3, e={f={4, 7}, g={8}, h={6, 8}}}}
    * 1i: setTable({b={c=1, d=3, e={1}}}, {1, 5, 6, 7}, {"b", "e"}, true)  --->  result: a={b={c=1, d=3, e={1, 1, 5, 6, 7}}}
    * 1j: setTable(nil, {{g=1, h=2}}, {"b", "c"}, 1)  --->  result: a={b={c={{g=1, h=2}}}}  --->  setTable(a, {{g=8, h=9}}, {"b", "c"}, 1), result: a={b={c={1={g=1, h=2}, 2={g=9, h=8}}}}
* Ex 2: Insert=2: Join Unique
    * 2a:to 2c same as 1a to 1c
    * 1h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {7, 8, nil}, {"b", "e", {"f", "g", "h"}}, 2)  --->  result: a={b={c=1, d=3, e={f={4, 7}, g={8}, h={6, 8}}}}
    * 2i: setTable({b={c=1, d=3, e={1}}}, {1, 5, 6, 7}, {"b", "e"}, 2)  --->  result: a={b={c=1, d=3, e={1, 5, 6, 7}}}
* Ex 3: Insert=3: Join strict
    * 3a: setTable({b=1, d=7}, 2, "b", 3)  --->  result: a={b={1, 2}, d=7}
    * 3b: setTable({b=1, d=7}, {2}, "b", 3)  --->  result: a={b={1, {2}}, d=7}
    * 3c: setTable({b=1, d=7}, 2, "c", 3)  --->  result: a={b=1, c=2, d=7}
    * 3d: setTable({b=1, d=7}, {2}, "c", 3)  --->  result: a={b=1, c={2}, d=7}
    * 3h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {7, 8, nil}, {"b", "e", {"f", "g", "h"}}, 3)  --->  result: a={b={c=1, d=3, e={f={4, 7}, g=8, h={6, 8}}}}
    * 3j: setTable({b={c=1, d=3, e={1}}}, {5, 6}, {"b", "e"}, 3)  --->  result: a={b={c=1, d=3, e={1, {5, 6}}}}
    * 3k: setTable({b={c=1, d=3, e={1}}}, {5, 6}, {"b", "f"}, 3)  --->  result: a={b={c=1, d=3, e={1}, f={5, 6}}}
* Ex 4: Insert=4: Replace
    * 4a: setTable({b=1, d=7}, 2, "b", 4)  --->  result: a={b=2, d=7}
    * 4b: setTable({b=1, d=7}, {2}, "b", 4)  --->  result: a={b={2}, d=7}
    * 4c: setTable({b=1, d=7}, 2, "c", 4)  --->  result: a={b=1, c=2, d=7}
    * 4d: setTable({b=1, d=7}, {2}, "c", 4)  --->  result: a={b=1, c={2}, d=7}
    * 4h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h"}}, 4)  --->  result: a={b={c=1, d=3, e={g=8}}}
    * 4j: setTable({b={c=1, d=3, e={1}}}, {5, 6}, {"b", "e"}, 4)  --->  result: a={b={c=1, d=3, e={5, 6}}}
* Ex 5: Insert=5: Remove
    * 5a: setTable({b=1, d=7}, 1, "b", 5)  --->  result: a={d=7} (the key is removed as its value equals val; with val=2 nothing happens)
    * 5b: setTable({b=1, d=7}, 2, "c", 5)  --->  result: a={b=1, d=7}
    * 5h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {4, 8, nil}, {"b", "e", {"f", "g", "h"}}, 5)  --->  result: a={b={c=1, d=3, e={h=6}}}
    * 5l: setTable({b={c=1, d=3, e={1, 5, 6, 7}}}, {5, 6, 7}, {"b", "e"}, 5)  --->  result: a={b={c=1, d=3, e={1}}}
    * 5m: setTable({b={c=1, d=3, e={1, 5, 6, 7}}}, {1, 5, 6, 7}, {"b", "e"}, 5)  --->  result: a={b={c=1, d=3, e={}}}
* Ex 6: Insert=6: Add/Replace, but not if nil:
    * 6h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h"}})  --->  result: a={b={c=1, d=3, e={f=4, g=8, h=6}}}
* Ex 7: Insert=7: Add/Replace, but do not overwrite:
    * 7h: setTable({b={c=1, d=3, e={f=4, h=6}}}, {nil, 8, nil}, {"b", "e", {"f", "g", "h", "i"}})  --->  result: a={b={c=1, d=3, e={f=4, g=8, h=6, i=8}}}
```

### showNote(...)<a id="showNote"></a>

# Internal

## Member Variables

| Variable | Description | Type
|---|---|---|
| [`persistentDataVarsRTF={"persistentDataRTF"}`](#persistentDataRTF) | A table with the names of all variables which should be persistent data. Therefore all variables to be stored persistently must have different names. | table

## Function Summary

| Function | Description | Return | Pres
|---|---|---|---|
| `loadRTF()` | Called by `onLoad`. Runs all [`onSaveLoadFuncsRTF`](#onSaveLoadFuncsRTF) with the parameter "load". | [tab] | -
| `onLoad` | This function is <a href="https://api.tabletopsimulator.com/events/#onload">called by TTS automatically</a> when a game is loaded. With the RTF it runs all [`onSaveLoadFuncsRTF`](#onSaveLoadFuncsRTF) with the parameter "load". | - | -
| `onSave` | This function is <a href="https://api.tabletopsimulator.com/events/#onsave">called by TTS automatically</a> when a game is saved.  With the RTF it runs all [`onSaveLoadFuncsRTF`](#onSaveLoadFuncsRTF) with the parameter "save". | - | -
| `saveRTF()` | Called by `onSave`. Runs all [`onSaveLoadFuncsRTF`](#onSaveLoadFuncsRTF) functions with the parameter "save". | [str] | -
| [`onSaveLoadFuncsRTF.persistent`](#persistentDataRTF) | Saves and loads the whole table `persistentDataRTF` JSON encoded. | - | -

***Pres: `Y`** = Prefs & Presets supported (all params); **`{params}`** = Presets all & named Prefs parameters supported; **`Preset`** = Only Presets, no Prefs; **`-`** = None supported*

### persistentDataRTF<a id="persistentDataRTF"></a>

#### onSaveLoadFuncsRTF.persistent

TTS does not save variables by default. The function `onSaveLoadFuncsRTF.persistent` combines all variables in `persistentDataVarsRTF` to one table (value is also key, e.g. ["persistentDataRTF"]=persistentDataRTF), JSON encodes it and returns it. `onSave` uses this return values as its hardcoded return value. `onLoad` does the reverse and restores all variables.

#### persistentDataRTF

The table `persistentDataRTF` is provided by default to store persistent data. It does not have data by default. For different purposes it is recommended to use separate sub-keys (e.g. `persistentDataRTF.MyPlayers` for player related data). 

#### regPersistentData(...)<a id="regPersistentData"></a>

`persistentDataRTF` is provided by default. For different purposes (or already existing code) you may want to make other variables also persistent. Use this function to register additional variables, which should be saved and loaded automatically. Some modules (e.g. **dialog**, **statemachine**) also use this with their own permanent variables, so you might want to check not to use one of those.

**Parameters**

* **`varname [str]`**: The name of the variable to be stored persistently.

**Example**

```lua
MyOwnPermanent = {}
regPersistentData("MyOwnPermanent")
```

# Overhaul

* getPref/setPref are another wrapper (like the old setData/getData, which will still exist for module dialog, but renamed) and calls get/setTable with "PrefsRTF" as first key and insert=4.

## Popup dialogs

Popups are part of core (usable without the module dialog, which builds on them).

The idea is basically that of today's UIInfoBox with an added feature. A timed popup can be placed in the center as today. But a rolling variant for multiple popups should be added. The popups are placed in a lower corner of the screen (side configurable: right or left; this also sets the direction of the slide animations). Additional popups stack on top. Each popup keeps its own panel until its time (set per popup) is over; then this panel slides out to the side and the popups above move down to fill the gap (the move is a jump; TTS does not animate position changes). The panels are created from Lua (`UI.setXmlTable`, once in `onLoad`) and all popups are cleared on load, as the panel state is saved with the game but the timers are not. The code in "Reference Code" was taken from another TTS mod which implements a similar functionality (there, the content is shifted between panels and always the top panel is hidden, which is why it cannot slide out).

### Reference Code

```lua
function Sidepopup_Init()
    local xmlglobal = UI.getXmlTable()
    if xmlglobal==nil then xmlglobal = {} end
    local xmlself = self.UI.getXmlTable()
    local globalassets = UI.getCustomAssets()
    local selfassets = self.UI.getCustomAssets()

    local function table_copy(obj, num, seen)
        if type(obj) ~= 'table' then return obj end
        if seen and seen[obj] then return seen[obj] end
        local s = seen or {}
        local res = setmetatable({}, getmetatable(obj))
        s[obj] = res
        for k, v in pairs(obj) do
            local kk = table_copy(k, num, s)
            if kk=="id" then
                res[kk] = table_copy(v, num, s)..num
            else
                res[kk] = table_copy(v, num, s)
            end
        end
        return res
    end

    local function doit()
        local isglobal = false
        for _, x in ipairs(xmlglobal) do
            if x.attributes.id==sidepopuppanel then
                isglobal = true
                break
            end
        end
        if not isglobal then
            for _, x in ipairs(xmlself) do
                if x.attributes.id==sidepopuppanel then
                    for j = 1, maxsidepopups do
                        xmlglobal[#xmlglobal+1] = table_copy(x, j)
                        xmlglobal[#xmlglobal].attributes.id = sidepopuppanel..j
                    end
                else
                    table.insert(xmlglobal, x)
                end
            end
            UI.setXmlTable(xmlglobal)
            --[[
            for _, x in ipairs(selfassets) do
                table.insert(globalassets, x)
            end
            UI.setCustomAssets(globalassets)
            --]]
        end
    end

    doit()
    --Wait.time(function() doit() end, 5)
end

-- Requires a global empty table sidepops = {}
-- param: txt, col1, pl1, col2, pl2
function Sidepopup_message(params)
    --if UI.loading then return end
    local sidepopups = Sidepopup_getNext()

    local function doit()
        UI.setAttribute("sidepopup_color1"..sidepopups, "color", params.col1) 
        UI.setAttribute("sidepopup_color2"..sidepopups, "color", params.col2) 
        UI.setAttribute("sidepopup_player1"..sidepopups, "text", params.pl1) 
        UI.setAttribute("sidepopup_player2"..sidepopups, "text", params.pl2) 
        UI.setAttribute("sidepopup_value"..sidepopups, "text", params.txt)
        UI.setAttribute("sidepopup"..sidepopups, "offsetXY", "0 "..((sidepopups-1)*150))
        UI.show("sidepopup"..sidepopups)
        Wait.time(function() print("time") Sidepopup_remove() end, sidepopup_showtime)
    end

    if not sidepopups then
        Sidepopup_remove()
        Wait.time(function()
            sidepopups = Sidepopup_getNext()
            if sidepopups then doit() end
        end, 1)
    else
        doit()
    end
end

function Sidepopup_remove()
    --function doit()
        local sidepopups = Sidepopup_getNext()
        if sidepopups==1 then return end
        if not sidepopups then sidepopups = maxsidepopups + 1 end
        local removethis = "sidepopup"..(sidepopups-1)
        if sidepopups > 2 then
            --UI.setAttribute("sidepopup1", "active", true)
            --UI.show("sidepopup1")
            --UI.setAttribute("sidepopup"..sidepopups, "active", false)
            for i = 2, sidepopups-1 do
                UI.setAttribute("sidepopup_color1"..(i-1), "color", UI.getAttribute("sidepopup_color1"..i, "color"))
                UI.setAttribute("sidepopup_color2"..(i-1), "color", UI.getAttribute("sidepopup_color2"..i, "color"))
                UI.setAttribute("sidepopup_player1"..(i-1), "text", UI.getAttribute("sidepopup_player1"..i, "text"))
                UI.setAttribute("sidepopup_player2"..(i-1), "text", UI.getAttribute("sidepopup_player2"..i, "text"))
                UI.setAttribute("sidepopup_value"..(i-1), "text", UI.getAttribute("sidepopup_value"..i, "text"))
            end
            UI.setAttribute(removethis, "hideAnimation", "")
        else
            UI.setAttribute(removethis, "hideAnimation", "SlideOut_Right")
        end
        UI.hide(removethis)
    --end

    --UI.hide("sidepopup1")
    --doit()
    --Wait.time(function() doit() end, 0.25)
end

function Sidepopups_removeAll()
    for i = 1, maxsidepopups do
        UI.setAttribute("sidepopup"..i, "active", "false")
    end
    local spn = Sidepopup_getNext()
    if not spn or spn>1 then
        timeRetrigger("sidepopups", function() Sidepopups_removeAll() end, 5)
    end
end

function Sidepopup_getNext()
    local i = 1
    while UI.getAttribute("sidepopup"..i, "active")=="true" do
        i = i + 1
        if i > maxsidepopups then return false end
    end
    return i
end
```