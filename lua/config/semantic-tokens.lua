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

-- Determine which tag a semantic token belongs to.
-- Also detect whether the token is inside a Rust {...} expression.
local function get_tag_context(buf, row, col, end_col)
	local current_line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""

	local prefix = ""

	if row > 0 then
		local previous_lines = vim.api.nvim_buf_get_lines(buf, 0, row, false)
		prefix = table.concat(previous_lines, "\n") .. "\n"
	end

	-- Include the token itself. This is important for tag-name tokens,
	-- whose start_col is immediately after the opening '<'.
	local token_end = end_col or (col + 1)
	local before = prefix .. current_line:sub(1, token_end)

	-- Find the nearest '<', including across multiple lines.
	local reversed_pos = before:reverse():find("<", 1, true)

	if not reversed_pos then
		return nil, false
	end

	local tag_start = #before - reversed_pos + 1
	local tag_text = before:sub(tag_start + 1)

	-- Support both opening and closing tags.
	local tag_name, name_end = tag_text:match("^%s*/?%s*([%a][%w:_%-]*)()")

	if not tag_name or not name_end then
		return nil, false
	end

	-- Track Rust expression braces and quoted strings after the tag name.
	local expression_depth = 0
	local in_string = false
	local escaped = false
	local remaining = tag_text:sub(name_end)

	for i = 1, #remaining do
		local char = remaining:sub(i, i)

		if escaped then
			escaped = false
		elseif in_string and char == "\\" then
			escaped = true
		elseif char == '"' then
			in_string = not in_string
		elseif not in_string then
			if char == "{" then
				expression_depth = expression_depth + 1
			elseif char == "}" then
				expression_depth = math.max(0, expression_depth - 1)
			elseif char == ">" and expression_depth == 0 then
				-- The opening/closing tag has already ended.
				return nil, false
			end
		end
	end

	return tag_name, expression_depth > 0
end

-- Repair Rust punctuation incorrectly captured as an HTML attribute
-- inside injected Rust macro token trees.
local function highlight_rust_punctuation(buf, parser)
	parser:for_each_tree(function(tree, langtree)
		if langtree:lang() ~= "rust" then
			return
		end

		local function visit(node)
			-- We only need anonymous leaf nodes such as "::" and ")".
			if node:child_count() == 0 then
				local start_row, start_col, end_row, end_col = node:range()

				if start_row == end_row and end_col > start_col then
					-- Check whether this node is inside a macro token tree.
					local parent = node:parent()
					local inside_token_tree = false

					while parent do
						if parent:type() == "token_tree" then
							inside_token_tree = true
							break
						end

						parent = parent:parent()
					end

					if inside_token_tree then
						local captures = vim.treesitter.get_captures_at_pos(buf, start_row, start_col)

						local has_html_attribute = false
						local rust_punctuation_group = nil

						for _, capture in ipairs(captures) do
							if capture.lang == "html" and capture.capture == "tag.attribute" then
								has_html_attribute = true
							elseif capture.lang == "rust" and capture.capture:match("^punctuation%.") then
								rust_punctuation_group = "@" .. capture.capture .. ".rust"
							end
						end

						if has_html_attribute and rust_punctuation_group then
							set_highlight(buf, start_row, start_col, end_col, rust_punctuation_group)
						end
					end
				end
			end

			-- Include anonymous children.
			for i = 0, node:child_count() - 1 do
				visit(node:child(i))
			end
		end

		visit(tree:root())
	end)
end

local function highlight_html_errors(buf)
	if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then
		return
	end

	local ok, parser = pcall(vim.treesitter.get_parser, buf)

	if not ok or parser == nil then
		return
	end

	-- Rebuild all custom highlights to avoid stale positions.
	vim.api.nvim_buf_clear_namespace(buf, error_ns, 0, -1)

	-- Preserve the existing malformed-HTML repair.
	parser:for_each_tree(function(tree, langtree)
		if langtree:lang() ~= "html" then
			return
		end

		local function visit(node)
			if node:type() == "ERROR" then
				local start_row, start_col, end_row = node:range()

				if start_row == end_row then
					local text = vim.treesitter.get_node_text(node, buf)

					local line = vim.api.nvim_buf_get_lines(buf, start_row, start_row + 1, false)[1] or ""

					local preceding_char = line:sub(start_col, start_col)

					-- An error containing a lowercase HTML tag
					-- and an attribute.
					local tag, whitespace, attribute = text:match("^([%a][%w:_%-]*)(%s+)([%a_][%w:_%-]*)$")

					if tag and tag:match("^[a-z]") and attribute and preceding_char == "<" then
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
						-- PascalCase Yew components remain Rust types.
						local name = text:match("^([%a][%w:_%-]*)$")

						if name and name:match("^[a-z]") and (preceding_char == "<" or preceding_char == "/") then
							set_highlight(buf, start_row, start_col, start_col + #name, "@tag.html")
						end
					end
				end
			end

			for i = 0, node:child_count() - 1 do
				visit(node:child(i))
			end
		end

		visit(tree:root())
	end)

	-- Restore Rust punctuation where the HTML injection overlaps it.
	highlight_rust_punctuation(buf, parser)
end

function M.setup()
	local group = vim.api.nvim_create_augroup("CustomSemanticTokens", { clear = true })

	vim.api.nvim_create_autocmd("LspTokenUpdate", {
		group = group,

		callback = function(ev)
			local token = ev.data.token

			local tag_name, inside_expression = get_tag_context(ev.buf, token.line, token.start_col, token.end_col)

			-- Only lowercase tags are native HTML elements.
			-- PascalCase tags are Yew/Rust components.
			local is_html_element = tag_name ~= nil and tag_name:match("^[a-z]") ~= nil

			if is_html_element and not inside_expression then
				local captures = vim.treesitter.get_captures_at_pos(ev.buf, token.line, token.start_col)

				for _, capture in ipairs(captures) do
					if capture.lang == "html" then
						if capture.capture == "tag" then
							vim.lsp.semantic_tokens.highlight_token(
								token,
								ev.buf,
								ev.data.client_id,
								"@tag.html",
								{ priority = 200 }
							)

							break
						elseif capture.capture == "tag.attribute" then
							vim.lsp.semantic_tokens.highlight_token(
								token,
								ev.buf,
								ev.data.client_id,
								"@tag.attribute.html",
								{ priority = 200 }
							)

							break
						end
					end
				end
			end

			-- Refresh the custom Tree-sitter repairs when proc-macro
			-- semantic tokens are updated.
			if token.type == "namespace" and token.modifiers.procMacro then
				local buf = ev.buf

				vim.schedule(function()
					highlight_html_errors(buf)
				end)
			end
		end,
	})
end

return M
