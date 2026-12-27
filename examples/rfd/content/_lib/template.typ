// The site's page chrome: rookery with ids prefixed `rfd`, so each RFD is the
// note `rfd:<number>` and its page lands at `rfd/<number>.html`.
#import "/content/_lib/rookery.typ": *

#let template(doc) = {
  show: rookery.with(prefix: "rfd")
  doc
}
