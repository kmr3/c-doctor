local M = {}

local uv = vim.uv or vim.loop

local ignored_directories = {
  [".git"] = true,
}

local function join_path(left, right)
  return left:gsub("/$", "") .. "/" .. right
end

local function parent_directory(path)
  local parent = path:match("^(.*)/[^/]+/?$")
  if not parent or parent == "" then
    return "/"
  end
  return parent
end

---Find the nearest Git root, falling back to the starting directory.
---@param start_dir string|nil
---@return string
function M.find_root(start_dir)
  local start = start_dir or uv.cwd()
  local root = vim.fs and vim.fs.normalize(start) or start:gsub("/$", "")
  local current = root

  while current do
    if uv.fs_stat(join_path(current, ".git")) then
      return current
    end

    local parent = parent_directory(current)
    if parent == current then
      break
    end
    current = parent
  end

  return root
end

---Convert a path to a stable project-relative form.
---@param root string
---@param path string
---@return string
function M.relative_path(root, path)
  local normalized_root = vim.fs and vim.fs.normalize(root) or root
  local normalized_path

  if path:sub(1, 1) == "/" then
    normalized_path = vim.fs and vim.fs.normalize(path) or path
  else
    local absolute = join_path(normalized_root, path)
    normalized_path = vim.fs and vim.fs.normalize(absolute) or absolute
  end

  local prefix = normalized_root:gsub("/$", "") .. "/"
  if normalized_path:sub(1, #prefix) == prefix then
    return normalized_path:sub(#prefix + 1)
  end

  return normalized_path:gsub("^%./", "")
end

local function walk(root, directory, files)
  local handle = uv.fs_scandir(directory)
  if not handle then
    return
  end

  while true do
    local name, kind = uv.fs_scandir_next(handle)
    if not name then
      break
    end

    local full_path = join_path(directory, name)
    if kind == "directory" and not ignored_directories[name] then
      walk(root, full_path, files)
    elseif kind == "file" then
      local relative = M.relative_path(root, full_path)
      if name:match("%.c$") then
        table.insert(files.c_files, relative)
        table.insert(files.code_files, relative)
      elseif name:match("%.h$") then
        table.insert(files.h_files, relative)
        table.insert(files.code_files, relative)
      end
    end
  end
end

---Collect C source and header files below the project root.
---@param root string
---@return table
function M.scan(root)
  local files = {
    c_files = {},
    h_files = {},
    code_files = {},
  }

  walk(root, root, files)
  table.sort(files.c_files)
  table.sort(files.h_files)
  table.sort(files.code_files)
  return files
end

---Read a text file as a list of lines.
---@param path string
---@return string[]|nil
function M.read_lines(path)
  local file = io.open(path, "r")
  if not file then
    return nil
  end

  local lines = {}
  for line in file:lines() do
    table.insert(lines, line)
  end
  file:close()
  return lines
end

return M
