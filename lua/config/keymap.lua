-- [[ keymap.lua ]]

local opts = { noremap = true, silent = true }

-- [[ General ]]
vim.keymap.set('n', '<ESC>', '<cmd>nohlsearch<CR><cmd>echo<CR>', opts)
vim.keymap.set('n', 'n', 'nzz', opts)
vim.keymap.set('n', 'N', 'Nzz', opts)
vim.keymap.set('n', '<C-u>', '<C-u>zz', opts)
vim.keymap.set('n', '<C-d>', '<C-d>zz', opts)
vim.keymap.set('n', '<C-f>', '<C-f>zz', opts)
vim.keymap.set('n', '<C-b>', '<C-b>zz', opts)
vim.keymap.set({ 'n', 'x' }, 'gg', 'gg0', opts)
vim.keymap.set({ 'n', 'x' }, 'G', 'G$', opts)

-- [[ Text Manipulation ]]
vim.keymap.set('n', '<M-k>', ':m .-2<CR>==', opts)
vim.keymap.set('x', '<M-k>', ':m \'<-2<CR>gv=gv', opts)
vim.keymap.set('n', '<M-j>', ':m .+1<CR>==', opts)
vim.keymap.set('x', '<M-j>', ':m \'>+1<CR>gv=gv', opts)
vim.keymap.set('x', '<', '<gv', opts)
vim.keymap.set('x', '>', '>gv', opts)
vim.keymap.set('i', '<S-Tab>', '<C-d>', opts)
vim.keymap.set('n', '<leader>j', function()
    local ft = vim.bo.filetype
    if ft ~= 'json' and ft ~= 'jsonl' then return end
    if vim.fn.executable('jq') == 0 then return vim.notify('jq is required to format JSON', vim.log.levels.ERROR) end
    local cmd = ft == 'jsonl' and { 'jq', '-c', '.' } or { 'jq', '.' }
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local result = vim.system(cmd, { stdin = lines, text = true }):wait()
    if result.code ~= 0 then return vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR) end
    local output = vim.split(result.stdout:gsub('\n$', ''), '\n', { plain = true })
    if not vim.deep_equal(output, lines) then vim.api.nvim_buf_set_lines(0, 0, -1, false, output) end
end, opts)

-- [[ Clipboard ]]
vim.keymap.set({ 'n', 'x' }, '<leader>y', '"+y', opts)
vim.keymap.set('x', 'p', '"_dP', opts)

-- [[ Windows ]]
vim.keymap.set('n', '<M-Up>', function() vim.cmd('resize +2') end, opts)
vim.keymap.set('n', '<M-Down>', function() vim.cmd('resize -2') end, opts)
vim.keymap.set('n', '<M-Left>', function() vim.cmd('vertical resize -2') end, opts)
vim.keymap.set('n', '<M-Right>', function() vim.cmd('vertical resize +2') end, opts)

-- [[ Context Commands ]]
vim.keymap.set('n', '<leader>w', '<cmd>wa<cr>', opts)
vim.keymap.set('n', '<leader>q', '<cmd>qa<cr>', opts)
vim.keymap.set('n', '<leader>e', '<cmd>e!<cr>', opts)
vim.keymap.set('n', '<leader>l', function() vim.wo.relativenumber = not vim.wo.relativenumber end, opts)

-- [[ Terminal ]]
local Terminal = {
    window = nil, bufnr = nil, job_id = nil,
    close = function(self)
        if self.window and vim.api.nvim_win_is_valid(self.window) then
            vim.api.nvim_win_close(self.window, true)
            vim.cmd('stopinsert!')
        end
    end,
    spawn = function(self, cwd)
        self.job_id = vim.fn.termopen(vim.o.shell, {
            cwd = cwd,
            detach = 1,
            on_exit = function()
                self:close()
                if self.bufnr and vim.api.nvim_buf_is_loaded(self.bufnr) then
                    vim.api.nvim_buf_delete(self.bufnr, { force = true })
                end
                self.window, self.bufnr, self.job_id = nil, nil, nil
            end,
        })
        vim.api.nvim_buf_set_keymap(self.bufnr, 't', '<C-h>', '<C-h>', opts)
        vim.api.nvim_buf_set_keymap(self.bufnr, 't', '<C-j>', '<C-j>', opts)
        vim.api.nvim_buf_set_keymap(self.bufnr, 't', '<C-k>', '<C-k>', opts)
        vim.api.nvim_buf_set_keymap(self.bufnr, 't', '<C-l>', '<C-l>', opts)
        vim.api.nvim_buf_set_keymap(self.bufnr, 't', '<M-j>', '', opts)
        vim.api.nvim_buf_set_keymap(self.bufnr, 't', '<M-k>', '', opts)
        vim.keymap.set('t', '`', function() self:close() end, { buffer = self.bufnr, silent = true })
        vim.api.nvim_create_autocmd('WinLeave', { buffer = self.bufnr, callback = function() self:close() end })
    end,
    open = function(self)
        local should_spawn = not self.bufnr or not vim.api.nvim_buf_is_valid(self.bufnr)
        local cwd
        if should_spawn then
            cwd = vim.fs.root(0, '.git') or vim.fs.root(vim.fn.getcwd(), '.git') or vim.fn.getcwd()
            self.bufnr = vim.api.nvim_create_buf(false, false)
        end

        local width, height = math.ceil(vim.o.columns * 0.8), math.ceil(vim.o.lines * 0.8)
        self.window = vim.api.nvim_open_win(self.bufnr, true, {
            relative = 'editor', style = 'minimal', border = 'rounded', width = width, height = height,
            row = math.ceil((vim.o.lines - height) / 2), col = math.ceil((vim.o.columns - width) / 2)
        })
        if should_spawn then self:spawn(cwd) end
        vim.api.nvim_set_current_win(self.window)
        vim.cmd('startinsert')
    end,
    toggle = function(self)
        if self.window and vim.api.nvim_win_is_valid(self.window) then self:close() else self:open() end
    end
}
vim.keymap.set('n', '`', function() Terminal:toggle() end, opts)
vim.api.nvim_create_autocmd('UIEnter', {
    pattern = '*',
    callback = function()
        vim.schedule(function()
            Terminal:toggle()
            vim.fn.chansend(Terminal.job_id, 'if type conda | grep -q "function" && [ -d "$(conda info --base)/envs/dev" ]; then conda activate dev; fi\n')
            vim.fn.chansend(Terminal.job_id, 'clear && codex resume --last\n')
            Terminal:toggle()
        end)
    end,
})

-- [[ Translation ]]
vim.keymap.set({ 'n', 'x' }, '<leader>t', function()
    local buf = vim.api.nvim_get_current_buf()
    local tick = vim.api.nvim_buf_get_changedtick(buf)
    local mode = vim.fn.mode()
    local s_row, s_col, e_row, e_col

    if mode == 'v' or mode == 'V' then
        local region = vim.fn.getregionpos(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
        local first, last = region[1][1], region[#region][2]
        s_row, s_col = first[2] - 1, math.max(0, first[3] - 1)
        e_row, e_col = last[2] - 1, last[3]
        vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
    elseif mode == 'n' then
        s_row = vim.fn.line('.') - 1
        e_row = s_row
        local match = vim.fn.matchstrpos(vim.fn.getline('.'), '\\k*\\%' .. vim.fn.col('.') .. 'c\\k\\+')
        s_col, e_col = match[2], match[3]
        if s_col < 0 then return end
    else
        return vim.notify('Translate a word or a characterwise or linewise selection')
    end

    local lines = vim.api.nvim_buf_get_text(buf, s_row, s_col, e_row, e_col, {})
    local pending, failed = 0, false
    for i, line in ipairs(lines) do
        local indent, content = line:match('^(%s*)(.*)$')
        if content ~= '' then
            pending = pending + 1
            local cmd = { 'curl', '-fsS', '--max-time', '30', '-G', '--data-urlencode', 'q=' .. content,
                'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=en&dt=t' }
            vim.system(cmd, { text = true }, vim.schedule_wrap(function(result)
                if failed then return end
                local ok, reply = pcall(vim.json.decode, result.stdout or '')
                local parts = {}
                if result.code == 0 and ok and type(reply) == 'table' and type(reply[1]) == 'table' then
                    for _, segment in ipairs(reply[1]) do
                        if type(segment) == 'table' and type(segment[1]) == 'string' then
                            table.insert(parts, segment[1])
                        end
                    end
                end
                if #parts == 0 then
                    failed = true
                    return vim.notify('Translation failed', vim.log.levels.WARN)
                end
                lines[i] = indent .. table.concat(parts)
                pending = pending - 1
                if pending > 0 then return end
                if not vim.api.nvim_buf_is_loaded(buf) or not vim.bo[buf].modifiable
                    or vim.api.nvim_buf_get_changedtick(buf) ~= tick then
                    return vim.notify('Translation skipped because the source buffer changed')
                end
                local replacement = vim.split(table.concat(lines, '\n'), '\n', { plain = true })
                vim.api.nvim_buf_set_text(buf, s_row, s_col, e_row, e_col, replacement)
            end))
        end
    end
end, opts)
