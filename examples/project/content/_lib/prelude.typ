// Prepended inside every vertebra by rheo's `[spine] prelude`. The import is
// root-absolute because this text lands at every depth. The hub's names reach
// each page, so a page writes `#todo` or `#todo-table` with no import of its
// own; the rule that a project using `search`, `slipshow` or `pinboard` names
// those packages in its own files is met by `index.typ`, `deck.typ` and
// `board.typ`.
#import "/content/_lib/rookery.typ": *
#import "/content/_lib/template.typ": TODAY, cfp, cfp-state, meeting, panel, template, venue

#show: template
