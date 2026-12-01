-- [[ treesitter.lua ]]

return {
    {
        'nvim-treesitter/nvim-treesitter',
        lazy = false,
        build = ':TSUpdate',
        config = function()
            vim.api.nvim_create_autocmd('FileType', {
                callback = function(ev)
                    local lang = vim.treesitter.language.get_lang(ev.match)
                    if not lang or not vim.treesitter.language.add(lang) then return end
                    if vim.treesitter.query.get(lang, 'highlights') then
                        vim.treesitter.start(ev.buf, lang)
                    end
                    if vim.treesitter.query.get(lang, 'indents') then
                        vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                    end
                end
            })
        end
    }
}

