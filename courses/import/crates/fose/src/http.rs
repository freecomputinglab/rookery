//! HTTP helpers shared by the CourseLeaf sources: URL splitting, robots.txt access checks and
//! bot-challenge (WAF) detection.

use reqwest::StatusCode;
use rookery_courses_registrar::{BulkAccess, RegistrarError, SchoolId};

use crate::robots;

const WAF_REASON: &str = "registrar returned a bot challenge (AWS WAF)";

/// Splits `scheme://host[:port]/path` into (`scheme://host[:port]`, `/path`). The path always
/// starts with `/`, and is `/` when the URL has none. Query strings and fragments stay in the path.
pub fn split_url(url: &str) -> Option<(String, String)> {
    let after = url.find("://")? + 3;
    if after >= url.len() {
        return None;
    }
    Some(match url[after..].find('/') {
        Some(i) => (url[..after + i].to_owned(), url[after + i..].to_owned()),
        None => (url.to_owned(), "/".to_owned()),
    })
}

/// Whether the origin's robots.txt lets the importer fetch `url`. A missing robots.txt (404/410)
/// means allowed; a bot challenge, any other non-2xx or a network error means unknown.
pub async fn robots_access(client: &reqwest::Client, url: &str) -> BulkAccess {
    let unknown = |reason: String| BulkAccess::Unknown { reason };
    let Some((origin, path)) = split_url(url) else {
        return unknown(format!("cannot parse url {url}"));
    };
    let resp = match client.get(format!("{origin}/robots.txt")).send().await {
        Ok(r) => r,
        Err(e) => return unknown(format!("robots.txt request failed: {e}")),
    };
    let status = resp.status().as_u16();
    let waf = is_waf(&resp);
    // The body is only read on a 200, matching `robots_verdict`'s contract.
    let body = if status == StatusCode::OK.as_u16() && !waf {
        match resp.text().await {
            Ok(body) => Some(body),
            Err(e) => return unknown(format!("robots.txt body unreadable: {e}")),
        }
    } else {
        None
    };
    robots_verdict(status, waf, body.as_deref(), &path)
}

/// The decision behind `robots_access`, with the network stripped out. Checks run in this order:
/// a bot challenge is unknown; 404 and 410 mean allowed; any other non-200 is unknown; a 200 is
/// evaluated against the body, and is unknown when the body could not be read.
pub fn robots_verdict(status: u16, waf: bool, body: Option<&str>, path: &str) -> BulkAccess {
    if waf {
        return BulkAccess::Unknown {
            reason: format!("robots.txt: {WAF_REASON}"),
        };
    }
    if status == StatusCode::NOT_FOUND.as_u16() || status == StatusCode::GONE.as_u16() {
        return BulkAccess::Allowed;
    }
    if status != StatusCode::OK.as_u16() {
        return BulkAccess::Unknown {
            reason: format!("robots.txt returned HTTP {status}"),
        };
    }
    match body {
        Some(body) => robots::evaluate(body, "rookery-courses-import", path),
        None => BulkAccess::Unknown {
            reason: "robots.txt body unreadable".to_owned(),
        },
    }
}

/// Maps a bot challenge (HTTP 202 or an `x-amzn-waf-action` header) to `Blocked`.
pub fn check_waf(resp: &reqwest::Response, school: &SchoolId) -> Result<(), RegistrarError> {
    if is_waf(resp) {
        return Err(RegistrarError::Blocked {
            school: school.clone(),
            reason: WAF_REASON.to_owned(),
        });
    }
    Ok(())
}

fn is_waf(resp: &reqwest::Response) -> bool {
    resp.status() == StatusCode::ACCEPTED || resp.headers().contains_key("x-amzn-waf-action")
}

#[cfg(test)]
mod tests {
    use super::{robots_verdict, split_url};
    use rookery_courses_registrar::BulkAccess;

    fn split(u: &str) -> Option<(String, String)> {
        split_url(u)
    }

    const DISALLOW_API: &str = "User-agent: *\nDisallow: /class-search/api\n";
    const ALLOW_ALL: &str = "User-agent: *\nDisallow:\n";

    #[test]
    fn verdict_waf_status_202_is_unknown() {
        assert!(matches!(
            robots_verdict(202, true, None, "/"),
            BulkAccess::Unknown { .. }
        ));
    }

    #[test]
    fn verdict_waf_header_on_200_is_unknown() {
        assert!(matches!(
            robots_verdict(200, true, Some(ALLOW_ALL), "/"),
            BulkAccess::Unknown { .. }
        ));
    }

    #[test]
    fn verdict_404_is_allowed() {
        assert_eq!(robots_verdict(404, false, None, "/"), BulkAccess::Allowed);
    }

    #[test]
    fn verdict_410_is_allowed() {
        assert_eq!(robots_verdict(410, false, None, "/"), BulkAccess::Allowed);
    }

    #[test]
    fn verdict_500_is_unknown() {
        assert!(matches!(
            robots_verdict(500, false, None, "/"),
            BulkAccess::Unknown { .. }
        ));
    }

    #[test]
    fn verdict_200_disallowing_body_is_disallowed() {
        assert!(matches!(
            robots_verdict(200, false, Some(DISALLOW_API), "/class-search/api/x"),
            BulkAccess::Disallowed { .. }
        ));
    }

    #[test]
    fn verdict_200_allowing_body_is_allowed() {
        assert_eq!(
            robots_verdict(200, false, Some(ALLOW_ALL), "/class-search/api/x"),
            BulkAccess::Allowed
        );
    }

    #[test]
    fn verdict_200_without_body_is_unknown() {
        assert!(matches!(
            robots_verdict(200, false, None, "/"),
            BulkAccess::Unknown { .. }
        ));
    }

    #[test]
    fn origin_with_trailing_slash() {
        assert_eq!(
            split("https://bulletins.nyu.edu/"),
            Some(("https://bulletins.nyu.edu".into(), "/".into()))
        );
    }

    #[test]
    fn sub_path() {
        assert_eq!(
            split("https://bulletins.nyu.edu/class-search/"),
            Some(("https://bulletins.nyu.edu".into(), "/class-search/".into()))
        );
    }

    #[test]
    fn port() {
        assert_eq!(
            split("http://localhost:8080/a/b"),
            Some(("http://localhost:8080".into(), "/a/b".into()))
        );
    }

    #[test]
    fn no_trailing_slash() {
        assert_eq!(
            split("https://x.edu"),
            Some(("https://x.edu".into(), "/".into()))
        );
        assert_eq!(split("nope"), None);
        assert_eq!(split("https://"), None);
    }
}
