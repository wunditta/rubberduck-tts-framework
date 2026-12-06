# Changelog

Format: [Keep a Changelog](https://keepachangelog.com), versions: [Semantic Versioning](https://semver.org).

## [Unreleased]

### Added

- core: `PresetsRTF` with `getPreset`/`setPreset` and the preset resolution in `argsRTF` (lone string, `preset=` key; precedence given > preset > prefs > default; `preset=` without an entry for the function: warning, key passed on)
- core: `argsRTF(specs, settings, name, ...)` takes the function's varargs, so `func("guid", 1)` works next to the keyed table and the preset forms; a single table argument is the parameter table if it has named keys, otherwise the first parameter (the flat list form `func({"guid", 1})` is gone)
- core: `addException` takes its parameters as a table (`{type=, text=, data=}`) and thereby a preset
- core: `addDebug(level, text, data)` writes notifications, warnings and errors for the coder to the console (`error` with a stack trace)
- core: tests for all of the above in `core_test.lua`
