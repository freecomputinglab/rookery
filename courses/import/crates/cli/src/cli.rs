use std::io::Write;
use std::sync::Arc;

use std::path::PathBuf;

use anyhow::{Context, anyhow};
use clap::{Parser, Subcommand};
use rookery_courses_catalog::{load_lastmods, should_fetch, store_lastmod};
use rookery_courses_record::{CourseFile, Store};
use rookery_courses_registrar::{BulkAccess, Query, Registrar, Registry, SchoolId};

#[derive(Debug, Parser)]
#[command(
    name = "rookery-courses-import",
    about = "Import university course catalogs as @rookery/courses records"
)]
pub struct Cli {
    /// Register the offline mock school.
    #[arg(long, global = true)]
    pub mock: bool,
    #[command(subcommand)]
    pub command: Command,
}

#[derive(Debug, Clone, Subcommand)]
pub enum Command {
    /// List known schools.
    Schools,
    /// List a school's terms.
    Terms {
        #[arg(long)]
        school: String,
    },
    /// Search a school's courses.
    Search {
        #[arg(long)]
        school: String,
        #[arg(long)]
        term: String,
        #[arg(long)]
        keyword: Option<String>,
        #[arg(long)]
        subject: Option<String>,
    },
    /// Fetch one course and write it as a course file, keeping the owner's own fields.
    Save {
        #[arg(long)]
        school: String,
        #[arg(long)]
        term: String,
        /// The registrar key of the course, as the registrar gives it.
        #[arg(long)]
        key: String,
        #[arg(long)]
        out: PathBuf,
    },
    /// Read one subject page of a school's catalog and write each course as a course file.
    Catalog {
        #[arg(long)]
        school: String,
        /// The subject's path segment in the catalog, e.g. `mcc_ue`.
        #[arg(long)]
        subject: String,
        #[arg(long)]
        out: PathBuf,
        /// Fetch even when the sitemap's lastmod is unchanged since the last save.
        #[arg(long)]
        refresh: bool,
    },
}

fn registrar_for(registry: &Registry, school: &str) -> anyhow::Result<Arc<dyn Registrar>> {
    registry
        .get(&SchoolId::from(school))
        .ok_or_else(|| anyhow!("unknown school `{school}`; run `schools` to list them"))
}

/// Output is space-separated, one item per line, code first.
pub async fn run_command(
    cmd: Command,
    registry: &Registry,
    out: &mut impl Write,
) -> anyhow::Result<()> {
    match cmd {
        Command::Schools => {
            for s in registry.schools() {
                writeln!(out, "{} {}", s.id, s.name)?;
            }
        }
        Command::Terms { school } => {
            for t in registrar_for(registry, &school)?.terms().await? {
                writeln!(out, "{} {}", t.code, t.label)?;
            }
        }
        Command::Search {
            school,
            term,
            keyword,
            subject,
        } => {
            let query = Query {
                term,
                keyword,
                subject,
            };
            for c in registrar_for(registry, &school)?.search(&query).await? {
                writeln!(
                    out,
                    "{} {} (section {})",
                    c.code,
                    c.title,
                    c.section.as_deref().unwrap_or("-")
                )?;
            }
        }
        Command::Save {
            school,
            term,
            key,
            out: root,
        } => {
            let registrar = registrar_for(registry, &school)?;
            let query = Query {
                term: term.clone(),
                keyword: None,
                subject: None,
            };
            let summary = registrar
                .search(&query)
                .await?
                .into_iter()
                .find(|c| c.key == key)
                .with_context(|| format!("no course with key `{key}` in term `{term}`"))?;
            let detail = registrar.details(&summary).await?;
            let label = registrar
                .terms()
                .await?
                .into_iter()
                .find(|t| t.code == term)
                .map(|t| t.label);
            let file = CourseFile::from_detail(&detail, label.as_deref(), chrono::Utc::now());
            let path = Store::new(root).save(file)?;
            writeln!(out, "{}", path.display())?;
        }
        Command::Catalog {
            school,
            subject,
            out: root,
            refresh,
        } => {
            let id = SchoolId::from(school.as_str());
            let source = crate::registry::catalog(&id)
                .ok_or_else(|| anyhow!("school `{school}` has no catalog source"))?;
            match source.access(&subject).await {
                BulkAccess::Allowed => {}
                BulkAccess::Disallowed { rule } => {
                    return Err(anyhow!("robots.txt disallows the catalog page: {rule}"));
                }
                BulkAccess::Unknown { reason } => {
                    return Err(anyhow!("cannot confirm robots.txt access: {reason}"));
                }
            }
            let lastmod_path = root.join(&school).join("lastmod.json");
            let stored = load_lastmods(&lastmod_path);
            let current = source.lastmod(&subject).await?;
            let stored = stored.get(&subject).map(String::as_str);
            if !should_fetch(stored, current.as_deref(), refresh) {
                writeln!(
                    out,
                    "catalog {subject}: unchanged since {}",
                    current.as_deref().unwrap_or("")
                )?;
                return Ok(());
            }
            let courses = source.fetch_subject(&subject).await?;
            let store = Store::new(&root);
            let now = chrono::Utc::now();
            for c in &courses {
                let path = store
                    .save(c.to_file(&id, now))
                    .with_context(|| format!("saving {}", c.code))?;
                writeln!(out, "{}", path.display())?;
            }
            if let Some(m) = &current {
                store_lastmod(&lastmod_path, &subject, m)
                    .with_context(|| format!("writing {}", lastmod_path.display()))?;
            }
            writeln!(
                out,
                "catalog {subject}: saved {} (lastmod {})",
                courses.len(),
                current.as_deref().unwrap_or("unknown")
            )?;
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::registry;

    async fn run(cmd: Command) -> String {
        let mut out = Vec::new();
        run_command(cmd, &registry::build(true), &mut out)
            .await
            .expect("command succeeds");
        String::from_utf8(out).expect("utf8")
    }

    #[tokio::test]
    async fn lists_mock_school_and_terms() {
        let schools = run(Command::Schools).await;
        assert!(
            schools.lines().any(|l| l.starts_with("mock ")),
            "got: {schools}"
        );
        let terms = run(Command::Terms {
            school: "mock".into(),
        })
        .await;
        assert!(terms.starts_with("2026F "), "got: {terms}");
    }

    #[tokio::test]
    async fn searches_the_mock() {
        let out = run(Command::Search {
            school: "mock".into(),
            term: "2026F".into(),
            keyword: None,
            subject: None,
        })
        .await;
        assert!(out.lines().count() >= 1, "got: {out}");
    }

    #[tokio::test]
    async fn unknown_school_errors() {
        let mut out = Vec::new();
        let r = run_command(
            Command::Terms {
                school: "nope".into(),
            },
            &registry::build(true),
            &mut out,
        )
        .await;
        assert!(r.is_err());
    }

    #[tokio::test]
    async fn catalog_refuses_a_school_without_one() {
        let mut out = Vec::new();
        let err = run_command(
            Command::Catalog {
                school: "mock".into(),
                subject: "x".into(),
                out: "unused".into(),
                refresh: false,
            },
            &registry::build(true),
            &mut out,
        )
        .await
        .expect_err("mock has no catalog");
        assert!(err.to_string().contains("no catalog source"), "{err}");
    }

    #[tokio::test]
    async fn save_writes_a_course_file() {
        let dir = tempfile::tempdir().expect("tempdir");
        let out = run(Command::Save {
            school: "mock".into(),
            term: "2026F".into(),
            key: "econ-101-001".into(),
            out: dir.path().to_path_buf(),
        })
        .await;
        let path = std::path::PathBuf::from(out.trim());
        assert!(
            path.starts_with(dir.path().join("mock/2026F")),
            "got: {out}"
        );
        let json: serde_json::Value =
            serde_json::from_str(&std::fs::read_to_string(&path).expect("file")).expect("json");
        assert_eq!(json["data"]["school"], "mock");
    }
}
