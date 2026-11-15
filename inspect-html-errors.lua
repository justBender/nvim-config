local parser = vim.treesitter.get_parser(0)
local errors = {}

if parser ~= nil then
	parser:for_each_tree(function(tree, langtree)
		if langtree:lang() ~= "html" then
			return
		end

		local function visit(node)
			if node:type() == "ERROR" then
				local sr, sc, er, ec = node:range()

				table.insert(errors, {
					range = {
						start_row = sr + 1,
						start_col = sc,
						end_row = er + 1,
						end_col = ec,
					},
					text = vim.treesitter.get_node_text(node, 0),
				})
			end

			for i = 0, node:child_count() - 1 do
				visit(node:child(i))
			end
		end

		visit(tree:root())
	end)
end
vim.print(errors)
