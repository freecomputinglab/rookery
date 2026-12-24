//! The keys the viewer answers to, in the order the help panel lists them.
//! The panel is built from this table, so a binding changed in `input.rs`
//! changes here too.

pub const BINDINGS: &[(&str, &str)] = &[
    ("q, Ctrl-C", "quit"),
    ("Esc", "close this panel, clear the search, or quit"),
    (
        "\u{2191}, k",
        "previous idea, or scroll the details up when they have focus",
    ),
    (
        "\u{2193}, j",
        "next idea, or scroll the details down when they have focus",
    ),
    ("\u{2190}", "focus the idea list"),
    ("g, Home", "first idea"),
    ("G, End", "last idea"),
    ("\u{2192}, l", "focus the details, showing them if hidden"),
    ("h, Enter", "hide or show the details pane"),
    ("Tab", "the other pane"),
    ("o", "flip between side-by-side and stacked"),
    (
        "s",
        "cycle order: by name, by created (newest first), grouped by first tag",
    ),
    ("y", "copy the idea's name to the clipboard (OSC 52)"),
    (
        "/",
        "search names and titles; \"a phrase\" in quotes; +word keeps a tag starting with word; ! negates either; Enter keeps, Esc clears",
    ),
    ("?", "show or hide this panel"),
    ("R", "reload now"),
];
