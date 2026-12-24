// Todos with a dependency chain and a priority, and the `todo-slipshow` deck
// that walks them.
#import "/content/_lib/rookery.typ": slipshow
#set document(title: "Work")

= Work

#todo("buy-lumber", title: [Buy lumber], priority: 5, done: datetime(year: 2026, month: 4, day: 20))[Cedar boards for the new beds.]

#todo("build-frames", title: [Build the frames], priority: 4, descends: ("buy-lumber",))[Twelve frames, assembled on site.]

#todo("fill-beds", title: [Fill the beds], priority: 3, descends: ("build-frames",), tags: timeline-tags(deadline: datetime(year: 2026, month: 6, day: 10)))[Compost, then topsoil.]

#todo("plant-herbs", title: [Plant the herb spiral], priority: 2, descends: ("fill-beds",))[Waits on the beds.]

== The deck

#todo-slipshow(today: TODAY)
