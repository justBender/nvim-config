; extends

; Parse callback arguments inside Yew html! expressions as Rust
(macro_invocation
  macro: (identifier) @_macro_name
  (token_tree
    (token_tree
      (token_tree) @injection.content))
  (#eq? @_macro_name "html")
  (#set! injection.language "rust")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children))

;(macro_invocation
;  macro: (identifier) @macro_name
;  (token_tree) @injection.content
;  (#eq? @macro_name "html")
;  (#set! injection.language "html")
;  (#set! injection.include-children))

;(macro_invocation
;  macro: (scoped_identifier
;    name: (identifier) @macro_name)
;  (token_tree) @injection.content
;  (#eq? @macro_name "html")
;  (#set! injection.language "html")
;  (#set! injection.include-children))
