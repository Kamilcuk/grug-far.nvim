local MiniTest = require('mini.test')
local helpers = require('grug-far.test.helpers')

---@type NeovimChild
local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      helpers.initChildNeovim(child)
    end,
    -- Stop once all test cases are finished
    post_once = child.stop,
  },
})

local function get_file_content(filename)
  local f = io.open('temp_test_dir/' .. filename, 'r')
  if not f then return nil end
  local content = f:read('*all')
  f:close()
  return content
end

T['can replace headlessly via API'] = function()
  helpers.writeTestFiles({
    { filename = 'file1.txt', content = [[ grug walks ]] },
  })

  child.lua([[
    _G.status = nil
    require('grug-far').headless_replace({
      prefills = { search = 'grug', replacement = 'curly', paths = 'temp_test_dir' },
    }, function(status)
      _G.status = status
    end)
  ]])

  helpers.childWaitForCondition(child, function()
    return child.lua_get('_G.status ~= nil')
  end)
  
  local status = child.lua_get('_G.status')
  MiniTest.expect.equality(status, 'success')

  local content = get_file_content('file1.txt')
  MiniTest.expect.equality(content, ' curly walks \n') -- writefile adds a newline by default
end

T['can replace headlessly via command'] = function()
  helpers.writeTestFiles({
    { filename = 'file1.txt', content = [[ grug walks ]] },
  })

  child.cmd('GrugFarReplace grug curly temp_test_dir')

  helpers.childWaitForCondition(child, function()
    return child.lua_get([[
      (function()
        local f = io.open('temp_test_dir/file1.txt', 'r')
        if not f then return false end
        local content = f:read('*all')
        f:close()
        return content == ' curly walks \n'
      end)()
    ]])
  end)

  local content = get_file_content('file1.txt')
  MiniTest.expect.equality(content, ' curly walks \n')
end

return T
