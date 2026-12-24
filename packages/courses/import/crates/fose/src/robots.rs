//! A small robots.txt evaluator (RFC 9309 matching) for [`BulkAccess`].

use rookery_courses_registrar::BulkAccess;

/// Decides whether `user_agent_token` may fetch `path` under `robots_txt`.
///
/// Uses the group naming the token (case-insensitive), else the `*` group. The longest
/// matching rule wins; on a tie `Allow` wins. No matching rule means allowed.
pub fn evaluate(robots_txt: &str, user_agent_token: &str, path: &str) -> BulkAccess {
    let token = user_agent_token.to_ascii_lowercase();
    // (agents, rules) per group; rules are (is_allow, pattern, original line).
    type Rule = (bool, String, String);
    let mut groups: Vec<(Vec<String>, Vec<Rule>)> = Vec::new();
    let mut last_was_agent = false;
    for raw in robots_txt.lines() {
        let line = raw.split('#').next().unwrap_or("").trim();
        let Some((key, value)) = line.split_once(':') else {
            continue;
        };
        let (key, value) = (key.trim().to_ascii_lowercase(), value.trim());
        match key.as_str() {
            "user-agent" => {
                if !last_was_agent || groups.is_empty() {
                    groups.push((Vec::new(), Vec::new()));
                }
                groups
                    .last_mut()
                    .expect("group pushed above")
                    .0
                    .push(value.to_ascii_lowercase());
                last_was_agent = true;
            }
            "allow" | "disallow" => {
                last_was_agent = false;
                if let Some(g) = groups.last_mut() {
                    g.1.push((key == "allow", value.to_owned(), line.to_owned()));
                }
            }
            _ => last_was_agent = false,
        }
    }
    let named = |g: &&(Vec<String>, Vec<Rule>)| g.0.contains(&token);
    let group = groups
        .iter()
        .find(named)
        .or_else(|| groups.iter().find(|g| g.0.iter().any(|a| a == "*")));
    let Some((_, rules)) = group else {
        return BulkAccess::Allowed;
    };
    let mut best: Option<(usize, bool, &str)> = None;
    for (allow, pattern, line) in rules {
        if pattern.is_empty() || !matches(pattern, path) {
            continue;
        }
        let len = pattern.len();
        let better = match best {
            None => true,
            Some((l, a, _)) => len > l || (len == l && *allow && !a),
        };
        if better {
            best = Some((len, *allow, line));
        }
    }
    match best {
        Some((_, false, line)) => BulkAccess::Disallowed {
            rule: line.to_owned(),
        },
        _ => BulkAccess::Allowed,
    }
}

/// Prefix match with `*` wildcards and an optional trailing `$` anchor.
fn matches(pattern: &str, path: &str) -> bool {
    match pattern.strip_suffix('$') {
        Some(p) => glob(p, path, true),
        None => glob(pattern, path, false),
    }
}

fn glob(pattern: &str, path: &str, anchored: bool) -> bool {
    match pattern.split_once('*') {
        None => {
            if anchored {
                path == pattern
            } else {
                path.starts_with(pattern)
            }
        }
        Some((head, tail)) => match path.strip_prefix(head) {
            None => false,
            Some(rest) => (0..=rest.len())
                .filter(|&i| rest.is_char_boundary(i))
                .any(|i| glob(tail, &rest[i..], anchored)),
        },
    }
}
