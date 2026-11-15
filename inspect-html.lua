local buf = vim.api.nvim_get_current_buf()
local cursor = vim.api.nvim_win_get_cursor(0)
local row = cursor[1] - 1
local col = cursor[2]

print("=== CAPTURES ===")
vim.print(vim.treesitter.get_captures_at_pos(buf, row, col))

print("=== PARSER NODES ===")

local parser = vim.treesitter.get_parser(buf)

if parser ~= nil then
	parser:for_each_tree(function(tree, langtree)
		local lang = langtree:lang()

		local root = tree:root()
		local node = root:named_descendant_for_range(row, col, row, col + 1)

		print("LANGUAGE:", lang)

		if node then
			print("NODE:", node:type())
			print("TEXT:", vim.treesitter.get_node_text(node, buf))
			print("RANGE:", vim.inspect({ node:range() }))
		end
	end)
else
	print("No parser found for the current buffer.")
end
