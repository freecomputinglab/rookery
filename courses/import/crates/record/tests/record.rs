use std::path::PathBuf;

use chrono::{Duration, TimeZone, Utc};
use rookery_courses_record::{Assignment, CourseFile, KIND_URI, Store, Week};
use rookery_courses_registrar::{CourseDetail, MockRegistrar, Query, Registrar};

async fn sample_details() -> Vec<CourseDetail> {
    let mock = MockRegistrar::sample();
    let query = Query {
        term: "2026F".into(),
        keyword: None,
        subject: None,
    };
    let mut out = Vec::new();
    for s in mock.search(&query).await.expect("search") {
        out.push(mock.details(&s).await.expect("details"));
    }
    out
}

fn now() -> chrono::DateTime<Utc> {
    Utc.with_ymd_and_hms(2026, 9, 1, 12, 0, 0).unwrap()
}

fn schema_root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../../..")
}

fn read_json(rel: &str) -> serde_json::Value {
    let text = std::fs::read_to_string(schema_root().join(rel)).expect("schema file");
    serde_json::from_str(&text).expect("schema json")
}

#[tokio::test]
async fn built_files_validate_against_the_course_schema() {
    let core = read_json("core/0.2.1/schema.json");
    let core_id = core["$id"].as_str().expect("core $id").to_owned();
    let course = read_json("courses/0.1.0/schema.json");
    let validator = jsonschema::options()
        .with_resource(
            core_id,
            jsonschema::Resource::from_contents(core).expect("core resource"),
        )
        .should_validate_formats(true)
        .build(&course)
        .expect("schema compiles");
    for d in sample_details().await {
        let file = CourseFile::from_detail(&d, Some("Fall 2026"), now());
        let mut file = file;
        file.data.weeks.push(Week {
            number: 1,
            date: None,
            topic: Some("Intro".into()),
            notes: None,
            readings: vec![],
        });
        let value = serde_json::to_value(&file).expect("to json");
        let errors: Vec<String> = validator
            .iter_errors(&value)
            .map(|e| e.to_string())
            .collect();
        assert!(errors.is_empty(), "{}: {errors:?}", file.name);
    }
}

#[tokio::test]
async fn built_files_name_the_course_kind() {
    for d in sample_details().await {
        let file = CourseFile::from_detail(&d, Some("Fall 2026"), now());
        assert!(
            file.kinds.iter().any(|k| k == KIND_URI),
            "{}: kinds {:?} lack KIND_URI",
            file.name,
            file.kinds
        );
    }
}

#[tokio::test]
async fn from_detail_maps_the_registrar_fields() {
    let d = &sample_details().await[0];
    let f = CourseFile::from_detail(d, Some("Fall 2026"), now());
    assert_eq!(f.name, "mock-2026f-econ-101-001");
    assert_eq!(f.title, "ECON 101 Principles of Economics");
    assert_eq!(
        f.tags
            .iter()
            .filter(|(_, v)| v.is_none())
            .map(|(k, _)| k.as_str())
            .collect::<Vec<_>>(),
        ["course", "school-mock", "term-2026f"]
    );
    assert_eq!(f.school(), Some("mock"));
    assert_eq!(f.term_code(), Some("2026F"));
    assert_eq!(f.term_label(), Some("Fall 2026"));
    assert_eq!(f.course_code(), Some("ECON 101"));
    assert_eq!(f.registrar_key(), Some(d.summary.key.as_str()));
    assert_eq!(f.instructors(), d.summary.instructors);
    assert_eq!(f.created.as_deref(), Some("2026-09-01T12:00:00"));
    assert_eq!(f.data.meetings[0].start, "09:00");
}

#[tokio::test]
async fn save_writes_under_school_and_term() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let path = store.save(CourseFile::from_detail(d, None, now())).unwrap();
    assert_eq!(
        path,
        dir.path().join("mock/2026F/mock-2026f-econ-101-001.json")
    );
    assert!(store.load(&path).is_ok());
}

#[tokio::test]
async fn resave_keeps_owner_fields_and_created() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let path = store.save(CourseFile::from_detail(d, None, now())).unwrap();

    let mut edited = store.load(&path).unwrap();
    edited.data.weeks.push(Week {
        number: 2,
        date: None,
        topic: Some("Supply".into()),
        notes: None,
        readings: vec![],
    });
    edited.data.assignments.push(Assignment {
        title: "Essay".into(),
        due: None,
        week: Some(2),
        weight: Some(0.2),
        description: None,
    });
    edited.set_withdrawn_at(Some(now()));
    std::fs::write(&path, serde_json::to_string(&edited).unwrap()).unwrap();

    let mut changed = d.clone();
    changed.summary.title = "Economics, Revised".into();
    let later = now() + Duration::days(7);
    store
        .save(CourseFile::from_detail(&changed, None, later))
        .unwrap();

    let got = store.load(&path).unwrap();
    assert_eq!(got.created.as_deref(), Some("2026-09-01T12:00:00"));
    assert_eq!(got.data.name, "Economics, Revised");
    assert_eq!(got.title, "ECON 101 Economics, Revised");
    assert_eq!(got.data.weeks, edited.data.weeks);
    assert_eq!(got.data.assignments, edited.data.assignments);
    assert_eq!(got.withdrawn_at(), None);
    assert!(!got.tags.contains_key("course-withdrawn"));
    assert!(got.data.updated_at.is_some_and(|t| t > now()));
}

#[tokio::test]
async fn unchanged_refresh_leaves_updated_at() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let path = store.save(CourseFile::from_detail(d, None, now())).unwrap();
    let first = store.load(&path).unwrap();
    let later = now() + Duration::days(1);
    store.save(CourseFile::from_detail(d, None, later)).unwrap();
    let second = store.load(&path).unwrap();
    assert_eq!(first.data.updated_at, second.data.updated_at);
    assert_eq!(first.created, second.created);
    assert_eq!(second.data.fetched_at, Some(later));
    assert!(
        !dir.path()
            .join("mock/2026F/mock-2026f-econ-101-001.json.tmp")
            .exists()
    );
}

#[tokio::test]
async fn colliding_sections_get_separate_files() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let a = CourseFile::from_detail(d, None, now());
    let mut b = a.clone();
    b.set_str("course-registrar-key", Some("other-key"));
    let key_a = a.registrar_key().map(str::to_owned);

    let pa = store.save(a.clone()).unwrap();
    let pb = store.save(b).unwrap();
    assert_ne!(pa, pb);
    assert!(
        pb.file_name()
            .unwrap()
            .to_string_lossy()
            .ends_with("-2.json")
    );
    assert_eq!(
        store.load(&pa).unwrap().registrar_key().map(str::to_owned),
        key_a
    );
    assert_eq!(store.load(&pb).unwrap().registrar_key(), Some("other-key"));

    assert_eq!(store.save(a).unwrap(), pa);
    let n = std::fs::read_dir(pa.parent().unwrap()).unwrap().count();
    assert_eq!(n, 2);
}

#[tokio::test]
async fn school_files_lists_course_files_and_skips_the_files_around_them() {
    let dir = tempfile::tempdir().expect("tempdir");
    let store = Store::new(dir.path());
    let path = store
        .save(CourseFile::from_detail(
            &sample_details().await[0],
            None,
            now(),
        ))
        .expect("save");
    std::fs::write(dir.path().join("robots-overrides.json"), "[]").expect("overrides");
    std::fs::write(dir.path().join("mock").join("lastmod.json"), "{}").expect("lastmod");
    assert_eq!(store.school_files("mock").expect("list"), [path]);
    assert!(store.school_files("other").expect("list").is_empty());
}

#[tokio::test]
async fn save_refuses_a_corrupt_existing_file_and_leaves_it_unchanged() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let file = CourseFile::from_detail(&sample_details().await[0], None, now());
    let path = store.path_for(&file);
    std::fs::create_dir_all(path.parent().unwrap()).unwrap();
    std::fs::write(&path, "{not json").unwrap();
    assert!(store.save(file).is_err());
    assert_eq!(std::fs::read_to_string(&path).unwrap(), "{not json");
}

#[tokio::test]
async fn concurrent_writes_to_one_path_leave_one_whole_file() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let a = CourseFile::from_detail(d, None, now());
    let mut changed = d.clone();
    changed.summary.title = "Economics, Revised".into();
    let b = CourseFile::from_detail(&changed, None, now());
    let path = store.path_for(&a);
    for _ in 0..50 {
        std::thread::scope(|s| {
            s.spawn(|| store.write_to(&path, &a).expect("write a"));
            s.spawn(|| store.write_to(&path, &b).expect("write b"));
        });
        let got = store.load(&path).expect("file parses after both writes");
        assert!(
            got.data.name == a.data.name || got.data.name == b.data.name,
            "neither body: {}",
            got.data.name
        );
    }
}

const VERSION_1: &str = r#"{
  "$schema": "https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json",
  "kinds": ["https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json#/$defs/course"],
  "name": "mock-2026f-econ-101-001",
  "title": "ECON 101 Principles of Economics",
  "tags": {"course": null, "school-mock": null, "term-2026f": null},
  "created": "2026-09-01T12:00:00",
  "data": {
    "schemaVersion": 1,
    "school": "mock",
    "termCode": "2026F",
    "termLabel": "Fall 2026",
    "registrarKey": "econ-101-001",
    "courseCode": "ECON 101",
    "name": "Principles of Economics",
    "section": "001",
    "instructors": ["A. Smith"],
    "url": "https://example.edu/econ-101",
    "withdrawnAt": "2026-10-01T00:00:00Z",
    "updatedAt": "2026-09-02T00:00:00Z"
  }
}"#;

#[test]
fn a_version_1_file_reads_as_version_2_with_its_facts_in_tags() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let path = dir.path().join("mock/2026F/mock-2026f-econ-101-001.json");
    std::fs::create_dir_all(path.parent().unwrap()).unwrap();
    std::fs::write(&path, VERSION_1).unwrap();

    let file = store.load(&path).unwrap();
    assert_eq!(file.data.schema_version, 2);
    let tags = serde_json::to_value(&file.tags).unwrap();
    assert_eq!(tags["course-school"], "mock");
    assert_eq!(tags["course-term"], "2026F");
    assert_eq!(tags["course-term-label"], "Fall 2026");
    assert_eq!(tags["course-registrar-key"], "econ-101-001");
    assert_eq!(tags["course-code"], "ECON 101");
    assert_eq!(tags["course-section"], "001");
    assert_eq!(tags["course-instructors"], serde_json::json!(["A. Smith"]));
    assert_eq!(tags["course-url"], "https://example.edu/econ-101");
    assert_eq!(tags["course-withdrawn"], "2026-10-01T00:00:00Z");
    assert!(tags.get("term-2026f").is_some());

    let data = serde_json::to_value(&file.data).unwrap();
    let keys: Vec<&str> = data
        .as_object()
        .unwrap()
        .keys()
        .map(String::as_str)
        .collect();
    assert_eq!(keys, ["name", "schemaVersion", "updatedAt"]);

    store.write_to(&path, &file).unwrap();
    let written: serde_json::Value =
        serde_json::from_str(&std::fs::read_to_string(&path).unwrap()).unwrap();
    assert_eq!(written["data"]["schemaVersion"], 2);
    assert!(written["data"].get("courseCode").is_none());
}

#[tokio::test]
async fn resaving_a_version_1_file_writes_version_2() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let fresh = CourseFile::from_detail(d, None, now());
    let path = store.path_for(&fresh);
    std::fs::create_dir_all(path.parent().unwrap()).unwrap();
    std::fs::write(
        &path,
        VERSION_1.replace("econ-101-001\"", &format!("{}\"", d.summary.key)),
    )
    .unwrap();

    assert_eq!(store.save(fresh).unwrap(), path);
    let written: serde_json::Value =
        serde_json::from_str(&std::fs::read_to_string(&path).unwrap()).unwrap();
    assert_eq!(written["data"]["schemaVersion"], 2);
    for k in [
        "school",
        "termCode",
        "registrarKey",
        "courseCode",
        "withdrawnAt",
    ] {
        assert!(written["data"].get(k).is_none(), "{k} left in data");
    }
    assert!(written["tags"].get("course-withdrawn").is_none());
    assert_eq!(written["tags"]["course-school"], "mock");
}

#[tokio::test]
async fn renumbered_section_merges_into_the_original_file() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let path = store.save(CourseFile::from_detail(d, None, now())).unwrap();

    let mut edited = store.load(&path).unwrap();
    edited.data.weeks.push(Week {
        number: 1,
        date: None,
        topic: Some("Scarcity".into()),
        notes: None,
        readings: vec![],
    });
    edited.data.assignments.push(Assignment {
        title: "Essay".into(),
        due: None,
        week: Some(1),
        weight: Some(0.2),
        description: None,
    });
    store.write_to(&path, &edited).unwrap();

    let mut renumbered = CourseFile::from_detail(d, None, now() + Duration::days(1));
    renumbered.set_str("course-section", Some("002"));
    renumbered.name = "mock-2026f-econ-101-002".into();
    assert_ne!(store.path_for(&renumbered), path);

    // A fresh store has no index to lean on.
    for store in [store.clone(), Store::new(dir.path())] {
        assert_eq!(store.save(renumbered.clone()).unwrap(), path);
    }
    let merged = store.load(&path).unwrap();
    assert_eq!(merged.name, edited.name);
    assert_eq!(merged.created, edited.created);
    assert_eq!(merged.data.weeks, edited.data.weeks);
    assert_eq!(merged.data.assignments, edited.data.assignments);
    assert_eq!(merged.section(), Some("002"));
    assert_eq!(store.school_files("mock").unwrap(), vec![path]);
}

#[tokio::test]
async fn reissued_key_gets_a_file_of_its_own() {
    let dir = tempfile::tempdir().unwrap();
    let store = Store::new(dir.path());
    let d = &sample_details().await[0];
    let a = CourseFile::from_detail(d, None, now());
    let mut b = a.clone();
    b.set_str("course-registrar-key", Some("reissued"));
    let pa = store.save(a).unwrap();
    let pb = store.save(b).unwrap();
    assert_ne!(pa, pb);
    assert!(pb.to_string_lossy().ends_with("-2.json"));
    assert_eq!(store.school_files("mock").unwrap().len(), 2);
}
