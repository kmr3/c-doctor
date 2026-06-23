local scanner = require("c-project-doctor.scanner")

local M = {}

local function basename(path)
  return path:match("([^/]+)$") or path
end

---Find quoted includes whose header basename does not exist in the project.
---@param root string
---@param code_files string[]
---@param header_files string[]
---@return table[]
function M.find_missing(root, code_files, header_files)
  local known_headers = {}
  for _, path in ipairs(header_files) do
    known_headers[basename(path)] = true
  end

  local missing = {}
  for _, relative_path in ipairs(code_files) do
    local full_path = root:gsub("/$", "") .. "/" .. relative_path
    local lines = scanner.read_lines(full_path) or {}
    for lnum, line in ipairs(lines) do
      local header = line:match('^%s*#%s*include%s*"([^"]+)"')
      if header and not known_headers[basename(header)] then
        table.insert(missing, {
          file = relative_path,
          header = header,
          lnum = lnum,
        })
      end
    end
  end

  return missing
end

return M
