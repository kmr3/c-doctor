local scanner = require("c-project-doctor.scanner")
local makefile = require("c-project-doctor.makefile")
local include = require("c-project-doctor.include")
local ui = require("c-project-doctor.ui")

local M = {}

local config = {
  root = nil,
}

local function set(values)
  local result = {}
  for _, value in ipairs(values) do
    result[value] = true
  end
  return result
end

local function add(diagnostics, root, kind, relative_file, lnum, message)
  table.insert(diagnostics, {
    kind = kind,
    relative_file = relative_file,
    filename = root:gsub("/$", "") .. "/" .. relative_file,
    lnum = lnum or 1,
    col = 1,
    message = message,
  })
end

---Configure the plugin. Passing no options uses the Git root or current directory.
---@param options table|nil
function M.setup(options)
  config = vim.tbl_deep_extend("force", config, options or {})
end

---Run all project checks, show the result, and return diagnostics for integrations.
---@return table[], string
function M.run()
  local root = config.root or scanner.find_root()
  local files = scanner.scan(root)
  local make = makefile.parse(root)
  local diagnostics = {}

  if not make.exists then
    add(diagnostics, root, "missing-makefile", "Makefile", 1, "Makefile does not exist")
  else
    local actual_sources = set(files.c_files)
    local declared_sources = set(make.sources)

    for _, source in ipairs(files.c_files) do
      if not declared_sources[source] then
        add(
          diagnostics,
          root,
          "missing-source",
          source,
          1,
          source .. " exists but is not listed in Makefile SRCS"
        )
      end
    end

    for _, source in ipairs(make.sources) do
      if not actual_sources[source] then
        add(
          diagnostics,
          root,
          "dead-source",
          "Makefile",
          make.source_lines[source] or 1,
          source .. " is listed in SRCS but does not exist"
        )
      end
    end

    for _, target in ipairs(make.missing_targets) do
      add(
        diagnostics,
        root,
        "missing-target",
        "Makefile",
        1,
        "required target '" .. target .. "' is missing"
      )
    end
  end

  for _, item in ipairs(include.find_missing(root, files.code_files, files.h_files)) do
    add(
      diagnostics,
      root,
      "missing-header",
      item.file,
      item.lnum,
      "included header '" .. item.header .. "' does not exist in the project"
    )
  end

  ui.show(diagnostics, root)
  return diagnostics, root
end

return M
