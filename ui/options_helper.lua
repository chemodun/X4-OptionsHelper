--- Options Helper: draws the registered options pages when SirNukes Mod Support APIs is not installed.
--- MD side: md/options_helper.xml, which collects a page and passes it over in one table.
local ffi = require("ffi")
local C = ffi.C

ffi.cdef [[
  typedef uint64_t UniverseID;
  UniverseID GetPlayerID(void);
]]

local SCREEN = "Options_Helper"
local LIST_ID = "options_helper_list"
local BLACKBOARD = "$OptionsHelperPage"
local TEXT_PAGE = 1972092458

-- the options menu's own values (gameoptions.lua, config)
local config = {
  optionsLayer = 4,
  backarrow = "table_arrow_inv_left",
  backarrowOffsetX = 3,
  headerTextHeight = 34,
  standardTextHeight = 19,
  headerText = {
    font = "Zekton bold outlined",
    fontsize = 13,
    x = 5,
    y = 6,
    minRowHeight = 34,
    titleColor = Color["row_title"],
  },
  font = "Zekton outlined",
  fontsize = 10,
  textX = 5,
  textY = 2,
}

local optionsMenu = nil
local pages = {}
local listed = false
local selected = nil

-- MD booleans arrive as 0 and 1
local function toBool(value, default)
  if value == nil then
    return default
  end
  return value == true or value == 1
end

-- 'Helper.x' and 'Color.x' strings stand for the values of these Lua tables
local function constant(value)
  if type(value) ~= "string" then
    return value
  end
  local name, path = value:match("^(%a+)%.(.+)$")
  local result = (name == "Helper" and Helper) or (name == "Color" and Color) or nil
  if result == nil then
    return value
  end
  for key in path:gmatch("[^.]+") do
    result = type(result) == "table" and result[key] or nil
  end
  if result == nil then
    DebugError("Options Helper: unknown constant " .. value)
  end
  return result
end

local function buttonText(text)
  return text.text or "", {
    halign = text.halign,
    color = constant(text.color),
    x = config.textX,
    fontsize = config.fontsize,
  }
end

-- the event fields after the widget itself, by widget type
local events = {
  button = { name = "onClick", fields = {} },
  checkbox = { name = "onClick", fields = { "checked" } },
  dropdown = { name = "onDropDownConfirmed", fields = { "option_index" } },
  editbox = { name = "onEditBoxDeactivated", fields = { "text", "textchanged", "wasconfirmed" } },
  slidercell = { name = "onSliderCellConfirm", fields = { "value", "valuechanged" } },
}

local builders = {}

function builders.text(cell, item)
  cell:createText(item.text or "", {
    font = config.font,
    fontsize = constant(item.fontsize) or config.fontsize,
    x = config.textX,
    y = config.textY,
    height = constant(item.height),
    halign = item.halign,
    color = constant(item.color),
    titleColor = constant(item.titleColor),
    wordwrap = toBool(item.wordwrap, false),
    mouseOverText = item.mouseOverText,
  })
end

function builders.checkbox(cell, item)
  cell:createCheckBox(toBool(item.checked, false), {
    active = toBool(item.active, true),
    x = item.x,
    width = constant(item.width),
    height = constant(item.height),
    mouseOverText = item.mouseOverText,
  })
end

function builders.dropdown(cell, item)
  local options = {}
  for i, option in ipairs(item.options or {}) do
    -- the menu hands the id of the chosen option back, MD looks it up by position
    option.id = i
    option.text = option.text or ""
    option.icon = option.icon or ""
    option.displayremoveoption = false
    options[i] = option
  end
  cell:createDropDown(options, {
    startOption = item.startOption,
    active = toBool(item.active, true),
    height = config.standardTextHeight,
    mouseOverText = item.mouseOverText,
  }):setTextProperties({ x = config.textX, fontsize = config.fontsize })
end

function builders.slidercell(cell, item)
  local min = item.min or 0
  local max = item.max or 0
  cell:createSliderCell({
    min = min,
    max = max,
    start = math.max(min, math.min(max, item.start or 0)),
    step = item.step,
    suffix = item.suffix,
    readOnly = toBool(item.readOnly, false),
    hideMaxValue = true,
    height = config.standardTextHeight,
    mouseOverText = item.mouseOverText,
  }):setText("", { x = config.textX, fontsize = config.fontsize })
end

function builders.button(cell, item)
  cell:createButton({
    active = toBool(item.active, true),
    height = config.standardTextHeight,
    mouseOverText = item.mouseOverText,
  }):setText(buttonText(item.text or {}))
end

function builders.editbox(cell, item)
  local text = item.text or {}
  cell:createEditBox({
    defaultText = item.defaultText,
    maxChars = item.maxChars,
    active = toBool(item.active, true),
    mouseOverText = item.mouseOverText,
  }):setText(text.text or "", { halign = text.halign })
end

local function connect(cell, page, index, item, rowIndex)
  local event = events[item.type]
  if not event then
    return
  end
  cell.handlers[event.name] = function(_, ...)
    local values = { ... }
    local response = {
      serial = page.serial,
      item = index,
      type = item.type,
      event = event.name,
      row = rowIndex,
      col = item.col,
    }
    for i, field in ipairs(event.fields) do
      response[field] = values[i]
    end
    response.option_index = tonumber(response.option_index)
    AddUITriggeredEvent(SCREEN, "event", response)
  end
end

local function addItems(ftable, page)
  local columns = page.columns + 1
  local row = nil
  local rowIndex = 0

  local function add(index, item)
    if item.command == "Add_Row" then
      row = ftable:addRow(toBool(item.selectable, true), { bgColor = Color["row_background"] })
      rowIndex = rowIndex + 1
    elseif item.command == "Add_Submenu_Link" then
      optionsMenu.displayOption(ftable, { id = item.id, name = item.text, submenu = item.id }, columns)
    else
      item.col = item.col or 1
      -- column 1 is the one under the back arrow
      local col = item.col + 1
      local cell = row and row[col]
      if not cell then
        error("no cell in column " .. tostring(item.col))
      end
      if item.colSpan then
        cell:setColSpan(math.max(1, math.min(item.colSpan, columns - col + 1)))
      end
      builders[item.type](cell, item)
      connect(cell, page, index, item, rowIndex)
    end
  end

  for index, item in ipairs(page.items or {}) do
    local ok, message = pcall(add, index, item)
    if not ok then
      DebugError(string.format("Options Helper: page '%s', item %d (%s %s): %s", page.id, index, tostring(item.command), tostring(item.type), tostring(message)))
    end
  end
end

local function showPage(page)
  local menu = optionsMenu
  page.columns = page.columns or 1

  Helper.clearTableConnectionColumn(menu, 2)
  local frame = menu.createOptionsFrame()

  -- the options table goes first: vanilla's viewCreated keeps the first table as menu.optionTable
  local ftable = frame:addTable(page.columns + 1, { tabOrder = 1, wraparound = true, x = menu.table.x, y = menu.table.y, width = menu.table.width })
  ftable:setColWidth(1, menu.table.arrowColumnWidth, false)

  local titletable = frame:addTable(2, { tabOrder = 2, x = menu.table.x, y = menu.table.y, width = menu.table.width, skipTabChange = true })
  titletable:setColWidth(1, menu.table.arrowColumnWidth, false)
  local row = titletable:addRow(true, { fixed = true, bgColor = Color["row_background"] })
  row[1]:setBackgroundColSpan(2)
  row[1]:createButton({ height = config.headerTextHeight }):setIcon(config.backarrow, { x = config.backarrowOffsetX })
  row[1].handlers.onClick = function() return menu.onCloseElement("back") end
  row[2]:createText(page.title or "", config.headerText)

  local titleHeight = titletable:getVisibleHeight() + Helper.borderSize
  ftable.properties.y = menu.table.y + titleHeight
  ftable.properties.maxVisibleHeight = menu.table.height - titleHeight

  addItems(ftable, page)

  ftable:setTopRow(menu.preselectTopRow)
  menu.preselectTopRow = nil
  menu.preselectOption = nil
  if selected and selected.row and selected.row <= #ftable.rows then
    ftable:setSelectedRow(selected.row)
    ftable:setSelectedCol(selected.col or 0)
  end
  selected = nil

  titletable:addConnection(1, 1, true)
  ftable:addConnection(2, 1)

  frame:display()
end

-- MD answers with the page a frame or two later, the old frame stays on screen until then
local function requestPage(id)
  local menu = optionsMenu
  menu.userQuestion = nil
  AddUITriggeredEvent(menu.name, "menu_" .. id)

  if menu.currentOption ~= id then
    selected = nil
  elseif menu.optionTable and Helper.currentTableRow[menu.optionTable] then
    selected = { row = Helper.currentTableRow[menu.optionTable], col = Helper.currentTableCol[menu.optionTable] }
  end

  Helper.clearDataForRefresh(menu, config.optionsLayer)
  menu.selectedOption = nil
  menu.currentOption = id
  AddUITriggeredEvent(SCREEN, "open", id)
end

local function onPage()
  local player = ConvertStringTo64Bit(tostring(C.GetPlayerID()))
  local page = GetNPCBlackboard(player, BLACKBOARD)
  SetNPCBlackboard(player, BLACKBOARD, nil)
  if not page or not optionsMenu or optionsMenu.currentOption ~= page.id then
    return
  end
  if page.id == LIST_ID and page.items then
    table.sort(page.items, function(a, b) return (a.text or "") .. a.id < (b.text or "") .. b.id end)
  end
  showPage(page)
end

local function onRefresh()
  if optionsMenu and pages[optionsMenu.currentOption] then
    optionsMenu.refresh()
  end
end

-- Both wraps end in a tail call: with a mod function on the stack the game refuses vanilla's online calls in Protected UI Mode.
local function hookOptionsMenu()
  optionsMenu = Helper.getMenu("OptionsMenu")
  local displayOption = optionsMenu.displayOption
  local submenuHandler = optionsMenu.submenuHandler

  optionsMenu.displayOption = function(ftable, option, numCols)
    if listed and option.id == "settings" and optionsMenu.currentOption == "main" and not optionsMenu.isStartmenu then
      displayOption(ftable, { id = LIST_ID, name = ReadText(TEXT_PAGE, 100), submenu = LIST_ID })
    end
    return displayOption(ftable, option, numCols)
  end

  optionsMenu.submenuHandler = function(option)
    if option and pages[option] then
      return requestPage(option)
    end
    return submenuHandler(option)
  end
end

-- MD registers pages here only when SirNukes Mod Support APIs is missing, so with it the options menu stays untouched
local function onRegistered(_, id)
  if not optionsMenu then
    hookOptionsMenu()
    pages[LIST_ID] = true
  end
  pages[id] = true
end

RegisterEvent("OptionsHelper.Registered", onRegistered)
RegisterEvent("OptionsHelper.Listed", function() listed = true end)
RegisterEvent("OptionsHelper.Page", onPage)
RegisterEvent("OptionsHelper.Refresh", onRefresh)
RegisterEvent("OptionsHelper.Relay", function() AddUITriggeredEvent(SCREEN, "relayed") end)

GameReady.Register(function() AddUITriggeredEvent(SCREEN, "ready") end, "options_helper")
