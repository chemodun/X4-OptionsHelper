# Options Helper

A library mod for **X4: Foundations** that provides reusable MD (Mission Director) script libraries for building the options pages of mods, shown under *Extension Options* in the game's menu.

Instead of repeating the widget-construction boilerplate in every mod, declare your menu sections using the `Options_Helper` libraries and wire up a single handler cue per widget type.

## Requirements

- **X4: Foundations** version 8.00 or newer
- **SirNukes Mod Support APIs** version 1.95 or higher *(optional)*: when it is installed, the pages are shown by its Simple Menu API, together with the pages of all mods that use that API directly. Without it Options Helper adds *Extension Options* to the game's menu and shows the pages itself. The menu keeps the title players know from SirNukes' menu. Where a translated title exists that differs from it, the menu also has an *Options Helper* page with the setting *Translate the menu title*; in English, German and Japanese there is no such page.

## Installation

Place the `options_helper/` folder in your X4 extensions directory alongside your other mods.

## Save state

**No** (removing the extension does not break saves).

## API Reference

All libraries live in the `md.Options_Helper` namespace. Widget-building libraries use `purpose="run_actions"` (called with `<run_actions ref="...">`) while layout and event-processing libraries use `purpose="include_actions"` (called with `<include_actions ref="...">`).

### Menu cues

These cues stand in for the `md.Simple_Menu_API` cues `Reloaded`, `Register_Options_Menu`, `Refresh_Menu` and `Add_Submenu_Link`, so a mod that only builds an options page references `md.Options_Helper` alone. Such a mod works with and without `SirNukes Mod Support APIs`, and does not need it as a dependency.

Two rules for a page that has to work without `SirNukes Mod Support APIs`:

- Use only `md.Options_Helper` on the page, no `md.Simple_Menu_API` cue.
- Add everything to the page directly in the `$onOpen` cue (or in cues it signals with `signal_cue_instantly`). A row added later, after a `delay` or a `signal_cue`, is left out and named in the debug log.

#### `Reloaded` - cue

Signalled on every game load and UI reload. Register the options menu in a cue that listens to it.

```xml
<event_cue_signalled cue="md.Options_Helper.Reloaded" />
```

#### `Register` - cue

Registers an options menu in the Extension Options list. Signal it each time `Reloaded` is signalled. The param is a table, the same as for `md.Simple_Menu_API.Register_Options_Menu`.

- `$id` *(required)* - Unique string id of the menu
- `$title` *(required)* - Text or text DB reference shown in the menu list and as the page title
- `$columns` *(required)* - Number of columns of the page
- `$onOpen` *(required)* - Cue signalled to build the page
- `$private` *(optional)* - `1` keeps the menu out of the Extension Options list, for a page opened by `Add_Submenu_Link`

```xml
<signal_cue_instantly cue="md.Options_Helper.Register"
  param="table[
    $id      = 'my_mod_options',
    $columns = 12,
    $title   = {1972092401, 1},
    $onOpen  = My_Menu_Open,
  ]" />
```

#### `Refresh_Menu` - cue

Rebuilds the open options page: clears it and signals its `$onOpen` cue again. Use it from a handler whose change alters what the page shows.

```xml
<signal_cue_instantly cue="md.Options_Helper.Refresh_Menu" />
```

#### `Add_Submenu_Link` - cue

Adds a row that opens another registered options menu, normally one registered with `$private = 1`. The param is a table, the same as for `md.Simple_Menu_API.Add_Submenu_Link`.

- `$text` *(required)* - Text or text DB reference shown in the row
- `$id` *(required)* - Id of the menu to open, as registered

```xml
<signal_cue_instantly cue="md.Options_Helper.Add_Submenu_Link"
  param="table[$text = {1972092401, 140}, $id = 'my_mod_sub_options']" />
```

### Layout libraries

#### `Add_Empty_Row` - `include_actions`

Adds a thin visual separator row (border height) to the current options menu.

```xml
<include_actions ref="md.Options_Helper.Add_Empty_Row" />
```

#### `Add_Title_Row` - `run_actions`

Adds a centred section title row followed by an empty separator row.

- `title` *(required)* - Text string or text DB reference `{page, id}`
- `columns` *(default: `12`)* - Number of columns in the menu
- `textColor` *(default: `null`)* - Title color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the title

```xml
<run_actions ref="md.Options_Helper.Add_Title_Row">
  <param name="title" value="{1972092401, 100}" />
  <param name="columns" value="12" />
</run_actions>
```

#### `Add_Text_Row` - `run_actions`

Adds a text cell: a note, a description, or a label for the widgets that follow on the same row. Automatically starts a new row when `col == 1`.

- `text` *(required)* - Text string or text DB reference `{page, id}`
- `col` *(default: `1`)* - Column for the text cell
- `colSpan` *(default: `12`)* - Column span for the text cell
- `halign` *(default: `'left'`)* - Horizontal alignment of the text
- `wordwrap` *(default: `false`)* - Whether a long text wraps over several lines
- `selectable` *(default: `false`)* - Whether the new row can take the selection; set `true` when widgets follow on the row
- `textColor` *(default: `null`)* - Text color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the text

```xml
<run_actions ref="md.Options_Helper.Add_Text_Row">
  <param name="text" value="{1972092401, 105}" />
  <param name="wordwrap" value="true" />
</run_actions>
```

### Widget libraries

#### `Add_Checkbox` - `run_actions`

Adds a checkbox widget with a text label to its right. Automatically starts a new row when `col == 1`.

- `id` *(required)* - String identifier - used to build the widget id and the echo key `$<id>`
- `col` *(default: `1`)* - Column for the checkbox widget
- `textColSpan` *(default: `1`)* - Column span for the label text cell
- `text` *(default: `''`)* - Label text or text DB reference
- `textColor` *(default: `null`)* - Label color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `data` *(required)* - Table holding the current value at key `$<id>`
- `active` *(default: `true`)* - Whether the widget is interactive
- `handle` *(default: `null`)* - Cue to signal on click
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the label and the checkbox

**Handler echo fields:**

- `event.param.$echo.$valueId` - table key string, e.g. `'$mySetting'`
- `event.param.$checked` - int `0` or `1` after the click

```xml
<run_actions ref="md.Options_Helper.Add_Checkbox">
  <param name="id" value="'mySetting'" />
  <param name="col" value="1" />
  <param name="textColSpan" value="11" />
  <param name="text" value="{1972092401, 110}" />
  <param name="data" value="@$mySettings" />
  <param name="handle" value="Handle_Checkbox" />
</run_actions>
```

#### `Add_Dropdown` - `run_actions`

Adds a label text cell followed by a dropdown widget on the same row. Automatically starts a new row when `col == 1`.

- `id` *(required)* - String identifier - used to build the widget id and the echo key `$<id>`
- `options` *(required)* - List of `[$text = ..., $value = ...]` option entries
- `currentIndex` *(default: `1`)* - 1-based index of the initially selected option
- `col` *(default: `1`)* - Column for the label text cell
- `textColSpan` *(default: `1`)* - Column span for the label
- `text` *(default: `''`)* - Label text or text DB reference
- `textColor` *(default: `null`)* - Label color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `dropdownColSpan` *(default: `1`)* - Column span for the dropdown widget
- `active` *(default: `true`)* - Whether the widget is interactive
- `handle` *(default: `null`)* - Cue to signal on option confirm
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the label and the dropdown

**Handler echo fields:**

- `event.param.$echo.$valueId` - table key string, e.g. `'$myOption'`
- `event.param.$option.$value` - value of the selected option

```xml
<run_actions ref="md.Options_Helper.Add_Dropdown">
  <param name="id" value="'myOption'" />
  <param name="options" value="$myOptions" />
  <param name="currentIndex" value="$currentIndex" />
  <param name="col" value="1" />
  <param name="textColSpan" value="7" />
  <param name="text" value="{1972092401, 120}" />
  <param name="dropdownColSpan" value="5" />
  <param name="handle" value="Handle_Dropdown" />
</run_actions>
```

#### `Add_Slider` - `run_actions`

Adds a label and a slider: a non-selectable label row above the slider row, or one shared row when `textColSpan` is set.

- `id` *(required)* - String identifier - used to build the widget id and the echo key `$<id>`
- `text` *(default: `''`)* - Label text or text DB reference shown above the slider
- `textColor` *(default: `null`)* - Label color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `colSpan` *(default: `1`)* - Column span for the slider cell (and label when `textColSpan` is not set)
- `textColSpan` *(default: `null`)* - Column span for the label text cell. When set, the label and slider share one row; when `null`, they occupy separate rows
- `min` *(default: `0`)* - Minimum slider value
- `max` *(default: `100`)* - Maximum slider value
- `step` *(default: `1`)* - Step increment between slider positions
- `suffix` *(default: `''`)* - String appended to the displayed current value
- `data` *(required)* - Table holding the current value at key `$<id>`. A value outside `min`..`max` starts the slider at the nearest limit; the stored value changes only when the player moves the slider
- `readOnly` *(default: `false`)* - Whether the slider is display-only
- `handle` *(default: `null`)* - Cue to signal on slider confirm
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the label and the slider

**Handler echo fields:**

- `event.param.$echo.$valueId` - table key string, e.g. `'$mySlider'`
- `event.param.$value` - confirmed longfloat value

```xml
<run_actions ref="md.Options_Helper.Add_Slider">
  <param name="id" value="'myThreshold'" />
  <param name="min" value="0" />
  <param name="max" value="1000000" />
  <param name="step" value="1000" />
  <param name="text" value="{1972092401, 130}" />
  <param name="suffix" value="' Cr'" />
  <param name="colSpan" value="12" />
  <param name="data" value="@$mySettings" />
  <param name="handle" value="Handle_Slider" />
</run_actions>
```

#### `Add_Button` - `run_actions`

Adds a label text cell followed by a button widget on the same row. Automatically starts a new row when `col == 1`.

- `id` *(required)* - String identifier - used to build the widget id and the echo key `$<id>`
- `col` *(default: `1`)* - Column for the label text cell
- `textColSpan` *(default: `1`)* - Column span for the label
- `text` *(default: `''`)* - Label text or text DB reference shown to the left of the button
- `textColor` *(default: `null`)* - Label color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `buttonColSpan` *(default: `1`)* - Column span for the button widget
- `buttonText` *(default: `''`)* - Text or text DB reference shown on the button face
- `buttonAlign` *(default: `'center'`)* - Horizontal alignment of the button text
- `buttonColor` *(default: `null`)* - Color of the button text (engine default when `null`)
- `active` *(default: `true`)* - Whether the widget is interactive
- `handle` *(default: `null`)* - Cue to signal on button click
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the label and the button

**Handler echo fields:**

- `event.param.$echo.$valueId` - table key string, e.g. `'$myButton'`

```xml
<run_actions ref="md.Options_Helper.Add_Button">
  <param name="id" value="'myAction'" />
  <param name="col" value="1" />
  <param name="textColSpan" value="8" />
  <param name="text" value="'Perform action'" />
  <param name="buttonColSpan" value="4" />
  <param name="buttonText" value="'Run'" />
  <param name="handle" value="Handle_Button" />
</run_actions>
```

#### `Add_EditBox` - `run_actions`

Adds a label text cell followed by a text edit box on the same row. Automatically starts a new row when `col == 1`.

- `id` *(required)* - String identifier - used to build the widget id and the echo key `$<id>`
- `col` *(default: `1`)* - Column for the label text cell
- `textColSpan` *(default: `1`)* - Column span for the label
- `text` *(default: `''`)* - Label text or text DB reference shown to the left of the edit box
- `textColor` *(default: `null`)* - Label color, a `Color` name such as `'Color.text_inactive'` (normal text color when `null`)
- `boxColSpan` *(default: `1`)* - Column span for the edit box
- `data` *(required)* - Table holding the current string at key `$<id>`
- `defaultText` *(default: `''`)* - Text shown while the box is empty
- `maxChars` *(default: `50`)* - Maximum number of characters
- `active` *(default: `true`)* - Whether the widget is interactive
- `handle` *(default: `null`)* - Cue to signal when the box is deselected
- `mouseOverText` *(default: `''`)* - Text or text DB reference shown on mouse over the label and the edit box

**Handler echo fields:**

- `event.param.$echo.$valueId` - table key string, e.g. `'$myText'`
- `event.param.$text` - the text in the box
- `event.param.$textchanged` - the text changed since the box was activated
- `event.param.$wasconfirmed` - `false` when the player pressed Escape, which also empties the box

```xml
<run_actions ref="md.Options_Helper.Add_EditBox">
  <param name="id" value="'myText'" />
  <param name="col" value="1" />
  <param name="textColSpan" value="4" />
  <param name="text" value="'Name'" />
  <param name="boxColSpan" value="8" />
  <param name="data" value="@$mySettings" />
  <param name="handle" value="Handle_EditBox" />
</run_actions>
```

### Event-processing libraries

These libraries are `include_actions` - they run inline inside your handler cue, where `event.param` is in scope. Before calling, assign `$resultTable` to the table you want written.

#### `Process_Dropdown_Changed` - `include_actions`

Reads `event.param.$echo.$valueId` and `event.param.$option.$value`, writes the selected value into `$resultTable`.

```xml
<cue name="Handle_Dropdown" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <set_value name="$resultTable" exact="@$mySettings" />
    <include_actions ref="md.Options_Helper.Process_Dropdown_Changed" />
    <remove_value name="$resultTable" />
  </actions>
</cue>
```

#### `Process_Slider_Changed` - `include_actions`

Reads `event.param.$echo.$valueId` and `event.param.$value`, writes the confirmed slider value into `$resultTable`.

```xml
<cue name="Handle_Slider" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <set_value name="$resultTable" exact="@$mySettings" />
    <include_actions ref="md.Options_Helper.Process_Slider_Changed" />
    <remove_value name="$resultTable" />
  </actions>
</cue>
```

#### `Process_Checkbox_Changed` - `include_actions`

Reads `event.param.$echo.$valueId` and `event.param.$checked` (int `0`/`1`), writes the checked state into `$resultTable`.

```xml
<cue name="Handle_Checkbox" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <set_value name="$resultTable" exact="@$mySettings" />
    <include_actions ref="md.Options_Helper.Process_Checkbox_Changed" />
    <remove_value name="$resultTable" />
  </actions>
</cue>
```

#### `Process_EditBox_Changed` - `include_actions`

Reads `event.param.$echo.$valueId` and `event.param.$text`, writes the text into `$resultTable` only when it was changed and confirmed (Escape leaves the stored value as it was).

```xml
<cue name="Handle_EditBox" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <set_value name="$resultTable" exact="@$mySettings" />
    <include_actions ref="md.Options_Helper.Process_EditBox_Changed" />
    <remove_value name="$resultTable" />
  </actions>
</cue>
```

## Game Ready (Lua)

`ui/game_ready.lua` runs Lua functions once the game world is loaded and MD scripts listen: after a game load, after the start of a new game and after `/reloadui`. Each function runs once per load. It replaces `Register_OnLoad_Init` of `SirNukes Mod Support APIs` for mods that do not use anything else from there.

```lua
GameReady.Register(function()
  -- C.GetPlayerID() is valid here, blackboards can be read, MD receives ui events
end, "my_mod")
```

The second parameter is the name shown in the debug log if the function fails.

**With Options Helper as a dependency**: list the addon in your `ui.xml`, the global `GameReady` is there when your file runs.

```xml
<environment type="menus">
  <dependency name="options_helper" />
  <file name="ui/my_mod.lua" />
</environment>
```

**Without Options Helper**: copy `game_ready.lua` unchanged into your mod and list it before your own files.

```xml
<environment type="menus">
  <file name="ui/game_ready.lua" />
  <file name="ui/my_mod.lua" />
</environment>
```

Any number of mods can bring their own copy. All copies share one `GameReady`: the first one listens to the game, a newer version only replaces the functions, and every registered function still runs once.

## Complete Usage Example

```xml
<!-- Register your menu on API reload -->
<cue name="Register_Menu" instantiate="true">
  <conditions>
    <event_cue_signalled cue="md.Options_Helper.Reloaded" />
  </conditions>
  <actions>
    <signal_cue_instantly cue="md.Options_Helper.Register"
      param="table[
        $id      = 'my_mod_options',
        $columns = 12,
        $title   = 'My Mod Options',
        $onOpen  = My_Menu_Open,
      ]" />
  </actions>
</cue>

<!-- Build menu content on open -->
<cue name="My_Menu_Open" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <!-- load your settings table into $mySettings here -->

    <include_actions ref="md.Options_Helper.Add_Empty_Row" />
    <run_actions ref="md.Options_Helper.Add_Title_Row">
      <param name="title" value="'General Settings'" />
    </run_actions>

    <run_actions ref="md.Options_Helper.Add_Checkbox">
      <param name="id" value="'enabled'" />
      <param name="col" value="1" />
      <param name="textColSpan" value="11" />
      <param name="text" value="'Enable feature'" />
      <param name="data" value="@$mySettings" />
      <param name="handle" value="Handle_Checkbox" />
    </run_actions>

    <run_actions ref="md.Options_Helper.Add_Slider">
      <param name="id" value="'threshold'" />
      <param name="min" value="0" />
      <param name="max" value="100000" />
      <param name="step" value="1000" />
      <param name="text" value="'Minimum threshold'" />
      <param name="suffix" value="' Cr'" />
      <param name="colSpan" value="12" />
      <param name="data" value="@$mySettings" />
      <param name="handle" value="Handle_Slider" />
    </run_actions>
  </actions>
</cue>

<!-- Handlers -->
<cue name="Handle_Checkbox" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <set_value name="$resultTable" exact="@$mySettings" />
    <include_actions ref="md.Options_Helper.Process_Checkbox_Changed" />
    <remove_value name="$resultTable" />
    <!-- persist $mySettings here -->
  </actions>
</cue>

<cue name="Handle_Slider" instantiate="true">
  <conditions><event_cue_signalled /></conditions>
  <actions>
    <set_value name="$resultTable" exact="@$mySettings" />
    <include_actions ref="md.Options_Helper.Process_Slider_Changed" />
    <remove_value name="$resultTable" />
    <!-- persist $mySettings here -->
  </actions>
</cue>
```

## Credits

- **Author**: Chem O`Dun, on [Nexus Mods](https://next.nexusmods.com/profile/ChemODun/mods?gameId=2659) and [Steam Workshop](https://steamcommunity.com/id/chemodun/myworkshopfiles/?appid=392160)
- *"X4: Foundations"* is a trademark of [Egosoft](https://www.egosoft.com).

## Acknowledgements

- [EGOSOFT](https://www.egosoft.com) - for the X series.
- [SirNukes](https://next.nexusmods.com/profile/sirnukes?gameId=2659) - for the `Mod Support APIs`, which show the options pages when installed.

## Changelog

### [1.50] - 2026-12-??

- `SirNukes Mod Support APIs` is optional now. Without it Options Helper adds *Extension Options* to the game's menu and shows the options pages itself, with the same libraries, cues and handler fields. In languages where SirNukes' title of that menu stays English, a setting on the new *Options Helper* page shows a translated one.
- `GameReady`: new Lua function to run code once the game is loaded, in its own file `ui/game_ready.lua` that other mods can bring along.

### [1.40] - 2026-11-22

- `Reloaded`, `Register`, `Refresh_Menu`, `Add_Submenu_Link`: new cues to register, refresh and link options menus without referencing `md.Simple_Menu_API`.
- `Add_Text_Row`: new library that adds a text cell, as a note or as a label for the widgets on the same row.
- `textColor`: new optional text color parameter for `Add_Title_Row`, `Add_Checkbox`, `Add_Dropdown`, `Add_Slider`, `Add_Button` and `Add_EditBox`.

### [1.32] - 2026-10-30

- `Add_Slider`: a saved value outside `min`..`max` no longer breaks the whole options page.

### [1.31] - 2026-10-30

- `Add_Title_Row`: new optional `mouseOverText` parameter, shown on mouse over the title.

### [1.30] - 2026-10-30

- `mouseOverText`: new optional parameter for `Add_Checkbox`, `Add_Dropdown`, `Add_Slider`, `Add_Button` and `Add_EditBox`, shown on mouse over the label and the widget.

### [1.20] - 2026-10-08

- `Add_EditBox`: new library that adds a label text cell followed by a text edit box on the same row.
- `Process_EditBox_Changed`: new library that stores a confirmed edit box text into `$resultTable`.

### [1.10] - 2026-06-20

- `Add_Button`: new library that adds a label text cell followed by a button widget on the same row, with configurable button text, alignment, color, and click handler.
- `Add_Slider`: added optional `textColSpan` parameter. When set, the label and slider render in a single row (label in `textColSpan` columns, slider immediately to its right); when omitted the original two-row layout is preserved.

### [1.00] - 2026-04-27

- Initial public release.
- `Add_Empty_Row` - visual separator row.
- `Add_Title_Row` - centred section title row with separator.
- `Add_Checkbox` - checkbox widget with label, `active` and `handle` params.
- `Add_Dropdown` - dropdown widget with label, `active` and `handle` params.
- `Add_Slider` - slider widget with label, `readOnly` and `handle` params.
- `Process_Checkbox_Changed`, `Process_Slider_Changed`, `Process_Dropdown_Changed` - inline event-processing libraries that write the received value into `$resultTable`.
