// `display-anchor`: set through the state BEFORE `rookery.with`, as a prelude
// would. `rookery.with` without the flag must leave it on.
#import "/src/lib.typ": *
#state("rheo-idea-show-anchor").update(true)
#show: rookery.with()

#idea(title: [Titled note])[body] <titled>

#idea[body of an untitled note] <untitled>
