// Emits `events()` for two citations as a `<rookery-events>` beacon that
// `scripts/validate_schemas.py` queries and validates against core's schema
// plus the citation kind.
#import "/src/lib.typ": bibtex
#import "@rookery/core:0.2.1": rookery, events

#let BIB = "@article{smith2020,\n  title = {A Paper},\n  author = {Smith, Jo},\n  year = {2020},\n  journal = {Journal of Things},\n  doi = {10.1000/xyz},\n}\n\n@inproceedings{lee2021,\n  title = {A Talk},\n  booktitle = {Proceedings of Things},\n}\n"
#let refs = bibtex(BIB)

#show: rookery

#(refs.citation)("smith2020")[]
#(refs.citation)("lee2021")[]

#context [#metadata(events()) <rookery-events>]
