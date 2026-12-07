-- lua/core/cpp.lua
-- C/C++ compilation, execution, and development environment for Neovim

local M = {}

-- Helper to get file details
local function get_file_info()
  local file = vim.fn.expand("%:p")
  local file_dir = vim.fn.expand("%:p:h")
  local file_name = vim.fn.expand("%:t")
  local file_stem = vim.fn.expand("%:t:r")
  local ext = vim.fn.expand("%:e")
  local out_file = file_dir .. "/" .. file_stem

  return {
    file = file,
    dir = file_dir,
    name = file_name,
    stem = file_stem,
    ext = ext,
    out = out_file,
  }
end

-- Open an interactive terminal buffer in a split
local function open_term_split(cmd)
  -- Create a bottom split with 14 rows
  vim.cmd("botright 14split")
  local term_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(0, term_buf)

  -- Run terminal command
  vim.fn.termopen(cmd)
  vim.cmd("startinsert")

  -- Set buffer local mappings to easily close or leave insert
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = term_buf, silent = true, desc = "Close terminal window" })
  vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", { buffer = term_buf, silent = true, desc = "Close terminal window" })
end

-- Compile and Run (Interactive)
function M.run(opts)
  opts = opts or {}
  local info = get_file_info()

  if info.ext ~= "cpp" and info.ext ~= "cc" and info.ext ~= "cxx" and info.ext ~= "c" then
    vim.notify("Not a C/C++ file: " .. info.name, vim.log.levels.WARN, { title = "C++ Runner" })
    return
  end

  -- Auto-save before running
  vim.cmd("silent! write")

  local compiler = (info.ext == "c") and "gcc" or "g++"
  local std_flag = (info.ext == "c") and "-std=c17" or "-std=c++17"
  local flags = "-Wall -Wextra -O2"

  local quote = vim.fn.shellescape
  local run_cmd = quote(info.out)
  if opts.with_input then
    local input_file = info.dir .. "/input.txt"
    if vim.fn.filereadable(input_file) == 1 then
      run_cmd = run_cmd .. " < " .. quote(input_file)
    else
      vim.notify("input.txt not found in " .. info.dir, vim.log.levels.INFO, { title = "C++ Runner" })
    end
  end

  -- Shell script pipeline: compile -> execute -> show summary
  local script = string.format(
    [[
      printf '\033[1;34m[1/2] Compiling %%s using %%s...\033[0m\n' %s %s
      %s %s %s %s -o %s
      if [ $? -eq 0 ]; then
        printf '\033[1;32m[2/2] Running %%s...\033[0m\n' %s
        echo -e "\033[0;36m----------------------------------------\033[0m"
        START=$(date +%%s%%N)
        %s
        EXIT_CODE=$?
        END=$(date +%%s%%N)
        DIFF=$(( (END - START) / 1000000 ))
        echo -e "\n\033[0;36m----------------------------------------\033[0m"
        if [ $EXIT_CODE -eq 0 ]; then
          echo -e "\033[1;32m✓ Process finished successfully in ${DIFF}ms\033[0m"
        else
          echo -e "\033[1;31m✗ Process exited with code ${EXIT_CODE} (${DIFF}ms)\033[0m"
        fi
      else
        echo -e "\n\033[1;31m✗ Compilation failed!\033[0m"
      fi
      echo -e "\033[0;90m[Press Enter or 'q' to close window]\033[0m"
      read -r
    ]],
    quote(info.name),
    compiler,
    compiler,
    std_flag,
    flags,
    quote(info.file),
    quote(info.out),
    quote(info.stem),
    run_cmd
  )

  open_term_split({ "bash", "-c", script })
end

-- Compile Only (shows output if error)
function M.compile()
  local info = get_file_info()

  if info.ext ~= "cpp" and info.ext ~= "cc" and info.ext ~= "cxx" and info.ext ~= "c" then
    vim.notify("Not a C/C++ file: " .. info.name, vim.log.levels.WARN, { title = "C++ Compiler" })
    return
  end

  vim.cmd("silent! write")
  local compiler = (info.ext == "c") and "gcc" or "g++"
  local std_flag = (info.ext == "c") and "-std=c17" or "-std=c++17"
  local cmd = { compiler, std_flag, "-Wall", "-Wextra", "-O2", info.file, "-o", info.out }

  vim.notify("Compiling " .. info.name .. "...", vim.log.levels.INFO, { title = "C++ Compiler" })

  local output = vim.fn.system(cmd)
  if vim.v.shell_error == 0 then
    vim.notify("✓ Successfully compiled: " .. info.stem, vim.log.levels.INFO, { title = "C++ Compiler" })
  else
    -- Open output in quickfix
    local lines = vim.split(output, "\n", { trimempty = true })
    vim.fn.setqflist({}, "r", { title = "C++ Compilation Errors", lines = lines })
    vim.cmd("copen 10")
    vim.notify("✗ Compilation failed! See quickfix list.", vim.log.levels.ERROR, { title = "C++ Compiler" })
  end
end

-- Format C/C++ file with clang-format
function M.format()
  if vim.fn.executable("clang-format") == 1 then
    vim.cmd("silent! write")
    local file = vim.fn.expand("%:p")
    local res = vim.fn.system({ "clang-format", "-i", "--", file })
    if vim.v.shell_error == 0 then
      vim.cmd("edit!")
      vim.notify("✓ Formatted with clang-format", vim.log.levels.INFO, { title = "C++ Formatter" })
    else
      vim.notify("clang-format error: " .. res, vim.log.levels.ERROR, { title = "C++ Formatter" })
    end
  else
    vim.lsp.buf.format({ async = true })
  end
end

-- Insert Starter Boilerplate Template
function M.insert_template()
  local template = {
    "#include <bits/stdc++.h>",
    "",
    "using namespace std;",
    "int main() {",
    "    ",
    "    // Your core logic goes here",
    "    ",
    "    return 0;",
    "}",
  }

  local current_lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  if #current_lines == 1 and current_lines[1] == "" then
    vim.api.nvim_buf_set_lines(0, 0, -1, false, template)
    pcall(vim.api.nvim_win_set_cursor, 0, { 6, 4 })
  else
    vim.api.nvim_put(template, "l", true, true)
  end
end

-- Setup user commands and keymaps
function M.setup()
  -- User commands
  vim.api.nvim_create_user_command("CppRun", function()
    M.run()
  end, { desc = "Compile & Run current C/C++ file in terminal split" })

  vim.api.nvim_create_user_command("CppRunWithInput", function()
    M.run({ with_input = true })
  end, { desc = "Compile & Run current C/C++ file using input.txt" })

  vim.api.nvim_create_user_command("CppCompile", function()
    M.compile()
  end, { desc = "Compile current C/C++ file" })

  vim.api.nvim_create_user_command("CppFormat", function()
    M.format()
  end, { desc = "Format current C/C++ file with clang-format" })

  vim.api.nvim_create_user_command("CppTemplate", function()
    M.insert_template()
  end, { desc = "Insert C++ starter boilerplate template" })

  -- Global convenient keymaps
  local map = vim.keymap.set
  map("n", "<F5>", function() M.run() end, { desc = "C/C++: Compile & Run" })
  map("n", "<F6>", function() M.run({ with_input = true }) end, { desc = "C/C++: Compile & Run with input.txt" })
  map("n", "<F7>", function() M.compile() end, { desc = "C/C++: Compile Only" })

  -- Buffer-specific keymaps for cpp / c
  vim.api.nvim_create_autocmd("FileType", {
    pattern = { "cpp", "c", "cc", "cxx" },
    callback = function(args)
      local b_opts = { buffer = args.buf, silent = true }
      map("n", "<leader>cr", function() M.run() end, vim.tbl_extend("force", b_opts, { desc = "C++: Compile & Run" }))
      map("n", "<leader>ci", function() M.run({ with_input = true }) end, vim.tbl_extend("force", b_opts, { desc = "C++: Run with input.txt" }))
      map("n", "<leader>cc", function() M.compile() end, vim.tbl_extend("force", b_opts, { desc = "C++: Compile Only" }))
      map("n", "<leader>cf", function() M.format() end, vim.tbl_extend("force", b_opts, { desc = "C++: Format Code" }))
      map("n", "<leader>ct", function() M.insert_template() end, vim.tbl_extend("force", b_opts, { desc = "C++: Insert Starter Template" }))
    end,
  })

  -- Auto-insert template for new empty .cpp files
  vim.api.nvim_create_autocmd("BufNewFile", {
    pattern = { "*.cpp", "*.cc" },
    callback = function()
      M.insert_template()
    end,
  })
end

return M
