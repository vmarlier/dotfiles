local function infrastructure(ft, tofu_ft)
  return function(path)
    local root = vim.fs.root(path, { { ".opentofu-version", ".terraform-version", ".git" } })
    if root and vim.uv.fs_stat(vim.fs.joinpath(root, ".opentofu-version")) then
      return tofu_ft
    end
    return ft
  end
end

vim.filetype.add({
  extension = {
    mdx = "markdown",
    river = "hcl",
    tf = infrastructure("terraform", "opentofu"),
    tfvars = infrastructure("terraform-vars", "opentofu-vars"),
    tofu = "opentofu",
  },
})

vim.treesitter.language.register("terraform", { "terraform-vars", "opentofu", "opentofu-vars" })
