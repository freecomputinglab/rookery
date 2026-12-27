// Experiments, drafts and a submission epic, with the dependencies between
// them. `todo-slipshow` in `deck.typ` walks the same graph.
#set document(title: "Work")

= Work

#todo("run-survey", title: [Run the reader survey], priority: 5, done: datetime(year: 2026, month: 7, day: 20))[Thirty readers, three link styles.]

#todo("analyse-survey", title: [Analyse the survey], priority: 4, descends: ("run-survey",), done: datetime(year: 2026, month: 8, day: 14))[Medians and a mixed model.]

#todo("write-draft", title: [Write the first draft], priority: 4, descends: ("analyse-survey",))[Methods and results first.]

#todo("submission", title: [Submit to the conference], priority: 3, descends: ("write-draft", "figures", "ethics"), tags: timeline-tags(deadline: datetime(year: 2026, month: 10, day: 15)))[The epic: nothing is submitted until its parts are.]

#todo("figures", title: [Draw the figures], priority: 2, descends: ("analyse-survey",))[Three plots and a diagram.]

#todo("ethics", title: [File the ethics amendment], priority: 3)[Needed before any reader data leaves the lab.]
