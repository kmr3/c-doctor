local scanner = require("c-project-doctor.scanner")

local M = {}

local required_targets = { "all", "clean", "fclean", "re" }

local function without_comment(line)
  return line:gsub("#.*$", "")
end

local function logical_lines(lines)
  local result = {}
  local buffer = ""
  local start_line = 1

  for number, raw_line in ipairs(lines) do
    local line = without_comment(raw_line)
    if buffer == "" then
      start_line = number
    end

    local continued = line:match("\\%s*$") ~= nil
    if continued then
      line = line:gsub("\\%s*$", "")
    end

    buffer = buffer .. line .. (continued and " " or "")
    if not continued then
      table.insert(result, { text = buffer, lnum = start_line })
      buffer = ""
    end
  end

  if buffer ~= "" then
    table.insert(result, { text = buffer, lnum = start_line })
  end

  return result
end

local function parse_sources(root, lines)
  local sources = {}
  local source_lines = {}

  for _, entry in ipairs(logical_lines(lines)) do
    local operator, value = entry.text:match("^%s*SRCS%s*([:+?]?=)%s*(.-)%s*$")
    if operator then
      if operator ~= "+=" then
        sources = {}
        source_lines = {}
      end

      for token in value:gmatch("%S+") do
        if token:match("%.c$") then
          local source = scanner.relative_path(root, token)
          if not source_lines[source] then
            table.insert(sources, source)
          end
          source_lines[source] = entry.lnum
        end
      end
    end
  end

  return sources, source_lines
end

local function parse_targets(lines)
  local targets = {}

  for number, raw_line in ipairs(lines) do
    -- Recipe lines begin with a tab; they are commands, not rule definitions.
    if not raw_line:match("^\t") then
      local line = without_comment(raw_line)
      local target_part, after = line:match("^%s*([^#=]+):(.?)")
      -- Reject assignments such as `NAME := value`, where `:` is part of `:=`.
      if target_part and after ~= "=" then
        for target in target_part:gmatch("[%w_.-]+") do
          targets[target] = number
        end
      end
    end
  end

  return targets
end

---Parse SRCS assignments and required targets from Makefile.
---@param root string
---@return table
function M.parse(root)
  local path = root:gsub("/$", "") .. "/Makefile"
  local lines = scanner.read_lines(path)
  if not lines then
    return {
      exists = false,
      path = path,
      sources = {},
      source_lines = {},
      targets = {},
      missing_targets = required_targets,
    }
  end

  local sources, source_lines = parse_sources(root, lines)
  local targets = parse_targets(lines)
  local missing_targets = {}
  for _, target in ipairs(required_targets) do
    if not targets[target] then
      table.insert(missing_targets, target)
    end
  end

  return {
    exists = true,
    path = path,
    sources = sources,
    source_lines = source_lines,
    targets = targets,
    missing_targets = missing_targets,
  }
end

return M
