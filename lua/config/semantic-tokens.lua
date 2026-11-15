local M = {}

local error_ns = vim.api.nvim_create_namespace("CustomYewHtmlHighlights")

local function set_highlight(buf, row, start_col, end_col, group)
	if end_col <= start_col then
		return
	end

	vim.api.nvim_buf_set_extmark(buf, error_ns, row, start_col, {
		end_row = row,
		end_col = end_col,
		hl_group = group,
		priority = 220,
	})
end

local function highlight_html_errors(buf)
	if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then
		return
	end

	local ok, parser = pcall(vim.treesitter.get_parser, buf)
	if not ok then
		return
	end

	-- Rebuild our custom highlights to avoid stale positions.
	vim.api.nvim_buf_clear_namespace(buf, error_ns, 0, -1)
	if parser ~= nil then
		parser:for_each_tree(function(tree, langtree)
			if langtree:lang() ~= "html" then
				return
			end

			local function visit(node)
				if node:type() == "ERROR" then
					local start_row, start_col, end_row = node:range()

					-- Only handle single-line errors for now.
					if start_row == end_row then
						local text = vim.treesitter.get_node_text(node, buf)
						local line = vim.api.nvim_buf_get_lines(buf, start_row, start_row + 1, false)[1] or ""

						-- Character immediately before the error node.
						-- Tree-sitter columns are zero-based; Lua strings are one-based.
						local preceding_char = line:sub(start_col, start_col)

						-- An error containing both a tag and an attribute.
						local tag, whitespace, attribute = text:match("^([%a][%w:_%-]*)(%s+)([%a_][%w:_%-]*)$")

						if tag and attribute and preceding_char == "<" then
							local tag_end = start_col + #tag

							set_highlight(buf, start_row, start_col, tag_end, "@tag.html")

							local attribute_start = tag_end + #whitespace

							set_highlight(
								buf,
								start_row,
								attribute_start,
								attribute_start + #attribute,
								"@tag.attribute.html"
							)
						else
							-- Repair isolated lowercase HTML tag names.
							-- Keep PascalCase Yew components as Rust types.
							local name = text:match("^([%a][%w:_%-]*)$")

							if name and name:match("^[a-z]") and (preceding_char == "<" or preceding_char == "/") then
								set_highlight(buf, start_row, start_col, start_col + #name, "@tag.html")
							end
						end
					end
				end

				-- Visit all children, including anonymous nodes.
				for i = 0, node:child_count() - 1 do
					visit(node:child(i))
				end
			end

			visit(tree:root())
		end)
	end
end

function M.setup()
	local group = vim.api.nvim_create_augroup("CustomSemanticTokens", { clear = true })

	vim.api.nvim_create_autocmd("LspTokenUpdate", {
		group = group,
		callback = function(ev)
			local token = ev.data.token

			-- Only handle Rust proc-macro namespace tokens.
			if token.type ~= "namespace" or not token.modifiers.procMacro then
				return
			end

			-- Preserve the original semantic-token correction
			-- for HTML tags already recognized by Tree-sitter.
			local captures = vim.treesitter.get_captures_at_pos(ev.buf, token.line, token.start_col)

			for _, capture in ipairs(captures) do
				if capture.lang == "html" and capture.capture == "tag" then
					vim.lsp.semantic_tokens.highlight_token(
						token,
						ev.buf,
						ev.data.client_id,
						"@tag.html",
						{ priority = 200 }
					)
					break
				end
			end

			-- Repair malformed HTML nodes after the semantic-token update.
			local buf = ev.buf

			vim.schedule(function()
				highlight_html_errors(buf)
			end)
		end,
	})
end

return M
