//! The `bd watch` search grammar over ideas: plain words match the name or
//! title (and, for a full idea, the JSON text of `data`), `+prefix` matches
//! the start of a tag name, a leading `!` negates either, and `"a phrase"` in
//! double quotes is one word containing spaces. `parse` is the birds CLI's,
//! unchanged.

use crate::{Idea, Summary};

#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct SearchQuery {
    words: Vec<String>,
    tags: Vec<String>,
    not_words: Vec<String>,
    not_tags: Vec<String>,
}

impl SearchQuery {
    /// Tokenizes `input` left to right. Each token may start with `!`
    /// (negated) and then `+` (tag prefix); a following `"` opens a phrase
    /// that runs to the next `"` or the end of input, spaces included. Text
    /// is lowercased; empty tokens (a lone `!`, `+`, `""`) are ignored.
    pub fn parse(input: &str) -> Self {
        let mut query = Self::default();
        let mut chars = input.chars().peekable();
        loop {
            while chars.next_if(|c| c.is_whitespace()).is_some() {}
            if chars.peek().is_none() {
                break;
            }
            let negated = chars.next_if_eq(&'!').is_some();
            let tag = chars.next_if_eq(&'+').is_some();
            let mut text = String::new();
            if chars.next_if_eq(&'"').is_some() {
                while let Some(c) = chars.next_if(|c| *c != '"') {
                    text.push(c);
                }
                chars.next_if_eq(&'"');
            } else {
                while let Some(c) = chars.next_if(|c| !c.is_whitespace()) {
                    text.push(c);
                }
            }
            let text = text.to_lowercase();
            if text.is_empty() {
                continue;
            }
            match (negated, tag) {
                (false, false) => query.words.push(text),
                (false, true) => query.tags.push(text),
                (true, false) => query.not_words.push(text),
                (true, true) => query.not_tags.push(text),
            }
        }
        query
    }

    /// Whether the query has no tokens, and so matches everything.
    pub fn is_empty(&self) -> bool {
        self.words.is_empty()
            && self.tags.is_empty()
            && self.not_words.is_empty()
            && self.not_tags.is_empty()
    }

    /// Words against `name` and `title`, tag prefixes against tag names.
    pub fn matches_summary(&self, s: &Summary) -> bool {
        let texts = [s.name.to_lowercase(), title_text(s.title.as_deref())];
        self.holds(&texts, s.tags.iter().map(String::as_str))
    }

    /// As [`SearchQuery::matches_summary`], with words also searched in the
    /// JSON text of `data`.
    pub fn matches_idea(&self, i: &Idea) -> bool {
        let data = i
            .data
            .as_ref()
            .map(|d| serde_json::to_string(d).unwrap_or_default().to_lowercase())
            .unwrap_or_default();
        let texts = [i.name.to_lowercase(), title_text(i.title.as_deref()), data];
        self.holds(&texts, i.tags.keys().map(String::as_str))
    }

    fn holds<'a>(&self, texts: &[String], tags: impl Iterator<Item = &'a str>) -> bool {
        let has = |word: &String| texts.iter().any(|t| t.contains(word.as_str()));
        if !self.words.iter().all(has) || self.not_words.iter().any(has) {
            return false;
        }
        let tags: Vec<String> = tags.map(str::to_lowercase).collect();
        let has_tag = |prefix: &String| tags.iter().any(|t| t.starts_with(prefix.as_str()));
        self.tags.iter().all(has_tag) && !self.not_tags.iter().any(has_tag)
    }
}

fn title_text(title: Option<&str>) -> String {
    title.unwrap_or_default().to_lowercase()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::BTreeMap;

    fn summary(name: &str, title: &str, tags: &[&str]) -> Summary {
        Summary {
            name: name.to_string(),
            title: Some(title.to_string()),
            tags: tags.iter().map(|t| t.to_string()).collect(),
            kinds: Vec::new(),
            created: None,
            href: None,
            extra: Default::default(),
        }
    }

    fn titled(title: &str) -> Summary {
        summary("a1", title, &[])
    }

    fn labelled(tags: &[&str]) -> Summary {
        summary("a1", "t", tags)
    }

    #[test]
    fn an_empty_query_matches_everything() {
        let v = titled("anything");
        assert!(SearchQuery::parse("").matches_summary(&v));
        assert!(SearchQuery::parse("   ").matches_summary(&v));
        assert!(SearchQuery::parse("").is_empty());
    }

    #[test]
    fn a_word_matches_the_title_case_insensitively() {
        let v = titled("Fix The Flight");
        assert!(SearchQuery::parse("flight").matches_summary(&v));
        assert!(SearchQuery::parse("FLIGHT").matches_summary(&v));
        assert!(!SearchQuery::parse("nest").matches_summary(&v));
    }

    #[test]
    fn a_word_matches_the_name() {
        let v = summary("reading-list", "t", &[]);
        assert!(SearchQuery::parse("reading").matches_summary(&v));
    }

    #[test]
    fn two_words_must_both_match() {
        let v = summary("landing", "flight", &[]);
        assert!(SearchQuery::parse("flight landing").matches_summary(&v));
        assert!(!SearchQuery::parse("flight nest").matches_summary(&v));
    }

    #[test]
    fn a_tag_token_is_a_prefix_match() {
        let query = SearchQuery::parse("+do");
        assert!(query.matches_summary(&labelled(&["docs"])));
        assert!(!query.matches_summary(&labelled(&["undo"])));
    }

    #[test]
    fn a_plus_school_keeps_both_schools() {
        let q = SearchQuery::parse("+school");
        assert!(q.matches_summary(&labelled(&["school-nyu"])));
        assert!(q.matches_summary(&labelled(&["school-brown"])));
        assert!(!q.matches_summary(&labelled(&["reading"])));
        assert!(SearchQuery::parse("+school-").matches_summary(&labelled(&["school-nyu"])));
    }

    #[test]
    fn a_bang_plus_drops_one_school() {
        let q = SearchQuery::parse("!+school-nyu");
        assert!(!q.matches_summary(&labelled(&["school-nyu"])));
        assert!(q.matches_summary(&labelled(&["school-brown"])));
    }

    #[test]
    fn a_bare_plus_is_ignored() {
        assert!(SearchQuery::parse("+").matches_summary(&titled("x")));
    }

    #[test]
    fn a_word_and_a_tag_must_both_hold() {
        let v = summary("a1", "flight", &["docs"]);
        assert!(SearchQuery::parse("flight +do").matches_summary(&v));
        assert!(!SearchQuery::parse("nest +do").matches_summary(&v));
        assert!(!SearchQuery::parse("flight +zz").matches_summary(&v));
    }

    #[test]
    fn a_bang_word_excludes_matches() {
        let q = SearchQuery::parse("!foo");
        assert!(!q.matches_summary(&titled("has foo")));
        assert!(q.matches_summary(&titled("neither")));
    }

    #[test]
    fn a_quoted_phrase_matches_as_one_substring() {
        let q = SearchQuery::parse("\"happy days\"");
        assert!(q.matches_summary(&titled("Happy days ahead")));
        assert!(!q.matches_summary(&titled("days are happy")));
    }

    #[test]
    fn a_negated_phrase_excludes() {
        let q = SearchQuery::parse("!\"happy days\"");
        assert!(!q.matches_summary(&titled("Happy days ahead")));
        assert!(q.matches_summary(&titled("days are happy")));
    }

    #[test]
    fn an_unclosed_quote_takes_the_rest_of_the_input() {
        assert!(SearchQuery::parse("\"happy da").matches_summary(&titled("happy days")));
    }

    #[test]
    fn lone_operators_are_ignored() {
        for input in ["!", "!+", "\"\"", "!\"\""] {
            assert!(
                SearchQuery::parse(input).matches_summary(&titled("x")),
                "{input}"
            );
        }
    }

    #[test]
    fn positive_and_negative_terms_combine() {
        let q = SearchQuery::parse("flight !+interactive");
        assert!(q.matches_summary(&titled("flight")));
        assert!(!q.matches_summary(&summary("a1", "flight", &["interactive"])));
    }

    #[test]
    fn parse_sorts_tokens_into_four_lists() {
        let s = |x: &str| x.to_string();
        assert_eq!(
            SearchQuery::parse("a +b !c !+d \"e f\""),
            SearchQuery {
                words: vec![s("a"), s("e f")],
                tags: vec![s("b")],
                not_words: vec![s("c")],
                not_tags: vec![s("d")],
            }
        );
    }

    #[test]
    fn matches_idea_finds_a_word_only_in_data() {
        let idea = Idea {
            schema: None,
            name: "n".to_string(),
            title: Some("Title".to_string()),
            tags: BTreeMap::from([("school-nyu".to_string(), serde_json::Value::Null)]),
            created: None,
            from: Vec::new(),
            descends: Vec::new(),
            href: None,
            body: None,
            data: Some(serde_json::json!({"room": "Bobst LL1"})),
            kinds: Vec::new(),
            extra: Default::default(),
        };
        assert!(SearchQuery::parse("bobst").matches_idea(&idea));
        assert!(!SearchQuery::parse("bobst").matches_summary(&idea.summary()));
        assert!(SearchQuery::parse("+school bobst").matches_idea(&idea));
        assert!(!SearchQuery::parse("!bobst").matches_idea(&idea));
    }
}
