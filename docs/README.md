# Rubberduck TTS Framework

This framework (short RTF) is a comprehensive collection of sophisticated functions for different purposes. They are divided into different modules you can insert into your code as needed. Each module states other required modules at the beginning with a remark line `-- include "module"`.

If you are using <a href="https://www.sublimetext.com">Sublime Text</a> you may want to install the package <a href="https://github.com/wunditta/tabletop-simulator-editor">Tabletop Simulator Editor package</a>, which has an "include" function built into it. Note: TTS does not support includes or required, so the function is simulated by automatically injecting the code of the included files into the main file upon uploading to TTS. However, this is done very conveniently and secure (you can even edit the whole code file and separate it later).

## Overview

The following modules are included:

| Module | Purpose
|---|---|
| [**core**](core.md) | Basic functions used by all other modules, e.g. `...`
| [**object**](object.md) | Functions for manipulating objects, finding objects, getting infos of objects, etc.
| [**dialog**](dialog.md) | The basic function is to automatically collect the dialog choices in a table. I also allows for more graphical dialogs, i.e. replacing a checkbox, radio buttons, multi-state buttons with images in a quite easy way. Furthermore it is possible to create dynamically generated dialogs where parts of are hidden depending on other selections.
| [**statemachine**](statemachine.md) | Enables to run smaller code packages (states) and wait between each of them until the players trigger the next. Typical examples are interactive setup procedures (table is prepared, a dialog is shown, further things are prepared depending on the dialog choices), or different phases within a player turn.
| [**workflow**](workflow.md) | A more advanced feature to allow parameterized game setups or other procedures. By writing functions for fundamental things to be done, a workflow (which is basically a nested table) will call those functions with certain parameters. This allows to run different workflows with minimal coding and allows to create game expansions later without the need to rewrite the main game mod (see [**addons**](addons.md)).
| [**dev**](dev.md) | Helper functions for development, e.g. creating custom decks with filter parameters.

The basic features of each module are explained in more detail in the section **Core Concepts** in the documentation of each module.

## How to Start

1. Download and extract anywhere. This is just a punch of source files, so nothing to install.
2. I strongly recommend using <a href="https://www.sublimetext.com">Sublime Text</a> with my **Tabletop Simulator Editor** package, which includes a lot of useful functions, e.g. full **include** functionality of the framework modules and directly from Sublime: Save & Play, execute code, live highlighting of objects, and a jump to docu feature. For detailed instructions see below.
3. Make you familiar by reading the **Basic Concepts** section below. Undestanding those will greatly help to use the framework efficiently.
4. Go through the example at the end, which has detailed explanations.
5. You may also look at my **Legendary Encounters Alien** mod on Steam workshop for TTS. It is more or less a big showcase for this framework.
6. Finally, I hope you will enjoy coding with this framework.

## Framework Concepts

### Documentation

* There is extensive documentation for each function of each module in subdir `/docs`. It is written in markdown, so you can use any markdown viewer for a more graphical represenation. The same files are used for the wiki of this repo on GitHub.
* The documentation is structured similarily like the officel TTS API docu, i.e. per module, with a function summary table and sub-sections for a more detailed explanation.
* **Internal**: The documentation of each module is split in two major parts, the normal documentation for coding with it and an "Internal" part for the internal working mechanisms and functions, which normally are not needed. Also, some things are marked with "internal:" in the normal part, which follow the same idea.

### Modules<a id="modules"></a>

* A module is one Lua file in `lib/`; its first lines name the modules it needs (`-- include "core"`). With the Tabletop Simulator Editor package the `-- include` lines pull the modules into your script automatically; without it you paste the module code into your Global script, in the order of the includes (core first, the order of others doesn't really matter).
* **Replacing a module function**: define your own function with the same name *after* the module code. Lua takes the last definition in the script, so yours replaces the module's (the sublime package will even outcomment the replaced function). The only exception is `onLoad` and `onSave`, which must not be replaced (see [`onSaveLoadFuncsRTF`](core.md#onSaveLoadFuncsRTF)).

### Function Calls<a id="functioncalls"></a>

All functions use parameter normalization meaning you can provide them in these ways:
  * `func("guid", 1)`: A comma delimited sequence of values is principally interpreted as usual.
  * `func({obj="guid", sid=1})`: A keyed (or mixed) table where the keys are valid parameter names.
    * A mixed (or even keyless) table is allowed: the elements without a key fill the unspecified parameters in order (`func{"guid", sid=1}` means "guid" is the value of key "obj"). If an unkeyed and a keyed item specify the same parameter a debug error is thrown (e.g. `func{"guid", obj="guid2"}`).
    * If there are keys, which do not match a parameter name:
      * A debug warning is thrown as this very likely is an error. However, the table is interpreted as table value for the first parameter!
      * The same goes for the case that **no** keys match the parameter names, but then no warning is issued.
      * If you want to pass a keyed table with matching parameter names as first parameter and want to avoid the warning, wrap the table in another table, e.g. `func{{obj="guid", sid=1}}`.
    * The normalization will transform all variants into this.
  * `func("preset")`: One string parameter, which is the name of a [preset](core.md#PresetsRTF) (and the called function is present in the preset) the values are used from the preset. If it is not a preset name, OR if it is a preset name, but the function is not present, the value will be interpreted as normal value (see below), and - for the second case - a warning is issued in the debug console.
  * `func({preset="name", sid=1})`: A preset with overriding parameters:
    * The key `preset` is reserved, as it calls the values from that preset.
    * All additionally provided parameters override those from the preset (unkeyed elements are interpreted like above and also override).
    * The check for a preset is more lose: If the preset contains keys, which are no parameters, those are ignored and a debug note is issued.

Note: The functionality above is made possible by a central function [`argsRTF`](core.md#argsRTF), which does the normalization, honoring preferences and presets. It is used by (almost) all functions of the framework and can be used by your functions too.

Note 2: In Lua `func({obj="guid", sid=1})` can also be written as `func{obj="guid", sid=1}`.

**Examples**

```lua
setPref("foobar.foo", "ipsum") -- defines a default value for parameter "foo" of function "foobar"
setPreset("example.foobar", {foo="lorem", bar=42, void="argh"}) -- defines a preset "example" for function "foobar"
function foobar(...)
  p = argsRTF("foobar", {"foo", "bar", "pos", pos={x=1, y=2}})
  -- argsRTF: normalizes the input to a table with the three named parameters, and "pos" has also a default value
end

foobar("ipsum", 57, {x=3, y=2})             -- p = {foo="ipsum", bar=57, pos={x=3, y=2}}
foobar()                                    -- p = {foo="ipsum", bar=nil, pos={x=1, y=2}}
foobar({57, foo="ipsum", {x=3, y=2}})       -- p = {foo="ipsum", bar=57, pos={x=3, y=2}}
foobar({57, foo="ipsum", rot={x=3, y=2}})   -- p = {foo={57, foo="ipsum", rot={x=3, y=2}}, bar=nil, pos={x=1, y=2} & warning (rot)
foobar("example")                           -- p = {foo="lorem", bar=42, pos={x=1, y=2}} & warning (void in preset)
foobar({preset="example", "ipsum"})         -- p = {foo="ipsum", bar=42, pos={x=1, y=2}} & warning (void in preset)
```

### Addons

The framework supports additively loaded addons or expansions into you main game. Those addons may carry new code, which integrates into the code of the main game (without the need to change the code). For example, the addon may alter the setup workflow, extend the pool of card decks to select from, introduce a new or additional game boards which will all integrate automatically. For more details see page [**addons**](addons.md) (this is not a module, but just explains the whole concept of addons in one place).

### Debugging

!!!!!!!!!!!!!!!!!

## Using Sublime Text with the TTS Editor Package

1. Create a folder where you want your code
2. Download the framework and store it in a folder nearby (not recommended inside)
3. A command completion file is included in this framework, which you will need to copy to the package folder
4. Help: local or GitHub wiki

## Abbreviations and Naming Conventions

* **Table**:
  * **nested table**: tables within tables, e.g. a = {b = { c= {..}}}, also a = {{{..}}}
  * **keyless/keyed/mixed table/list**: if the items of the table have no keys (then referenced as "list"); do have keys ("table"); or a mix of both
  * **key path**: the path along the nest levels in the table, e.g. a > b > c.
  * **dot/bracket/list notation**: the key path given as dot separated string (e.g. "a.b.c"); in squared bracket form (e.g. a["b"]["c"]); or as list of strings (e.g. {"a", "b", "c"})
  * 

## Hello World! (sort of)
Based on LE Aliengi