// `_el`: `html.elem` when the target is HTML, plain content otherwise, so the
// views also compile as paged output (as tinymist checks them). The fallback
// is readable, not styled: containers become blocks, table rows blocks of
// spaced cells, `li` a bulleted block.

#let _el(tag, attrs: (:), body) = context {
  if target() == "html" {
    html.elem(tag, attrs: attrs, body)
  } else if tag == "strong" or tag == "dt" or tag == "th" {
    strong(body) + h(1em)
  } else if tag == "td" {
    body + h(1em)
  } else if tag == "li" {
    block([• #body])
  } else if tag == "h2" {
    heading(level: 2, body)
  } else if tag == "h3" {
    heading(level: 3, body)
  } else if tag == "ul" or tag == "ol" {
    body
  } else {
    block(body)
  }
}
