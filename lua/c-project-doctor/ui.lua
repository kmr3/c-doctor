local M = {}

local function diagnostic_line(diagnostic)
  local location = diagnostic.relative_file or "Makefile"
  if diagnostic.lnum then
    location = location .. ":" .. diagnostic.lnum
  end
  return string.format("[%s] %s - %s", diagnostic.kind, location, diagnostic.message)
end

local function display_lines(diagnostics, root)
  local lines = {
    "c-project-doctor.nvim",
    string.rep("=", 24),
    "Project: " .. root,
    "",
  }

  if #diagnostics == 0 then
    table.insert(lines, "No problems found")
    return lines
  end

  for index, diagnostic in ipairs(diagnostics) do
    table.insert(lines, diagnostic_line(diagnostic))
    if index < #diagnostics then
      table.insert(lines, "")
    end
  end

  return lines
end

local function populate_quickfix(diagnostics)
  local items = {}
  for _, diagnostic in ipairs(diagnostics) do
    table.insert(items, {
      filename = diagnostic.filename,
      lnum = diagnostic.lnum or 1,
      col = diagnostic.col or 1,
      text = string.format("[%s] %s", diagnostic.kind, diagnostic.message),
      type = "W",
    })
  end

  vim.fn.setqflist({}, "r", {
    title = "c-project-doctor.nvim",
    items = items,
  })
end

local function open_float(lines)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, lines)
  vim.bo[buffer].buftype = "nofile"
  vim.bo[buffer].bufhidden = "wipe"
  vim.bo[buffer].modifiable = false

  local longest = 0
  for _, line in ipairs(lines) do
    longest = math.max(longest, vim.fn.strdisplaywidth(line))
  end

  local max_width = math.max(1, vim.o.columns - 4)
  local max_height = math.max(1, vim.o.lines - 4)
  local width = math.min(max_width, math.max(32, longest + 2))
  local height = math.min(max_height, math.max(5, #lines))
  local row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1)
  local col = math.max(0, math.floor((vim.o.columns - width) / 2))

  local window = vim.api.nvim_open_win(buffer, true, {
    relative = "editor",
    row = row,
    col = col,
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
  })

  vim.wo[window].cursorline = true
  vim.wo[window].wrap = false

  local namespace = vim.api.nvim_create_namespace("c-project-doctor")
  vim.api.nvim_buf_set_extmark(buffer, namespace, 0, 0, { line_hl_group = "Title" })

  for index, line in ipairs(lines) do
    if line:match("^%[[^%]]+%]") then
      vim.api.nvim_buf_set_extmark(buffer, namespace, index - 1, 0, { line_hl_group = "DiagnosticWarn" })
    elseif line == "No problems found" then
      vim.api.nvim_buf_set_extmark(buffer, namespace, index - 1, 0, { line_hl_group = "DiagnosticOk" })
    end
  end

  local close_options = { buffer = buffer, silent = true, nowait = true }
  vim.keymap.set("n", "q", "<Cmd>close<CR>", close_options)
  vim.keymap.set("n", "<Esc>", "<Cmd>close<CR>", close_options)
end

---Populate quickfix and present the same diagnostics in a floating window.
---@param diagnostics table[]
---@param root string
function M.show(diagnostics, root)
  populate_quickfix(diagnostics)
  open_float(display_lines(diagnostics, root))
end

return M
