// Shared `@rookery/core` configuration for this fixture. Kept in its own
// file and excluded from the spine so it is not compiled as a page.
#import "@rookery/core:0.2.2": rookery

#let template(doc) = {
  show: rookery
  doc
}
