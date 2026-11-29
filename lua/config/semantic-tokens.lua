local M = {}

local error_ns = vim.api.nvim_create_namespace("CustomYewHtmlHighlights")

vim.api.nvim_set_hl(0, "YewHtmlAttribute", {
	fg = "#c792ea",
	bold = false,
	italic = false,
	underline = false,
	nocombine = true,
})

local function set_highlight(buf, row, start_col, end_col, group)
	if end_col <= start_col then
		return
	end

	vim.api.nvim_buf_set_extmark(buf, error_ns, row, start_col, {
		end_row = row,
		end_col = end_col,
		hl_group = group,
		priority = 220,
		hl_mode = "replace",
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

-- Correct Rust's false-positive `type` keyword capture
-- when it is actually an HTML attribute inside Yew's html! macro.
local function highlight_rust_html_attributes(buf, parser)
	parser:for_each_tree(function(tree, langtree)
		if langtree:lang() ~= "rust" then
			return
		end

		local function visit(node)
			if node:type() == "type" then
				local start_row, start_col, end_row, end_col = node:range()

				if start_row == end_row and end_col > start_col then
					-- Find the enclosing html! macro invocation.
					local parent = node:parent()
					local inside_html_macro = false

					while parent do
						if parent:type() == "macro_invocation" then
							local macro_node = parent:child(0)

							if macro_node and vim.treesitter.get_node_text(macro_node, buf) == "html" then
								inside_html_macro = true
								break
							end
						end

						parent = parent:parent()
					end

					if inside_html_macro then
						local captures = vim.treesitter.get_captures_at_pos(buf, start_row, start_col)

						for _, capture in ipairs(captures) do
							if capture.lang == "html" and capture.capture == "tag.attribute" then
								set_highlight(buf, start_row, start_col, end_col, "YewHtmlAttribute")

								break
							end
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
end

-- Correct Rust identifiers that are actually HTML attribute names.
-- Determine their position from the surrounding HTML tag rather
-- than relying on HTML Tree-sitter captures.

local function highlight_rust_html_variable_attributes(buf, parser)
	parser:for_each_tree(function(tree, langtree)
		if langtree:lang() ~= "rust" then
			return
		end

		local function visit(node)
			if node:type() == "identifier" then
				local start_row, start_col, end_row, end_col = node:range()

				if start_row == end_row and end_col > start_col then
					local parent = node:parent()
					local token_tree = nil
					local inside_html_macro = false

					while parent do
						if parent:type() == "token_tree" and not token_tree then
							token_tree = parent
						elseif parent:type() == "macro_invocation" then
							local macro_node = parent:child(0)

							if macro_node and vim.treesitter.get_node_text(macro_node, buf) == "html" then
								inside_html_macro = true
								break
							end
						end

						parent = parent:parent()
					end

					if inside_html_macro and token_tree then
						local line = vim.api.nvim_buf_get_lines(buf, start_row, start_row + 1, false)[1] or ""

						local name = line:sub(start_col + 1, end_col)
						local before = line:sub(1, start_col)
						local after = line:sub(end_col + 1)

						-- An attribute name must be followed by "="
						-- and preceded by whitespace.
						local looks_like_attribute = name:match("^[%a_][%w_]*$")
							and before:sub(-1):match("%s")
							and after:match("^%s*=")

						if looks_like_attribute then
							local tree_start_row, tree_start_col = token_tree:range()
							local text = vim.treesitter.get_node_text(token_tree, buf)
							local lines = vim.split(text, "\n", { plain = true })

							local offset = start_col - tree_start_col

							for i = 1, start_row - tree_start_row do
								offset = offset + #lines[i] + 1
							end

							-- Skip the outer opening brace of the macro token tree.
							local prefix = text:sub(2, offset)

							local in_tag = false
							local tag_name = ""
							local reading_tag_name = false
							local expression_depth = 0
							local quote = nil
							local escaped = false

							for i = 1, #prefix do
								local char = prefix:sub(i, i)

								if quote then
									if escaped then
										escaped = false
									elseif char == "\\" then
										escaped = true
									elseif char == quote then
										quote = nil
									end
								elseif expression_depth > 0 then
									if char == '"' then
										quote = '"'
									elseif char == "{" then
										expression_depth = expression_depth + 1
									elseif char == "}" then
										expression_depth = expression_depth - 1
									end
								elseif in_tag then
									if char == '"' or char == "'" then
										quote = char
									elseif char == "{" then
										expression_depth = 1
									elseif char == ">" then
										in_tag = false
										reading_tag_name = false
									elseif reading_tag_name then
										if char:match("[%w:_%-]") then
											tag_name = tag_name .. char
										elseif char:match("%s") or char == "/" then
											reading_tag_name = false
										else
											reading_tag_name = false
										end
									end
								elseif char == "<" then
									in_tag = true
									tag_name = ""
									reading_tag_name = true
								end
							end

							if in_tag and tag_name:match("^[a-z]") and expression_depth == 0 and quote == nil then
								set_highlight(buf, start_row, start_col, end_col, "YewHtmlAttribute")
							end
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

	highlight_rust_punctuation(buf, parser)
	highlight_rust_html_attributes(buf, parser)
	highlight_rust_html_variable_attributes(buf, parser)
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
