# Dialog

Several features facilitate the usage of dialogs, especially graphical ones:
* Automatically stores each selected option of a dialog in a table
* Use button images for toggle buttons (on/off), radio buttons (only one of several can be active), etc (the trick: certain prefixes to the id of an element defines its behavior)
* Define dependencies (one selection also de/selects others) or blockers (prevent certain combinations) which are checked while the dialog is running
* Show certain parts of a dialog only under certain conditions, i.e. a dynamically built dialog

## UI XML of modules and addons

The Global UI XML of the game stays the user's file. Every module or addon that brings UI elements hands its XML to the dialog module as a *fragment* with an id (`addUIDLG(id, xml)`); the fragments are data and are stored in a table. Whenever a dialog needs a set of elements that is not in the UI yet, the module composes the user's XML plus the wanted fragments and sets the whole UI with `UI.setXml`; TTS has no call to add single elements. The user's XML is taken once at load, with the module's own fragments stripped (they are marked, so a pull after a save does not duplicate them).

`UI.setXml` rebuilds the UI, so everything set from code since the last composition is lost. The dialogs of this module restore their state from the options table anyway; code that changes other UI elements registers a refresh callback (`onUIRefreshDLG(fn)`), which the module calls after every composition, and sets its elements again from its own data there. Dialogs that show and hide parts of a fixed structure do this by attribute (`active`), not by composing.

This and many other modules are designed to allow addons to be loaded into the game (e.g. additional card decks or a whole new expansion). Addons can have their own code and can integrate into the core code without the need to change it (e.g. new states for the SM, additional steps in a setup procedure, or even a completely different setup procedure). For more info see [**`addons`**](addons.md).

This is a module of the "Rubberduck TTS Framework" and depends on these other modules: [**`core`**](core.md)
