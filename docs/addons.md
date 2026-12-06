# Addons

This is not a module but the one place to explain the concept and how to utilize it. Addons in this context means that you can write your game with the framework and then allow to additively load addons, which may have their own code, i.e. from simply adding additional decks to adding expansions with its own setup procedure or dialog options. This way it would be possible to develop a game and others may provide such addons.

The major backing concept is that eveything dynamic is based on tables (e.g. simple tables as the states in the **statemachine** in `FuncSM`, or parametrized tables like for the **workflows**). Addon specific things are injected into those tables with a powerful function [`joinTree`](#joinTree).


## joinTree
* A set's `FlowSM`, `FuncsSM` and `TextsSM` are joined onto the core's by function "joinTree" (see docu in module "core") when the set is recognised (the "custom" state), before the dialog. `FlowSM` elements are addressed by id; the string form joins as its own id (so `"faction"` twice adds nothing). A set introduces a new state by adding it to `FlowSM` (`after=`/`before=`) with its function in `FuncsSM`, and replaces a state by defining the same key in `FuncsSM`.

## Data joins, code does not<a id="codeboundary"></a>

Everything an addon can express as data joins the framework's tables without restriction: decks and card definitions, boards and places (`boardsRTF`, `placesRTF`), snap and zone descriptions, presets and prefs, texts, dialog definitions, new states in `FlowSM` and their order, options. The framework's own functions do the work with that data inside Global, with objects, coroutines and callbacks as usual. An addon that only declares things and runs its states with the framework's generic builders and its own parameters never meets the limit described here. The limit concerns one thing only: **code the addon brings itself** (a state function with its own logic, a custom dialog handler, a special placement rule).

**How TTS works** (verified 19 Nov 2026 in the game): every object runs its script in its own Lua state; only objects on the table run scripts (not those inside bags or decks). Between objects only data travels: `call`, `getVar`/`setVar`, `getTable`/`setTable` hand over copies, in which functions and object references are lost. Code cannot be added to Global at runtime: `Global.setLuaScript` changes the script in memory, but the new code is not executed and the change is not written into the save (a save and load afterwards brings back the old script). Only an object's `setLuaScript` takes effect at once (the object reloads its script). Code therefore exists only where it was written: in Global, or in the script of an object on the table.

**Consequences for an addon with own code** (its object, e.g. the box of a custom set, must stay on the table; it does not need an `onLoad`, the framework pulls its declaration when it is ready):

* The addon's functions cannot be joined into `FuncsSM` or any other table; a function is referenced instead: `{obj=<GUID of the object>, fn=<function name>}`. Wherever the framework expects a function it accepts both forms and runs them through one wrapper: a function is called, a reference is run as `getObjectFromGUID(obj).call(fn, params)`. The same applies to callbacks the addon passes to the framework.
* Addon code calls the framework through `Global.call("placeObj", {...})` (a short wrapper like `RTF("placeObj", {...})` makes this readable): exactly one parameter table, data only, data back. The preset and keyed-table forms of [Function Calls](../README.md#functioncalls) are the forms available.
* Objects are handed over as GUIDs in both directions and resolved on the receiving side.
* No waiting across the boundary: `call` returns at once, so an addon function cannot keep the framework waiting by itself, and the framework's coroutine functions return to the addon before they are done. Waiting is done by the framework's side, see [Asynchronous addon code](#async).
* Errors do not cross the boundary: a Lua error in the called function is reported in the addon's script, the caller gets nil. Both sides return an explicit result, and the wrapper treats a missing result as an error, so a broken addon does not fail silently.
* The addon's own state is not in Global's persistent data: it goes into `persistentDataRTF` through `Global.call("setPersist", ...)` (preferred, survives a replaced object), or into the object's own save state.
* Discovery and identity: the framework finds the object by a tag or a known function; the declaration carries an id and a version, so a double registration is refused, several addons are ordered, and uninstalling is removing the object (the joined tables are rebuilt on every load anyway).
* Every `call` serializes its tables: fine for setup and state transitions, not for per-frame work or tight loops over many objects; such work is done inside the addon on a list fetched once.

Design rule that follows: whenever an addon would need code for something, first ask whether a declarative parameter of a framework builder could do it instead.

### Asynchronous addon code<a id="async"></a>

The framework runs every state and every builder inside a coroutine, so it can wait; the addon cannot. The pattern is therefore: the addon function returns immediately, the framework's coroutine waits for a completion signal, the addon sends it when done.

* **Addon side**: a function that needs time (uses `Wait`, its own coroutine, a dialog) returns `{async=true}` at once; when it is finished it calls `Global.call("doneRTF", {obj=self.getGUID(), fn="<its name>", result=<what it would have returned>})`. A function that finishes synchronously just returns its result; nothing changes for it.
* **Framework side, the wrapper** (`callRTF(callee, params)`): for a function it returns the function's result. For a reference it runs `obj.call(fn, params)`; if the result is `{async=true}` it yields (`coroutine.yield(0)`, once per frame) until `doneRTF` has stored a result for this `obj`/`fn`, then returns that result; a missing result (nil) is an error (see above). The wrapper must therefore be called from within a coroutine, which is the case in `runSM` and in the builders.
* **`runSM`**: nothing else changes: it calls the state function through the wrapper instead of directly and gets the state's return value the usual way, whether the state was a function, a synchronous reference or an asynchronous one; the texts, events and flow handling after the call stay as they are.
* **A new builder or framework function taking a callback**: it takes the callback as function or reference, runs it through the wrapper at the point where it would have called the function, and does not care which it was. Callback results are data (a GUID list, a flow table), never objects or functions.
* **Timeouts**: `callRTF` takes an optional `timeout` (seconds); when it elapses without `doneRTF`, the wrapper returns an error result, so a dead addon cannot hang the state machine.
