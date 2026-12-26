#import "/src/lib.typ": *
#show: rookery
#idea(<boundary-secret>, tags: ("secret",))[Not for this build.]
#context assert.eq(idea-href("boundary-secret"), none)
