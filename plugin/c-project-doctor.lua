-- Register the user command when the plugin is loaded by Neovim.
if vim.g.loaded_c_project_doctor == 1 then
  return
end

vim.g.loaded_c_project_doctor = 1

vim.api.nvim_create_user_command("CProjectDoctor", function()
  require("c-project-doctor").run()
end, {
  desc = "Diagnose common C project layout problems",
})
