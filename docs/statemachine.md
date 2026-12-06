# State Machine

The state machine (SM) is a generic flow control framework and is most usefule in cases where player inputs (e.g. dialogs) and scripted object manipulation intervene, which is typical for a setup procedure. The SM is implemented as a table of state functions (`FuncsSM`, one function per state) and a default order (see `FlowSM`). A state does its work, then either the next state in the default order runs, or the state defines a different state to run next. In addition the trigger for the next state can be defined, i.e. immediately, waiting for a trigger (e.g. pushing a button, hotkey, dialog button), etc.

This and many other modules are designed to allow addons to be loaded into the game (e.g. additional card decks or a whole new expansion). Addons can have their own code and can integrate into the core code without the need to change it (e.g. new states for the SM, additional steps in a setup procedure, or even a completely different setup procedure). For more info see [**`addons`**](addons.md).

This is a module of the "Rubberduck TTS Framework" and depends on these other modules: [**`core`**](core.md) [**`dialog`**](dialog.md)

## Core Concept - How the State Machine works<a id="flowcontrol"></a>

### Principles
* Like all state machines only one state is the "current state" at any given time, and only one state can run at any given time.
* This state machine can be in sleep mode, where no state is running and the SM waits to be started again.
* Immediately after a state has finished the state is advanced. So in sleep mode the current state is the one which will be run if the SM is resumed. Therefore the "current state" is:
  * Active: If the state is running.
  * Pending: If the SM is asleep (does not run). The current state is run the next time the SM is triggered.
* Each state defines the next state to be run. For a mostly linear default flow, or to utilize preset parameters for each state, it is possible to define the flow upfront (`FlowSM`).

### State Parameters<a id="stateinfo"></a>
The following parameters are central for the SM and hold the state info and info how the SM should advance. They are used by multiple functions with the same meaning, e.g. `setFlowSM`, `getStateSM`, 
* **`prev`** [str]: The id (name) of the previously run state (may not follow the order in `FlowSM`), as info only.
* **`state`** [str]: The id (name) of the current state. It is strongly recommended to **not** set this directly. Always use `setFlowSM` to determine the next state to run.
* **`next`** [str/num]: The next state to run.
  * `getStateSM`: As return parameter it will always be a string value, i.e. the state id/name.
  * `setFlowSM`: To specify the next state to run you can use these options:
    * "id" [str]: The id/name of the state, i.e. the name of a `FuncsSM` function.
    * `-1/0/1+` [num]: A positive number will set the corresponding state in `FlowSM`; 0 resets the SM (as if never ran); -1 finishes the SM (no state function will be called by `runSM`).
    *  **Note**: If you defined the specified state in `FlowSM` with additional parameters (e.g. advance, restart) then those parameters will be used, unless you set them with `setFlowSM` too.
* **`advance=true`** [bool]: After finishing the current state the SM should advance to the next state (`true`), or keep the current state otherwise (`false`).
* **`restart=false`** [bool/num]: This defines if the SM should be run again after this state has finished, i.e. after the next state was set the machine is started and will run the next state immediately:
  * `true/false` [bool]: `true` will always continue, `false` will wait (default).
  * `1+` [num]: The SM will be started automatically if the current speed is ≥ n, i.e. n is the **minimum** number `flowspeedSM` has to be to restart the SM automatically (in other words: the higher n is, the higher the speed needs to be to run it automatically). (Note: `0` would behave the same way as `true`.)
* **`onload=false`** [bool]: After a game load the machine continues with the current state. Default is false: after a load the machine waits for a trigger.

| SM Status | State Info | Example
|---|---|---|
| Sleep | * `prev`: The previously finished state.<br>* `state`: Id of the current state, i.e. the one which will be run upon trigger.<br>* `next=nil`<br>* `advance=nil`<br>* `restart=nil`<br>* `onload`: true or false depending on settings. | * `prev="init"`<br>* `state="setup"`<br>* `next=nil`<br>* `advance=nil`<br>* `restart=nil`<br>* `onload=true`
| Running Start | * `prev`: The previously finished state.<br>* `state`: Id of the currently run state.<br>* `next=nil`<br>* `advance=nil`<br>* `restart=nil`<br>* `onload=nil` | * `prev="init"`<br>* `state="setup"`<br>* `next=nil`<br>* `advance=nil`<br>* `restart=nil`<br>* `onload=nil`
| Running End | * `prev`: The previously finished state.<br>* `state`: Id of the currently run state.<br>* `next`: may be set now<br>* `advance`: may be set now<br>* `restart`: may be set now<br>* `onload`: may be set now | * `prev="init"`<br>* `state="setup"`<br>* `next="dialog"`<br>* `advance=true`<br>* `restart=true`<br>* `onload=false`
| State ended | The new state is determined (by above set `next`, `advance`, `restart`, and/or `FlowSM`) and the variables are set:<br>* `prev`: The id of the just finished state.<br>* `state`: Id of the now current state.<br>* `next=nil`: is now reset<br>* `advance=nil`: is now reset<br>* `restart=nil`: is now reset<br>* `onload`: may be set now | * `prev="setup"`<br>* `state="dialog"`<br>* `next=nil`<br>* `advance=nil`<br>* `restart=nil`<br>* `onload=false`<br>Next state will be started immediately as `restart` was set to `true` before (`false` would set the SM to sleep).

### Flow Mechanism
1. The **first time** the game is loaded there is no current state, which is then immediately determined. However, it is **not** run by default (only if `onload=true`). The first state depends on if `FlowSM` is defined:
    * defined: the first listed state
    * not defined: A state function `init` must exist, as this becomes the first state now (as `FlowSM` is not defined `onload` defaults to `false` and `init` is not run automatically)
1. If the game is loaded and the current state is set to be run upon load (`onload=true`) the SM is started, otherwise it will be in sleep mode.
2. Running the current state with `runSM(speed)`:
    1. **Before** the state function is started:
        * the SM is locked (can be checked with `isLockedSM()`) to prevent running multiple states at once.
        * the `onload` parameter is not needed anymore and set to `nil`.
    2. The state function (of `FuncsSM`) with the same name as the state is started within a **coroutine**.<br>*(If you are new to this concept: this means the state code runs practically in parallel to the other code, i.e. TTS will also continue to execute the code after the `runSM` call.)*
3. Within the coroutine the SM waits until the state function has **ended**. Immediately after it ended:
    1. Sets the **next state** depending on the state parameters (internal: using `advanceStateSM`):
        * either it was specified within the finished state (with `setFlowSM`)
        * or by returning the name of a [preset](#Presets)
        * or the next state in `FlowSM` is taken
        * or the SM is set to finished (permanently ended)
    2. Unlocks the SM, except if a dialog (module [**dialog**](dialog.md)) is shown, as it should not be possible to trigger the next state before the dialog is closed. In more details this means the SM keeps being locked if:
        * the state was started from `FlowSM` (if the key "dialog" was used)
        * calling [`showDLG`](dialog.md#showDLG) within the state to show the dialog
        * If you start a dialog by your own code then you should use `lockSM` to keep the SM locked while the dialog is open. Upon ending the dialog make sure to use `unlockSM`.
4. Depending on `restart` the new state may **immediately** be run. It is run:
    * `true`: in any case
    * `1+`: if the provided `speed` value (with `runSM`) **≥** `restart` value. The purpose is to provide the players different ways to e.g. setup the game, either in detail with individual choices, or to setup most things with default values and only ask for central choices, or don't ask at all. The state function gets the set speed as parameter to act accordingly.
 5. Otherwise the SM ends for now (**sleep mode**) and waits:
    * to be started again (calling `runSM`) with e.g. the press of a button
    * upon loading the game if `onload` is true

### Default Flow and More<a id="defaultflow"></a>

```lua
-- Simple
FlowSM = {"prepare", {dialog="setup"}, "suggest", "finish"} -- prepare; ask players; place random decks players can change; finish setup
-- Advanced
FlowSM = {{name="init", onload=true, restart=true}, {name="custom", restart=1}, "faction", {name="manual", restart=1}, "dialog", "setupboard", {name="mainboard", restart=true, myownparam="foo"}, "cleanup"}
```

`FlowSM` is a flat list of states with optional preset parameters. It serfes two purposes:
* Defining a default flow, which is used if a state does not set the next state explicitely
* Defining preset parameters for flow control or your own

Each element is provided in one of two ways:
* `"name"`: A string, which is the state name or id (is equal to `{id="name"}`)
* `{id="name", ...}`: A table with these parameters:
  * `id`: The state name.
  * `advance`/`restart`/`onload`: See [state parameters](#stateinfo) for description.
  * `dialog="panelid"` (requires the [**`dialog`**](dialog.md) module): The state shows this dialog and waits (the SM stops, keeps the current state, and waits for a trigger from one of the dialogs buttons).
    * It presets `advance=false, restart=false, onload=false`, unless they are stated too.
    * Ending the dialog: With "OK" the **next** state is called (`advance=true, restart=true`; to immediately run code acting upon the made choices). "Cancel" closes the dialog and stays with the current state and waits again. All this behavior can be changed by setting your own flow parameters (pre-defined in `FlowSM` or during runtime with `setFlowSM`).
    * For simple cases no function in "FuncsSM" is needed. However, a function can be defined and is called before the dialog is shown (NOTE: Only for special cases. This state code is NOT run within the coroutine (except you define your own) and will run in parallel to the shown dialog. If you want to prepare something before the dialog or do something after, use additional states).
  * `workflow="phase" or true` (requires the "workflow" module): This depends on how the workflows are implemented. The value is forwarded to the workflow caller function. If only one workflow is defined then "true" will start it, otherwise the value defines which workflow to run. No "FuncsSM" function will be called (even if present).
  * `preset="name"`: Takes the `setFlowSM` part of this [preset](core.md#PresetsRTF) as the entry's flow parameters; parameters stated in the entry itself override it (e.g. `{id="init", preset="auto", onload=true}`).

### Exceptions<a id="Exceptions"></a>

Exceptions are the core's [exceptions](core.md#Exceptions) (type, severity, text, display) plus their effect on the flow. `addExceptionSM{preset=, type=, text=, data=}` records an exception with the core's `addException` and applies the `setFlowSM` part of the preset, e.g. `hold` (the SM waits for a trigger whatever the speed, the players correct something) or a preset with `next="setupboard"` (that state runs again after the current one). The exceptions of a state are collected while it runs and evaluated when it has finished:

* The list is cleared when a state starts, so `getExceptionsSM()` at the end of a state returns exactly what happened during this run.
* **Severity rule**: The flow parameters of an exception are applied only if its severity is equal to or higher than the highest severity so far in this state. Among exceptions of the same severity the later one wins per parameter; a parameter which is `nil` in the preset leaves the value set before.
* A state can check the highest severity before it goes on with critical steps: `if select(2, getExceptionsSM()) < 2 then ... end`.
* The texts are shown by the function registered with the core's `regShowException`; the SM itself prints nothing.

### Flags<a id="flags"></a>

A flag is a value the states need to remember across runs, saves and loads, e.g. which parts of a setup are done already, so a state which is run again (after an exception) does not repeat them. Flags live in the SM's persistent record and are cleared by a reset of the SM (`setFlowSM{next=0}`).

* `setFlagSM(name, value)`: Sets the flag to `value` (any type; without `value` to `true`). `false` or `nil` deletes the flag.
* `getFlagSM(name)`: Returns the value, or `nil` if the flag is not set.

### Events<a id="Events"></a>

Handlers can be registered for the events of the SM. They run for every state, also for states which the registering code does not know (e.g. the states of an addon, or the core's states from an addon's point of view).

* **`start`**: A state begins to run (before its function is called).
* **`end`**: The state function has returned (before the next state is determined).
* **`sleep`**: The SM stops in a state and waits for a trigger.

`onEventSM(event, fn)` registers a handler; several handlers per event are allowed and are called in the order of registration with `fn(event, stateinfo)` (`stateinfo` as given to the state functions, see [`FuncsSM`](#FuncsSM)). Return values are ignored, each handler runs in a `pcall` (a failing handler does not stop the SM) and on the main thread, not inside the state's coroutine.

**Texts**: The texts shown around a state are the `texts` part of a [preset](core.md#PresetsRTF) named like the state: `texts={before={title, text}, after={title, text}}`. The SM only looks them up and hands them to the game: a handler registered by the game for `start` shows `before`, one for `sleep` shows `after` (where and how is the game's business, e.g. on the setup button). Without a handler nothing is shown.

```lua
PresetsRTF.setup = {texts={before={"- Standby -", "Suggested elements are being placed."},
                           after={"Finalize Setup", "Optional: Change or remove randomly placed items on the board."}}}
onEventSM("start", function(event, info) showStateText(getPreset({info.state, "texts", "before"})) end)
onEventSM("sleep", function(event, info) showStateText(getPreset({info.state, "texts", "after"})) end)
```

### Example

Let's assume the players selected a special option in state A, which requires them to do something manually on the board. Before you continue with the normal setup (state B) you want to check if this was done. There are two options:

**Additional State Function**

Add an additional state function C, which performs the check and continues with B. It is not included in `FlowSM`, but A sets C as next state if the option was chosen, otherwise C is left out.

```lua
FlowSM = {"A", "B"}
FuncsSM = {
  ["A"] = function
    --...
    if special_option then setFlowSM{next="C"} end
    --...
  end,
  ["B"] = function --[[...]] end,
  ["C"] = function
    --...
    if check_ok then setFlowSM{next="B", restart=true}
    else
      -- error code
      setFlowSM{advance=false} -- state stays in C until check is OK
    end
  end
}
```

**Flag and Rerun the same State**

In case you could reuse some code from state A for the check you would not want to copy it to C. Instead set a flag and do not advance the state, so that A is rerun, and because of the flag A knows that now it should perform the check.

```lua
FuncsSM = {
  ["A"] = function
    --...
    if getFlagSM("special") then
      -- error code
      setFlagSM("special", true, false) -- clears the flag
    end
    --...
    if special_option then
      setFlagSM("special", true) -- sets this flag for current state
      setFlowSM("A") 
    end
  end
}
```


## Presets

The SM uses the core's [`PresetsRTF`](core.md#PresetsRTF) in three places:
* **Flow**: The `setFlowSM` part of a preset holds [state parameters](#stateinfo). It is used by the return value of a state function (`return "hold"`), by `addExceptionSM` and by `preset=` in `FlowSM`. The module defines these presets (change or add your own):
* **Exceptions**: The `addException` part is used by `addExceptionSM` (see [Exceptions](#Exceptions)).
* **Texts**: The `texts` part of a preset named like a state (see [Events](#Events)).

```lua
PresetsRTF.auto   = {setFlowSM={restart=true, onload=false}}
PresetsRTF.hold   = {setFlowSM={advance=false, restart=false, onload=false}}
PresetsRTF.finish = {setFlowSM={next=-1, advance=false, restart=false, onload=false}}
```

## Member Variables

| Variable | Description | Type
|---|---|---|
| [`FlowSM`](#defaultflow) | A table of strings or tables, specifying the default order of the states | [(str/tab){}]
| [`FuncsSM`](#FuncsSM) | A table of state functions, one for each state: `FuncsSM.setup = function(ctx) … end`. | [func{}]

### FuncsSM<a id="FuncsSM"></a>

The table holding all state functions, i.e. when the SM is triggered the function with the name equal to the **current state** is called. The "ids" in the default flow defined in `FlowSM` must also reference to the same names.
* Function definition: `FuncsSM.<name> = function(stateinfo [tab]) ... return "preset" end`
* States are run inside a coroutine, thus they run in parallel to the rest of the code.
* A state must not call `runSM` itself, if the next state should be started immediately use `setFlowSM{restart=true}`.

**Parameters**

Parameter given to each function: For convenience a table `{prev=, state=, speed=}` is provided (info taken from `getStateSM` (second return) and the speed parameter from `runSM`.

**Return**

For convenience the flow can be defined with the name of a [preset](#Presets) as return value (its `setFlowSM` part is applied, instead of calling `setFlowSM`). Also see [`Flow Control`](#flowcontrol).

**Example**

```lua
FlowSM = {"init", "setup"}
FuncsSM = {
  ["init"] = function(stateinfo)
    ...
  end,
  ["setup"] = function(stateinfo)
    ...
    return "hold" -- the SM waits for a trigger before the next state is run
  end
}
```

## Function Summary

| Function | Description | Return | Pres
|---|---|---|---|
| [`addExceptionSM{preset= [str], type= [str], text= [str], data= [var]}`](#addExceptionSM) | Records an exception (core's `addException`) and applies the `setFlowSM` part of the preset according to the severity rule; `addExceptionSM("hold")` alone takes everything from the preset. Also see [Exceptions](#Exceptions). | [tab] | Preset
| [`getExceptionsSM()`](#Exceptions) | Returns 1) the exceptions collected since the current state started (entries as in core) and 2) the highest severity of them (0 if none). | 1) [tab{}]<br>2) [num] | -
| [`getFlagSM(name [str])`](#flags) | Returns the value of a flag, `nil` if not set. | [var] | -
| `getFlowIndexSM(state=current state [str])` | Returns the index number of the specified (or current) state within `FlowSM`.<br>* `false`: If not found<br>* `0`: SM never run<br>* `-1`: SM finished | [num] | -
| `getFlowNameSM(stateindex=current state [num])` | Returns the id (name) of the specified (or current) state within `FlowSM`.<br>* `false`: If index is out of bounds<br>* `""`: if SM never run or is finished | [str] | -
| [`getStateSM()`](#stateinfo) | Returns 1) the "current state" (string) and 2) a table with all [`state parameters`](#stateinfo) `{prev, state, next, advance, restart, onload}`. | 1) [str]<br>2) [tab] | -
| `isLockedSM()` | Returns `true` if the SM is currently locked, i.e. `smRun` will do nothing. Usually this is while the SM is running (main exceptions are dialogs).
| `isOrAfterFlowSM(state [str])` | Returns `true` if current state is equal to or past the specified state within `FlowSM`, `false` if it is before. Returns `nil` if either the current or the specified states are not found in `FlowSM`. | [bool] | -
| `isRunningSM()` | Returns `true` if a state is currently running, false if in sleep mode. | [bool] | -
| `isFinishedSM()` | Returns `true` if the last state has run (SM is permanently inactive). | [bool] | -
| `lockSM()` | If used while a state is running it serves as a flag to keep the SM locked after the state has finished (e.g. for dialogs). If used while in sleep mode the SM is locked, so a new state cannot be started. | - | -
| [`onEventSM(event [str], fn [func])`](#Events) | Registers a handler `fn(event, stateinfo)` for `start`, `end` or `sleep`. | - | -
| [`setFlagSM(name [str], value=true [var])`](#flags) | Sets a flag (any value); `false`/`nil` deletes it. | - | -
| [`setFlowSM{next= [str/num], advance= [bool], restart= [bool/num], onload= [bool]}`](#stateinfo) | This is the only way you should use to set the next state or to control the flow (except for return value of `FuncsSM` function). Named parameters only. Any specified parameter (not nil) will override any default values (e.g. `FlowSM`) when the next state is determined (forced behavior). | - | Prese 
| [`runSM(speed [num])`](#flowcontrol) | Runs the current state's function (`FuncsSM`) in a coroutine. This is the only way to start the SM. The state is only run, if no other state is currently running. After the state has finished the next state may be called immediately depending on `speed`. | - | -
| `unlockSM()` | Unlocks the SM so a new state can be started. Note: Only use this if no state is running, otherwise this will be ignored. Returns `true` if the lock was successful, otherwise `false`. | [bool] | -

***Pres: `Y`** = Prefs & Presets supported (all params); **`{params}`** = Presets all & named Prefs parameters supported; **`Preset`** = Only Presets, no Prefs; **`-`** = None supported*

## Function Details

### addExceptionSM(...)<a id="addExceptionSM"></a>

Records an exception and lets it influence the flow. See [Exceptions](#Exceptions) for the severity rule. The parameters are a table (or a preset name alone, see [`argsRTF`](core.md#argsRTF)).

**Parameters**

* **`preset`** [str]: The name of a [preset](#Presets); its `setFlowSM` part is applied (subject to the severity rule), its `addException` part gives the defaults for the following parameters. `nil`: no influence on the flow (the exception is only recorded and shown).
* **`type`** [str]: The exception type (`error`, `note`, `info`, see core's [`exceptionTypesRTF`](core.md#Exceptions)). Default: the preset's `addException.type`, else `note`.
* **`text`** [str]: The text shown to the players and kept with the exception.
* **`data`** [var]: Anything to keep with the exception (optional).

**Return**

* The exception entry `{type=, severity=, title=, color=, text=, data=}`.

**Example**

```lua
addExceptionSM{preset="hold", type="error", text="No location could be found. Please place one manually on the setup board."}
addExceptionSM{preset="rerun", type="note", text="Objective 2 is missing. Place a deck on the setup board, or one will be chosen randomly."}
-- with PresetsRTF.rerun = {setFlowSM={next="setupboard"}}
```


# Internal

## Member Variables

| Variable | Description | Type
|---|---|---|
| `lockedSM` | Is true if the SM is running, otherwise false (is used for `isRunningSM`). | [bool]
| `persistSM` | A **persistent** [(see module **core**)](core.md#persistentDataRTF) table to store data for the SM. | [tab]
| [`persistSM.state = {prev, state, next, advance, restart, onload}`](#persistSM.state) | All info for the current state. | [tab]

### persistSM.state<a id="persistSM.state"></a>

## Function Summary

| Function | Description | Return | Pres
|---|---|---|---|
| `advanceStateSM(speed [num])` | The code actually determining the next state (and may also call runSM() if restart~=false). It needs to be a separate function as it is called by runSM() after a state is finished and by a dialog when pressing OK. | - | -
| `onSaveLoadFuncsRTF.statemachine(event [str])` | Runs the the SM if the current state has `onload=true` (the function has `onSaveLoadFuncsRTF.order.statemachine = 190`). | - | -

***Pres: `Y`** = Prefs & Presets supported (all params); **`{params}`** = Presets all & named Prefs parameters supported; **`Preset`** = Only Presets, no Prefs; **`-`** = None supported*

## Functions

### advanceStateSM(...)

!!!!!!!!!!!!!!!!!!!!!!!!!!!!
Advances to the next state. This should only be called by runSM after a state has finished.
* **`advance=true`** [bool]: If true the current (pending) state is set to `next` or to the next state as defined in `FlowSM`. If this does not resolve to a valid state (i.e. a corresponding function in `FuncsSM` is present, or it exists in `FlowSM`) the state is set to empty and the SM will not run.
* **`next`** [str]: If advance is true and next specifies a valid state (checked like above) it is set as current


# Overhaul

## Changes from current code

* UIStateAdvance -> advanceStateSM
* setUIStateFlow -> setFlowSM
* UIRunStateMachine -> runSM
* UIStateLockout -> RunningSM (with reverse true/false)
* getUIStateIndexFromName -> getFlowIndexSM
* getUIStateNameFromIndex -> getFlowNameSM
* doneUIStateMachine -> isFinishedSM
* isUIState -> dropped
* isOrAfterUIState -> isOrAfterFlowSM
* setUIFlag/getUIFlag -> setFlagSM/getFlagSM (without the per-state scope)
* addUIStateException/getUIStateExceptions -> addExceptionSM/getExceptionsSM (the list is cleared when a state starts; removeUIStateExit dropped)
* UIExceptions -> PresetsRTF (`setFlowSM` and `addException` parts); the `goback` preset is dropped: an exception names the state to run again (`next="setupboard"`)
* UIStateTxt -> PresetsRTF.<state>.texts, shown by the game's event handlers (setSetupButtonText)
* runUIStateMachineOnLoad -> onSaveLoadFuncsRTF.statemachine

## Additional Info

* `persistSM`: is created in this module and registered with `regPersistentData("persistSM")` (core).
* A state is not told what triggered it (`runSM` has no such parameter). If a state needs to know, set a flag (`setFlagSM`) before calling `runSM`.
* The overrule mechanism for forcing to run the SM will not be implemented. It was never necessary and it contradicts the concept of a state machine.

## Test harness

`statemachine_test.lua`: a flow of dummy states recording their calls; cases: default order, jump by return value, `"hold"`/`"finish"`, speed rule (0/1/true), `onload` with a saved record, exceptions (hold, next=id, severity rule), flags across a reset, events (start/end/sleep, several handlers, a failing handler), `preset=` in `FlowSM`, a custom `FlowSM`/`FuncsSM` joined (after/before/replace/merge, string ids), lockout while running, unlock. Run via Execute, PASS/FAIL per case.
