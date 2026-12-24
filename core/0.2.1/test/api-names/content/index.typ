// Fixture for the JSON API's file names: two ideas whose names are not plain
// file names. `just test` compiles this project with rheo and asserts the
// files `asset()` wrote.
#import "@rookery/core:0.2.1": idea, rookery

#show: rookery.with(export: true)

#idea("cafe notes", title: [Cafe notes], tags: ("open bug",))[A name with a space.]

#idea("a/b", title: [A slash B])[A name with a slash.]
