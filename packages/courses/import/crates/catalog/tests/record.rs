use chrono::Utc;
use rookery_courses_catalog::CatalogCourse;
use rookery_courses_record::{Store, Week};
use rookery_courses_registrar::SchoolId;

fn course(code: &str, title: &str) -> CatalogCourse {
    CatalogCourse {
        code: code.to_owned(),
        title: title.to_owned(),
        description: Some("About media.".to_owned()),
        url: "https://bulletins.nyu.edu/courses/mcc_ue/".to_owned(),
    }
}

fn json_files(dir: &std::path::Path) -> usize {
    std::fs::read_dir(dir)
        .unwrap()
        .filter(|e| {
            e.as_ref()
                .unwrap()
                .path()
                .extension()
                .is_some_and(|x| x == "json")
        })
        .count()
}

#[test]
fn catalog_file_is_termless_and_idea_shaped() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let file = course("MCC-UE 1", "Intro").to_file(&SchoolId::from("nyu"), Utc::now());
    assert!(file.term_code().is_none() && file.registrar_key().is_none());
    let path = store.save(file).unwrap();
    assert!(
        path.starts_with(dir.path().join("nyu").join("_uncategorized")),
        "{path:?}"
    );
    let json: serde_json::Value =
        serde_json::from_str(&std::fs::read_to_string(&path).unwrap()).unwrap();
    assert_eq!(json["name"], "nyu-mcc-ue-1");
    assert_eq!(json["title"], "MCC-UE 1 Intro");
    assert!(json["tags"].get("course").is_some());
    assert_eq!(json["tags"]["course-code"], "MCC-UE 1");
    assert_eq!(json["tags"]["course-school"], "nyu");
    assert!(json["data"].get("courseCode").is_none());
}

#[test]
fn saving_twice_merges_and_keeps_hand_edits() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let school = SchoolId::from("nyu");
    let mk = |c, t| course(c, t).to_file(&school, Utc::now());
    let path = store.save(mk("MCC-UE 1", "Intro")).unwrap();
    let mut file = store.load(&path).unwrap();
    file.data.weeks.push(Week {
        number: 1,
        date: None,
        topic: Some("Hand edit".to_owned()),
        notes: None,
        readings: vec![],
    });
    std::fs::write(&path, serde_json::to_string_pretty(&file).unwrap()).unwrap();
    store.save(mk("MCC-UE 2", "Other")).unwrap();
    let again = store.save(mk("MCC-UE 1", "Intro, renamed")).unwrap();
    assert_eq!(again, path);
    let loaded = store.load(&path).unwrap();
    assert_eq!(loaded.data.name, "Intro, renamed");
    assert_eq!(loaded.data.weeks.len(), 1);
    assert_eq!(
        json_files(&dir.path().join("nyu").join("_uncategorized")),
        2
    );
}
