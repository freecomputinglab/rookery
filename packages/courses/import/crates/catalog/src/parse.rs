//! Pure parsing of a CourseLeaf catalog subject page and sitemap.

use rookery_courses_registrar::{RegistrarError, Result};
use scraper::{ElementRef, Html, Selector};

use crate::CatalogCourse;

fn selector(css: &str) -> Selector {
    Selector::parse(css).expect("static selector is valid")
}

/// Normalises NBSP to a space and collapses whitespace runs.
fn clean(text: &str) -> String {
    text.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn text_of(el: ElementRef<'_>) -> String {
    clean(&el.text().collect::<String>())
}

/// Parses every `.courseblock` on a subject page. Credits and "Typically offered" are
/// deliberately dropped. Blocks with no code or title are skipped.
pub fn parse_subject_page(html: &str, page_url: &str) -> Result<Vec<CatalogCourse>> {
    let doc = Html::parse_document(html);
    let block = selector(".courseblock");
    let code = selector(".detail-code");
    let title = selector(".detail-title");
    let desc = selector(".courseblockextra");
    let mut courses = Vec::new();
    for b in doc.select(&block) {
        let (Some(c), Some(t)) = (b.select(&code).next(), b.select(&title).next()) else {
            continue;
        };
        let (c, t) = (text_of(c), text_of(t));
        if c.is_empty() || t.is_empty() {
            continue;
        }
        let description = b
            .select(&desc)
            .next()
            .map(text_of)
            .filter(|d| !d.is_empty());
        let url = match b.value().id() {
            Some(id) if !id.is_empty() => format!("{page_url}#{id}"),
            _ => page_url.to_owned(),
        };
        courses.push(CatalogCourse {
            code: c,
            title: t,
            description,
            url,
        });
    }
    if courses.is_empty() {
        return Err(RegistrarError::Parse(
            "no .courseblock elements on the page".to_owned(),
        ));
    }
    Ok(courses)
}

/// Finds the `<lastmod>` of the sitemap entry whose `<loc>` is `page_url`.
pub fn sitemap_lastmod(xml: &str, page_url: &str) -> Option<String> {
    for entry in xml.split("<url>").skip(1) {
        let entry = entry.split("</url>").next().unwrap_or(entry);
        let Some(loc) = tag(entry, "loc") else {
            continue;
        };
        if same_url(loc, page_url) {
            return tag(entry, "lastmod").map(str::to_owned);
        }
    }
    None
}

/// Compares urls ignoring scheme (`http` and `https` are equal), host case and one trailing `/`.
fn same_url(a: &str, b: &str) -> bool {
    normalize_url(a) == normalize_url(b)
}

fn normalize_url(url: &str) -> String {
    let url = url.trim();
    let rest = url.split_once("://").map_or(url, |(_, rest)| rest);
    let (host, path) = rest.split_once('/').unwrap_or((rest, ""));
    let path = path.strip_suffix('/').unwrap_or(path);
    format!("{}/{path}", host.to_ascii_lowercase())
}

fn tag<'a>(s: &'a str, name: &str) -> Option<&'a str> {
    let open = format!("<{name}>");
    let start = s.find(&open)? + open.len();
    let end = s[start..].find(&format!("</{name}>"))? + start;
    Some(s[start..end].trim())
}
