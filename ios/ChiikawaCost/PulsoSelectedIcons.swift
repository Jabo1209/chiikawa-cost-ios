// Selected from PulsoIcon 6.1.0. Only icons used by ChiikawaCost are compiled.

extension PulsoIcon {
    public static let arrowUpDown = PulsoIcon("ArrowUpDown", "arrow-up-down", nodes: [
        .path("m21 16-4 4-4-4", motion: IconMotion(.slide, y: 1, a: 2, ox: 17, oy: 12)),
        .path("M17 20V4", motion: IconMotion(.slide, y: 1, a: 2, ox: 17, oy: 12)),
        .path("m3 8 4-4 4 4", motion: IconMotion(.slide, y: -1, a: 2, ox: 7, oy: 12)),
        .path("M7 4v16", motion: IconMotion(.slide, y: -1, a: 2, ox: 7, oy: 12)),
    ], solid: [
        .path("m21 16-4 4-4-4", motion: IconMotion(.slide, y: 1, a: 2, ox: 17, oy: 12), fill: false),
        .path("M17 20V4", motion: IconMotion(.slide, y: 1, a: 2, ox: 17, oy: 12), fill: false),
        .path("m3 8 4-4 4 4", motion: IconMotion(.slide, y: -1, a: 2, ox: 7, oy: 12), fill: false),
        .path("M7 4v16", motion: IconMotion(.slide, y: -1, a: 2, ox: 7, oy: 12), fill: false),
    ])

    public static let banknote = PulsoIcon("Banknote", "banknote", nodes: [
        .rect(2, 6, 20, 12, rx: 2, ry: 2, motion: IconMotion(.flip, ox: 12, oy: 12)),
        .circle(12, 12, 2, motion: IconMotion(.spin, d: 0.1, a: -360, ox: 12, oy: 12)),
        .path("M6 12h.01M18 12h.01", motion: IconMotion(.fade, d: 0.2, ox: 12.005, oy: 12)),
    ], solid: [
        .rect(2, 6, 20, 12, rx: 2, ry: 2, motion: IconMotion(.flip, ox: 12, oy: 12)),
        .circle(12, 12, 2, motion: IconMotion(.spin, d: 0.1, a: -360, ox: 12, oy: 12), role: .cut),
        .path("M6 12h 0.01", motion: IconMotion(.fade, d: 0.2, ox: 12.005, oy: 12), role: .line),
        .path("M18 12h 0.01", motion: IconMotion(.fade, d: 0.2, ox: 12.005, oy: 12), role: .line),
    ])

    public static let calendar = PulsoIcon("Calendar", "calendar", nodes: [
        .path("M8 2v3", motion: IconMotion(.lift, ox: 8, oy: 3.5)),
        .path("M16 2v3", motion: IconMotion(.lift, d: 0.08, ox: 16, oy: 3.5)),
        .rect(3, 3, 18, 18, rx: 2, ry: 2, motion: IconMotion(.press, a: 0.05, ox: 12, oy: 21)),
        .path("M3 9h18", motion: IconMotion(.redraw, d: 0.15, ox: 12, oy: 9)),
    ], solid: [
        .path("M8 2v3", motion: IconMotion(.lift, ox: 8, oy: 3.5), role: .line),
        .path("M16 2v3", motion: IconMotion(.lift, d: 0.08, ox: 16, oy: 3.5), role: .line),
        .rect(3, 3, 18, 18, rx: 2, ry: 2, motion: IconMotion(.press, a: 0.05, ox: 12, oy: 21)),
        .path("M3 9h18", motion: IconMotion(.redraw, d: 0.15, ox: 12, oy: 9), role: .line),
    ])

    public static let chartBar = PulsoIcon("ChartBar", "chart-bar", nodes: [
        .path("M3 3v16a2 2 0 0 0 2 2h16", motion: IconMotion(.fade, ox: 12, oy: 12)),
        .path("M7 16h8", motion: IconMotion(.growX, d: 0.16, ox: 7, oy: 16)),
        .path("M7 11h12", motion: IconMotion(.growX, d: 0.08, ox: 7, oy: 11)),
        .path("M7 6h3", motion: IconMotion(.growX, ox: 7, oy: 6)),
    ], solid: [
        .path("M3 3v16a2 2 0 0 0 2 2h16", motion: IconMotion(.fade, ox: 12, oy: 12), fill: false),
        .path("M7 16h8", motion: IconMotion(.growX, d: 0.16, ox: 7, oy: 16), fill: false),
        .path("M7 11h12", motion: IconMotion(.growX, d: 0.08, ox: 7, oy: 11), fill: false),
        .path("M7 6h3", motion: IconMotion(.growX, ox: 7, oy: 6), fill: false),
    ])

    public static let check = PulsoIcon("Check", "check", nodes: [
        .path("M20 6 9 17l-5-5", motion: IconMotion(.draw, ox: 12, oy: 11.5)),
    ], solid: [
        .path("M20.707 6.293a1 1 0 0 1 0 1.414l-10 10a1 1 0 0 1 -1.414 0l-5 -5a1 1 0 0 1 1.414 -1.414l4.293 4.293l9.293 -9.293a1 1 0 0 1 1.414 0", motion: IconMotion(.draw, ox: 12, oy: 11.5), stroke: false),
    ])

    public static let chevronDown = PulsoIcon("ChevronDown", "chevron-down", nodes: [
        .path("m6 9 6 6 6-6", motion: IconMotion(.bounce, y: 1, a: 2, ox: 12, oy: 12)),
    ], solid: [
        .path("M18.707 8.293a1 1 0 0 1 0 1.414l-6 6a1 1 0 0 1 -1.414 0l-6 -6a1 1 0 0 1 1.414 -1.414l5.293 5.293l5.293 -5.293a1 1 0 0 1 1.414 0", motion: IconMotion(.bounce, y: 1, a: 2, ox: 12, oy: 12), stroke: false),
    ])

    public static let chevronRight = PulsoIcon("ChevronRight", "chevron-right", nodes: [
        .path("m9 18 6-6-6-6", motion: IconMotion(.bounce, x: 1, a: 2, ox: 12, oy: 12)),
    ], solid: [
        .path("M9.707 5.293l6 6a1 1 0 0 1 0 1.414l-6 6a1 1 0 1 1 -1.414 -1.414l5.293 -5.293l-5.293 -5.293a1 1 0 0 1 1.414 -1.414", motion: IconMotion(.bounce, x: 1, a: 2, ox: 12, oy: 12), stroke: false),
    ])

    public static let circleCheckBig = PulsoIcon("CircleCheckBig", "circle-check-big", nodes: [
        .path("M21.801 10A10 10 0 1 1 17 3.335", motion: IconMotion(.redraw, ox: 12.003, oy: 11.997)),
        .path("m9 11 3 3L22 4", motion: IconMotion(.draw, d: 0.2, ox: 15.5, oy: 9)),
    ], solid: [
        .path("M21.801 10A10 10 0 1 1 17 3.335", motion: IconMotion(.redraw, ox: 12.003, oy: 11.997), fill: false),
        .path("m9 11 3 3L22 4", motion: IconMotion(.draw, d: 0.2, ox: 15.5, oy: 9), fill: false),
    ])

    public static let circleDollarSign = PulsoIcon("CircleDollarSign", "circle-dollar-sign", nodes: [
        .circle(12, 12, 10, motion: IconMotion(.flip, ox: 12, oy: 12)),
        .path("M16 8h-6a2 2 0 1 0 0 4h4a2 2 0 1 1 0 4H8", motion: IconMotion(.redraw, d: 0.15, ox: 12, oy: 12)),
        .path("M12 18V6", motion: IconMotion(.grow, d: 0.2, ox: 12, oy: 12)),
    ], solid: [
        .circle(12, 12, 10, motion: IconMotion(.flip, ox: 12, oy: 12)),
        .path("M16 8h-6a2 2 0 1 0 0 4h4a2 2 0 1 1 0 4H8", motion: IconMotion(.redraw, d: 0.15, ox: 12, oy: 12), role: .line),
        .path("M12 18V6", motion: IconMotion(.grow, d: 0.2, ox: 12, oy: 12), role: .line),
    ])

    public static let circleEllipsis = PulsoIcon("CircleEllipsis", "circle-ellipsis", nodes: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .path("M17 12h.01", motion: IconMotion(.bounce, d: 0.16, y: -1, a: 1.5, ox: 17.005, oy: 12)),
        .path("M12 12h.01", motion: IconMotion(.bounce, d: 0.08, y: -1, a: 1.5, ox: 12.005, oy: 12)),
        .path("M7 12h.01", motion: IconMotion(.bounce, y: -1, a: 1.5, ox: 7.005, oy: 12)),
    ], solid: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .path("M17 12h.01", motion: IconMotion(.bounce, d: 0.16, y: -1, a: 1.5, ox: 17.005, oy: 12), role: .line),
        .path("M12 12h.01", motion: IconMotion(.bounce, d: 0.08, y: -1, a: 1.5, ox: 12.005, oy: 12), role: .line),
        .path("M7 12h.01", motion: IconMotion(.bounce, y: -1, a: 1.5, ox: 7.005, oy: 12), role: .line),
    ])

    public static let circleEqual = PulsoIcon("CircleEqual", "circle-equal", nodes: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .path("M7 10h10", motion: IconMotion(.growX, d: 0.1, ox: 7, oy: 10)),
        .path("M7 14h10", motion: IconMotion(.growX, d: 0.2, ox: 17, oy: 14)),
    ], solid: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .path("M7 10h10", motion: IconMotion(.growX, d: 0.1, ox: 7, oy: 10), role: .line),
        .path("M7 14h10", motion: IconMotion(.growX, d: 0.2, ox: 17, oy: 14), role: .line),
    ])

    public static let circleUserRound = PulsoIcon("CircleUserRound", "circle-user-round", nodes: [
        .path("M17.925 20.056a6 6 0 0 0-11.851.001", motion: IconMotion(.rise, d: 0.1, a: 1, ox: 12, oy: 17.528)),
        .circle(12, 11, 4, motion: IconMotion(.float, a: 1.5, ox: 12, oy: 11)),
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
    ], solid: [
        .path("M17.925 20.056a6 6 0 0 0-11.851.001", motion: IconMotion(.rise, d: 0.1, a: 1, ox: 12, oy: 17.528), role: .cut),
        .circle(12, 11, 4, motion: IconMotion(.float, a: 1.5, ox: 12, oy: 11), role: .cut),
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
    ])

    public static let clock = PulsoIcon("Clock", "clock", nodes: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .path("M12 6v6l4 2", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12)),
    ], solid: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .path("M12 6v6l4 2", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12), role: .line),
    ])

    public static let creditCard = PulsoIcon("CreditCard", "credit-card", nodes: [
        .rect(2, 5, 20, 14, rx: 2, ry: 2, motion: IconMotion(.flip, ox: 12, oy: 12)),
        .line(2, 10, 22, 10, motion: IconMotion(.flip, ox: 12, oy: 12)),
        .path("M6 14h2", motion: IconMotion(.flip, ox: 12, oy: 12)),
    ], solid: [
        .path("M22 10v6a4 4 0 0 1 -4 4h-12a4 4 0 0 1 -4 -4v-6h20zm-14.99 4h-.01a1 1 0 1 0 .01 2a1 1 0 0 0 0 -2m5.99 0h-2a1 1 0 0 0 0 2h2a1 1 0 0 0 0 -2zm5 -10a4 4 0 0 1 4 4h-20a4 4 0 0 1 4 -4h12z", motion: IconMotion(.flip, ox: 12, oy: 12), stroke: false),
    ])

    public static let download = PulsoIcon("Download", "download", nodes: [
        .path("M12 15V3", motion: IconMotion(.bounce, y: 1, a: 3, ox: 12, oy: 9)),
        .path("M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4", motion: IconMotion(.press, d: 0.15, a: 0.06, ox: 12, oy: 21)),
        .path("m7 10 5 5 5-5", motion: IconMotion(.bounce, y: 1, a: 3, ox: 12, oy: 9)),
    ], solid: [
        .path("M12 15V3", motion: IconMotion(.bounce, y: 1, a: 3, ox: 12, oy: 9), fill: false),
        .path("M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4", motion: IconMotion(.press, d: 0.15, a: 0.06, ox: 12, oy: 21), fill: false),
        .path("m7 10 5 5 5-5", motion: IconMotion(.bounce, y: 1, a: 3, ox: 12, oy: 9), fill: false),
    ])

    public static let heart = PulsoIcon("Heart", "heart", nodes: [
        .path("M2 9.5a5.5 5.5 0 0 1 9.591-3.676.56.56 0 0 0 .818 0A5.49 5.49 0 0 1 22 9.5c0 2.29-1.5 4-3 5.5l-5.492 5.313a2 2 0 0 1-3 .019L5 15c-1.5-1.5-3-3.2-3-5.5", motion: IconMotion(.beat, a: 0.2, ox: 12, oy: 12.492)),
    ], solid: [
        .path("M6.979 3.074a6 6 0 0 1 4.988 1.425l.037 .033l.034 -.03a6 6 0 0 1 4.733 -1.44l.246 .036a6 6 0 0 1 3.364 10.008l-.18 .185l-.048 .041l-7.45 7.379a1 1 0 0 1 -1.313 .082l-.094 -.082l-7.493 -7.422a6 6 0 0 1 3.176 -10.215z", motion: IconMotion(.beat, a: 0.2, ox: 12, oy: 12.492), stroke: false),
    ])

    public static let image = PulsoIcon("Image", "image", nodes: [
        .rect(3, 3, 18, 18, rx: 2, ry: 2, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .circle(9, 9, 2, motion: IconMotion(.rise, d: 0.05, a: 3, ox: 9, oy: 9)),
        .path("m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21", motion: IconMotion(.draw, d: 0.15, ox: 13.5, oy: 16.164)),
    ], solid: [
        .rect(3, 3, 18, 18, rx: 2, ry: 2, motion: IconMotion(.press, a: 0.04, ox: 12, oy: 12)),
        .circle(9, 9, 2, motion: IconMotion(.rise, d: 0.05, a: 3, ox: 9, oy: 9), role: .cut),
        .path("m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21", motion: IconMotion(.draw, d: 0.15, ox: 13.5, oy: 16.164), role: .line),
    ])

    public static let info = PulsoIcon("Info", "info", nodes: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.05, ox: 12, oy: 12)),
        .path("M12 16v-4", motion: IconMotion(.grow, d: 0.15, ox: 12, oy: 16)),
        .path("M12 8h.01", motion: IconMotion(.drop, d: 0.05, ox: 12.005, oy: 8)),
    ], solid: [
        .circle(12, 12, 10, motion: IconMotion(.press, a: 0.05, ox: 12, oy: 12)),
        .path("M12 16v-4", motion: IconMotion(.grow, d: 0.15, ox: 12, oy: 16), role: .line),
        .path("M12 8h.01", motion: IconMotion(.drop, d: 0.05, ox: 12.005, oy: 8), role: .line),
    ])

    public static let libraryBig = PulsoIcon("LibraryBig", "library-big", nodes: [
        .rect(3, 3, 8, 18, rx: 1, ry: 1, motion: IconMotion(.press, a: 0.05, ox: 7, oy: 21)),
        .path("M7 3v18", motion: IconMotion(.press, a: 0.05, ox: 7, oy: 21)),
        .path("M20.4 18.9c.2.5-.1 1.1-.6 1.3l-1.9.7c-.5.2-1.1-.1-1.3-.6L11.1 5.1c-.2-.5.1-1.1.6-1.3l1.9-.7c.5-.2 1.1.1 1.3.6Z", motion: IconMotion(.turn, d: 0.1, a: -8, ox: 20.5, oy: 21)),
    ], solid: [
        .rect(3, 3, 8, 18, rx: 1, ry: 1, motion: IconMotion(.press, a: 0.05, ox: 7, oy: 21)),
        .path("M7 3v18", motion: IconMotion(.press, a: 0.05, ox: 7, oy: 21), role: .line),
        .path("M20.4 18.9c.2.5-.1 1.1-.6 1.3l-1.9.7c-.5.2-1.1-.1-1.3-.6L11.1 5.1c-.2-.5.1-1.1.6-1.3l1.9-.7c.5-.2 1.1.1 1.3.6Z", motion: IconMotion(.turn, d: 0.1, a: -8, ox: 20.5, oy: 21)),
    ])

    public static let list = PulsoIcon("List", "list", nodes: [
        .path("M3 5h.01", motion: IconMotion(.pop, ox: 3.005, oy: 5)),
        .path("M3 12h.01", motion: IconMotion(.pop, d: 0.06, ox: 3.005, oy: 12)),
        .path("M3 19h.01", motion: IconMotion(.pop, d: 0.12, ox: 3.005, oy: 19)),
        .path("M8 5h13", motion: IconMotion(.growX, d: 0.05, ox: 8, oy: 12)),
        .path("M8 12h13", motion: IconMotion(.growX, d: 0.11, ox: 8, oy: 12)),
        .path("M8 19h13", motion: IconMotion(.growX, d: 0.17, ox: 8, oy: 12)),
    ], solid: [
        .path("M3 5h.01", motion: IconMotion(.pop, ox: 3.005, oy: 5), fill: false),
        .path("M3 12h.01", motion: IconMotion(.pop, d: 0.06, ox: 3.005, oy: 12), fill: false),
        .path("M3 19h.01", motion: IconMotion(.pop, d: 0.12, ox: 3.005, oy: 19), fill: false),
        .path("M8 5h13", motion: IconMotion(.growX, d: 0.05, ox: 8, oy: 12), fill: false),
        .path("M8 12h13", motion: IconMotion(.growX, d: 0.11, ox: 8, oy: 12), fill: false),
        .path("M8 19h13", motion: IconMotion(.growX, d: 0.17, ox: 8, oy: 12), fill: false),
    ])

    public static let package = PulsoIcon("Package", "package", nodes: [
        .path("M11 21.73a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73z", motion: IconMotion(.jelly, a: 0.06, ox: 12, oy: 22)),
        .path("M12 22V12", motion: IconMotion(.grow, d: 0.1, ox: 12, oy: 22)),
        .polyline([3.29, 7, 12, 12, 20.71, 7], motion: IconMotion(.jelly, a: 0.06, ox: 12, oy: 22)),
        .path("m7.5 4.27 9 5.15", motion: IconMotion(.fade, d: 0.05, ox: 12, oy: 6.845)),
    ], solid: [
        .path("M11 21.73a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73z", motion: IconMotion(.jelly, a: 0.06, ox: 12, oy: 22)),
        .path("M12 22V12", motion: IconMotion(.grow, d: 0.1, ox: 12, oy: 22), role: .line),
        .polyline([3.29, 7, 12, 12, 20.71, 7], motion: IconMotion(.jelly, a: 0.06, ox: 12, oy: 22), role: .line),
        .path("m7.5 4.27 9 5.15", motion: IconMotion(.fade, d: 0.05, ox: 12, oy: 6.845), role: .line),
    ])

    public static let pencil = PulsoIcon("Pencil", "pencil", nodes: [
        .path("M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z", motion: IconMotion(.tilt, a: 12, ox: 3, oy: 21)),
        .path("m15 5 4 4", motion: IconMotion(.tilt, a: 12, ox: 3, oy: 21)),
    ], solid: [
        .path("M12.085 6.5l5.415 5.415l-8.793 8.792a1 1 0 0 1 -.707 .293h-4a1 1 0 0 1 -1 -1v-4a1 1 0 0 1 .293 -.707zm5.406 -2.698a3.828 3.828 0 0 1 1.716 6.405l-.292 .293l-5.415 -5.415l.293 -.292a3.83 3.83 0 0 1 3.698 -.991", motion: IconMotion(.tilt, a: 12, ox: 3, oy: 21), stroke: false),
    ])

    public static let plus = PulsoIcon("Plus", "plus", nodes: [
        .path("M5 12h14", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("M12 5v14", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
    ], solid: [
        .path("M12 4a1 1 0 0 1 1 1v6h6a1 1 0 0 1 0 2h-6v6a1 1 0 0 1 -2 0v-6h-6a1 1 0 0 1 0 -2h6v-6a1 1 0 0 1 1 -1", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), stroke: false),
    ])

    public static let refreshCw = PulsoIcon("RefreshCw", "refresh-cw", nodes: [
        .path("M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12)),
        .path("M21 3v5h-5", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12)),
        .path("M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12)),
        .path("M8 16H3v5", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12)),
    ], solid: [
        .path("M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12), fill: false),
        .path("M21 3v5h-5", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12), fill: false),
        .path("M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12), fill: false),
        .path("M8 16H3v5", motion: IconMotion(.spin, a: 360, ox: 12, oy: 12), fill: false),
    ])

    public static let ruler = PulsoIcon("Ruler", "ruler", nodes: [
        .path("M21.3 15.3a2.4 2.4 0 0 1 0 3.4l-2.6 2.6a2.4 2.4 0 0 1-3.4 0L2.7 8.7a2.41 2.41 0 0 1 0-3.4l2.6-2.6a2.41 2.41 0 0 1 3.4 0Z", motion: IconMotion(.slide, x: 1, y: 1, a: 1, ox: 12.002, oy: 12.002)),
        .path("m14.5 12.5 2-2", motion: IconMotion(.pop, d: 0.15, ox: 15.5, oy: 11.5)),
        .path("m11.5 9.5 2-2", motion: IconMotion(.pop, d: 0.1, ox: 12.5, oy: 8.5)),
        .path("m8.5 6.5 2-2", motion: IconMotion(.pop, d: 0.05, ox: 9.5, oy: 5.5)),
        .path("m17.5 15.5 2-2", motion: IconMotion(.pop, d: 0.2, ox: 18.5, oy: 14.5)),
    ], solid: [
        .path("M21.3 15.3a2.4 2.4 0 0 1 0 3.4l-2.6 2.6a2.4 2.4 0 0 1-3.4 0L2.7 8.7a2.41 2.41 0 0 1 0-3.4l2.6-2.6a2.41 2.41 0 0 1 3.4 0Z", motion: IconMotion(.slide, x: 1, y: 1, a: 1, ox: 12.002, oy: 12.002)),
        .path("m14.5 12.5 2-2", motion: IconMotion(.pop, d: 0.15, ox: 15.5, oy: 11.5), role: .line),
        .path("m11.5 9.5 2-2", motion: IconMotion(.pop, d: 0.1, ox: 12.5, oy: 8.5), role: .line),
        .path("m8.5 6.5 2-2", motion: IconMotion(.pop, d: 0.05, ox: 9.5, oy: 5.5), role: .line),
        .path("m17.5 15.5 2-2", motion: IconMotion(.pop, d: 0.2, ox: 18.5, oy: 14.5), role: .line),
    ])

    public static let search = PulsoIcon("Search", "search", nodes: [
        .path("m21 21-4.34-4.34", motion: IconMotion(.swing, a: 14, ox: 11, oy: 11)),
        .circle(11, 11, 8, motion: IconMotion(.swing, a: 14, ox: 11, oy: 11)),
    ], solid: [
        .path("M14 3.072a8 8 0 0 1 2.32 11.834l5.387 5.387a1 1 0 0 1 -1.414 1.414l-5.388 -5.387a8 8 0 1 1 -.905 -13.249", motion: IconMotion(.swing, a: 14, ox: 11, oy: 11), stroke: false),
    ])

    public static let share2 = PulsoIcon("Share2", "share-2", nodes: [
        .circle(18, 5, 3, motion: IconMotion(.pop, d: 0.15, ox: 18, oy: 5)),
        .circle(6, 12, 3, motion: IconMotion(.pop, ox: 6, oy: 12)),
        .circle(18, 19, 3, motion: IconMotion(.pop, d: 0.28, ox: 18, oy: 19)),
        .line(8.59, 13.51, 15.42, 17.49, motion: IconMotion(.draw, d: 0.2, ox: 12.005, oy: 15.5)),
        .line(15.41, 6.51, 8.59, 10.49, motion: IconMotion(.draw, d: 0.08, ox: 12, oy: 8.5)),
    ], solid: [
        .circle(18, 5, 3, motion: IconMotion(.pop, d: 0.15, ox: 18, oy: 5)),
        .circle(6, 12, 3, motion: IconMotion(.pop, ox: 6, oy: 12)),
        .circle(18, 19, 3, motion: IconMotion(.pop, d: 0.28, ox: 18, oy: 19)),
        .line(8.59, 13.51, 15.42, 17.49, motion: IconMotion(.draw, d: 0.2, ox: 12.005, oy: 15.5), fill: false),
        .line(15.41, 6.51, 8.59, 10.49, motion: IconMotion(.draw, d: 0.08, ox: 12, oy: 8.5), fill: false),
    ])

    public static let shoppingCart = PulsoIcon("ShoppingCart", "shopping-cart", nodes: [
        .path("m2.05 2.05 1.099-.028a1 1 0 0 1 1.008.815l2.69 14.347A1 1 0 0 0 7.83 18H18", motion: IconMotion(.slide, x: 1, a: 1.5, ox: 12.025, oy: 10.011)),
        .path("M4.563 5h16.435a1 1 0 0 1 .981 1.204l-1.026 6.226A2 2 0 0 1 18.962 14H6.25", motion: IconMotion(.slide, x: 1, a: 1.5, ox: 12.025, oy: 10.011)),
        .circle(18, 20, 2, motion: IconMotion(.spin, a: 360, ox: 18, oy: 20)),
        .circle(8, 20, 2, motion: IconMotion(.spin, a: 360, ox: 8, oy: 20)),
    ], solid: [
        .path("m2.05 2.05 1.099-.028a1 1 0 0 1 1.008.815l2.69 14.347A1 1 0 0 0 7.83 18H18", motion: IconMotion(.slide, x: 1, a: 1.5, ox: 12.025, oy: 10.011), fill: false),
        .path("M4.563 5h16.435a1 1 0 0 1 .981 1.204l-1.026 6.226A2 2 0 0 1 18.962 14H6.25", motion: IconMotion(.slide, x: 1, a: 1.5, ox: 12.025, oy: 10.011)),
        .circle(18, 20, 2, motion: IconMotion(.spin, a: 360, ox: 18, oy: 20)),
        .circle(8, 20, 2, motion: IconMotion(.spin, a: 360, ox: 8, oy: 20)),
    ])

    public static let sparkles = PulsoIcon("Sparkles", "sparkles", nodes: [
        .path("M11.017 2.814a1 1 0 0 1 1.966 0l1.051 5.558a2 2 0 0 0 1.594 1.594l5.558 1.051a1 1 0 0 1 0 1.966l-5.558 1.051a2 2 0 0 0-1.594 1.594l-1.051 5.558a1 1 0 0 1-1.966 0l-1.051-5.558a2 2 0 0 0-1.594-1.594l-5.558-1.051a1 1 0 0 1 0-1.966l5.558-1.051a2 2 0 0 0 1.594-1.594z", motion: IconMotion(.twinkle, a: 20, ox: 12, oy: 12)),
        .path("M20 2v4", motion: IconMotion(.twinkle, d: 0.1, ox: 20, oy: 4)),
        .path("M22 4h-4", motion: IconMotion(.twinkle, d: 0.1, ox: 20, oy: 4)),
        .circle(4, 20, 2, motion: IconMotion(.pop, d: 0.2, ox: 4, oy: 20)),
    ], solid: [
        .path("M11.017 2.814a1 1 0 0 1 1.966 0l1.051 5.558a2 2 0 0 0 1.594 1.594l5.558 1.051a1 1 0 0 1 0 1.966l-5.558 1.051a2 2 0 0 0-1.594 1.594l-1.051 5.558a1 1 0 0 1-1.966 0l-1.051-5.558a2 2 0 0 0-1.594-1.594l-5.558-1.051a1 1 0 0 1 0-1.966l5.558-1.051a2 2 0 0 0 1.594-1.594z", motion: IconMotion(.twinkle, a: 20, ox: 12, oy: 12)),
        .path("M20 2v4", motion: IconMotion(.twinkle, d: 0.1, ox: 20, oy: 4), fill: false),
        .path("M22 4h-4", motion: IconMotion(.twinkle, d: 0.1, ox: 20, oy: 4), fill: false),
        .circle(4, 20, 2, motion: IconMotion(.pop, d: 0.2, ox: 4, oy: 20)),
    ])

    public static let store = PulsoIcon("Store", "store", nodes: [
        .path("M15 21v-5a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v5", motion: IconMotion(.grow, d: 0.15, ox: 12, oy: 21)),
        .path("M17.774 10.31a1.12 1.12 0 0 0-1.549 0 2.5 2.5 0 0 1-3.451 0 1.12 1.12 0 0 0-1.548 0 2.5 2.5 0 0 1-3.452 0 1.12 1.12 0 0 0-1.549 0 2.5 2.5 0 0 1-3.77-3.248l2.889-4.184A2 2 0 0 1 7 2h10a2 2 0 0 1 1.653.873l2.895 4.192a2.5 2.5 0 0 1-3.774 3.244", motion: IconMotion(.jelly, a: 0.08, ox: 12, oy: 2)),
        .path("M4 10.95V19a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8.05", motion: IconMotion(.press, d: 0.05, a: 0.04, ox: 12, oy: 21)),
    ], solid: [
        .path("M15 21v-5a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v5", motion: IconMotion(.grow, d: 0.15, ox: 12, oy: 21)),
        .path("M17.774 10.31a1.12 1.12 0 0 0-1.549 0 2.5 2.5 0 0 1-3.451 0 1.12 1.12 0 0 0-1.548 0 2.5 2.5 0 0 1-3.452 0 1.12 1.12 0 0 0-1.549 0 2.5 2.5 0 0 1-3.77-3.248l2.889-4.184A2 2 0 0 1 7 2h10a2 2 0 0 1 1.653.873l2.895 4.192a2.5 2.5 0 0 1-3.774 3.244", motion: IconMotion(.jelly, a: 0.08, ox: 12, oy: 2)),
        .path("M4 10.95V19a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8.05", motion: IconMotion(.press, d: 0.05, a: 0.04, ox: 12, oy: 21), fill: false),
    ])

    public static let tag = PulsoIcon("Tag", "tag", nodes: [
        .path("M12.586 2.586A2 2 0 0 0 11.172 2H4a2 2 0 0 0-2 2v7.172a2 2 0 0 0 .586 1.414l8.704 8.704a2.426 2.426 0 0 0 3.42 0l6.58-6.58a2.426 2.426 0 0 0 0-3.42z", motion: IconMotion(.swing, a: 10, ox: 3, oy: 3)),
        .circle(7.5, 7.5, 0.5, motion: IconMotion(.pop, d: 0.15, ox: 7.5, oy: 7.5), fill: true),
    ], solid: [
        .path("M12.586 2.586A2 2 0 0 0 11.172 2H4a2 2 0 0 0-2 2v7.172a2 2 0 0 0 .586 1.414l8.704 8.704a2.426 2.426 0 0 0 3.42 0l6.58-6.58a2.426 2.426 0 0 0 0-3.42z", motion: IconMotion(.swing, a: 10, ox: 3, oy: 3)),
        .circle(7.5, 7.5, 0.5, motion: IconMotion(.pop, d: 0.15, ox: 7.5, oy: 7.5), fill: true, role: .cut),
    ])

    public static let trash = PulsoIcon("Trash", "trash", nodes: [
        .path("M10 11v6", motion: IconMotion(.press, d: 0.05, a: 0.05, ox: 12, oy: 22)),
        .path("M14 11v6", motion: IconMotion(.press, d: 0.05, a: 0.05, ox: 12, oy: 22)),
        .path("M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6", motion: IconMotion(.press, d: 0.05, a: 0.05, ox: 12, oy: 22)),
        .path("M3 6h18", motion: IconMotion(.lift, a: -12, ox: 3, oy: 6)),
        .path("M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2", motion: IconMotion(.lift, a: -12, ox: 3, oy: 6)),
    ], solid: [
        .path("M10 11v6", motion: IconMotion(.press, d: 0.05, a: 0.05, ox: 12, oy: 22), role: .line),
        .path("M14 11v6", motion: IconMotion(.press, d: 0.05, a: 0.05, ox: 12, oy: 22), role: .line),
        .path("M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6", motion: IconMotion(.press, d: 0.05, a: 0.05, ox: 12, oy: 22)),
        .path("M3 6h18", motion: IconMotion(.lift, a: -12, ox: 3, oy: 6), fill: false),
        .path("M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2", motion: IconMotion(.lift, a: -12, ox: 3, oy: 6), fill: false),
    ])

    public static let undo2 = PulsoIcon("Undo2", "undo-2", nodes: [
        .path("M9 14 4 9l5-5", motion: IconMotion(.slide, x: -1, a: 2, ox: 6.5, oy: 9)),
        .path("M4 9h10.5a5.5 5.5 0 0 1 5.5 5.5a5.5 5.5 0 0 1-5.5 5.5H11", motion: IconMotion(.redraw, d: 0.1, ox: 12, oy: 14.5)),
    ], solid: [
        .path("M9 14 4 9l5-5", motion: IconMotion(.slide, x: -1, a: 2, ox: 6.5, oy: 9), fill: false),
        .path("M4 9h10.5a5.5 5.5 0 0 1 5.5 5.5a5.5 5.5 0 0 1-5.5 5.5H11", motion: IconMotion(.redraw, d: 0.1, ox: 12, oy: 14.5), fill: false),
    ])

    public static let upload = PulsoIcon("Upload", "upload", nodes: [
        .path("M12 3v12", motion: IconMotion(.bounce, y: -1, a: 3, ox: 12, oy: 9)),
        .path("m17 8-5-5-5 5", motion: IconMotion(.bounce, y: -1, a: 3, ox: 12, oy: 9)),
        .path("M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4", motion: IconMotion(.press, d: 0.15, a: 0.06, ox: 12, oy: 21)),
    ], solid: [
        .path("M12 3v12", motion: IconMotion(.bounce, y: -1, a: 3, ox: 12, oy: 9), fill: false),
        .path("m17 8-5-5-5 5", motion: IconMotion(.bounce, y: -1, a: 3, ox: 12, oy: 9), fill: false),
        .path("M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4", motion: IconMotion(.press, d: 0.15, a: 0.06, ox: 12, oy: 21), fill: false),
    ])

    public static let userRoundCheck = PulsoIcon("UserRoundCheck", "user-round-check", nodes: [
        .path("M2 21a8 8 0 0 1 13.292-6", motion: IconMotion(.rise, d: 0.05, a: 1, ox: 8.646, oy: 17)),
        .circle(10, 8, 5, motion: IconMotion(.float, a: 1.5, ox: 10, oy: 8)),
        .path("m16 19 2 2 4-4", motion: IconMotion(.draw, d: 0.15, ox: 19, oy: 19)),
    ], solid: [
        .path("M2 21a8 8 0 0 1 13.292-6", motion: IconMotion(.rise, d: 0.05, a: 1, ox: 8.646, oy: 17), fill: false),
        .circle(10, 8, 5, motion: IconMotion(.float, a: 1.5, ox: 10, oy: 8)),
        .path("m16 19 2 2 4-4", motion: IconMotion(.draw, d: 0.15, ox: 19, oy: 19), fill: false),
    ])

    public static let x = PulsoIcon("X", "x", nodes: [
        .path("M18 6 6 18", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("m6 6 12 12", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
    ], solid: [
        .path("M6.707 5.293l5.293 5.292l5.293 -5.292a1 1 0 0 1 1.414 1.414l-5.292 5.293l5.292 5.293a1 1 0 0 1 -1.414 1.414l-5.293 -5.292l-5.293 5.292a1 1 0 1 1 -1.414 -1.414l5.292 -5.293l-5.292 -5.293a1 1 0 0 1 1.414 -1.414", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), stroke: false),
    ])

+    public static let sun = PulsoIcon("Sun", "sun", nodes: [
        .circle(12, 12, 4, motion: IconMotion(.pulse, a: 0.1, ox: 12, oy: 12)),
        .path("M12 2v2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("M12 20v2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("m4.93 4.93 1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("m17.66 17.66 1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("M2 12h2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("M20 12h2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("m6.34 17.66-1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
        .path("m19.07 4.93-1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12)),
    ], solid: [
        .circle(12, 12, 4, motion: IconMotion(.pulse, a: 0.1, ox: 12, oy: 12)),
        .path("M12 2v2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("M12 20v2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("m4.93 4.93 1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("m17.66 17.66 1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("M2 12h2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("M20 12h2", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("m6.34 17.66-1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
        .path("m19.07 4.93-1.41 1.41", motion: IconMotion(.spin, a: 90, ox: 12, oy: 12), fill: false),
    ])

    public static let moon = PulsoIcon("Moon", "moon", nodes: [
        .path("M20.985 12.486a9 9 0 1 1-9.473-9.472c.405-.022.617.46.402.803a6 6 0 0 0 8.268 8.268c.344-.215.825-.004.803.401", motion: IconMotion(.swing, a: 20, ox: 12, oy: 12)),
    ], solid: [
        .path("M12 1.992a10 10 0 1 0 9.236 13.838c.341 -.82 -.476 -1.644 -1.298 -1.31a6.5 6.5 0 0 1 -6.864 -10.787l.077 -.08c.551 -.63 .113 -1.653 -.758 -1.653h-.266l-.068 -.006l-.06 -.002z", motion: IconMotion(.swing, a: 20, ox: 12, oy: 12), stroke: false),
    ])

    public static let listFilter = PulsoIcon("ListFilter", "list-filter", nodes: [
        .path("M2 5h20", motion: IconMotion(.growX, ox: 12, oy: 5)),
        .path("M6 12h12", motion: IconMotion(.growX, d: 0.08, ox: 12, oy: 12)),
        .path("M9 19h6", motion: IconMotion(.growX, d: 0.16, ox: 12, oy: 19)),
    ], solid: [
        .path("M2 5h20", motion: IconMotion(.growX, ox: 12, oy: 5), fill: false),
        .path("M6 12h12", motion: IconMotion(.growX, d: 0.08, ox: 12, oy: 12), fill: false),
        .path("M9 19h6", motion: IconMotion(.growX, d: 0.16, ox: 12, oy: 19), fill: false),
    ])

    public static let shoppingBag = PulsoIcon("ShoppingBag", "shopping-bag", nodes: [
        .path("M16 10a4 4 0 0 1-8 0", motion: IconMotion(.redraw, d: 0.1, ox: 12, oy: 12)),
        .path("M3.103 6.034h17.794", motion: IconMotion(.swing, a: 8, ox: 12, oy: 2)),
        .path("M3.4 5.467a2 2 0 0 0-.4 1.2V20a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6.667a2 2 0 0 0-.4-1.2l-2-2.667A2 2 0 0 0 17 2H7a2 2 0 0 0-1.6.8z", motion: IconMotion(.swing, a: 8, ox: 12, oy: 2)),
    ], solid: [
        .path("M16 10a4 4 0 0 1-8 0", motion: IconMotion(.redraw, d: 0.1, ox: 12, oy: 12), role: .cut),
        .path("M3.103 6.034h17.794", motion: IconMotion(.swing, a: 8, ox: 12, oy: 2), role: .line),
        .path("M3.4 5.467a2 2 0 0 0-.4 1.2V20a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6.667a2 2 0 0 0-.4-1.2l-2-2.667A2 2 0 0 0 17 2H7a2 2 0 0 0-1.6.8z", motion: IconMotion(.swing, a: 8, ox: 12, oy: 2)),
    ])

    public static let iconNames: [String] = [
        "arrow-up-down",
        "banknote",
        "calendar",
        "chart-bar",
        "check",
        "chevron-down",
        "chevron-right",
        "circle-check-big",
        "circle-dollar-sign",
        "circle-ellipsis",
        "circle-equal",
        "circle-user-round",
        "clock",
        "credit-card",
        "download",
        "heart",
        "image",
        "info",
        "library-big",
        "list",
        "package",
        "pencil",
        "plus",
        "refresh-cw",
        "ruler",
        "search",
        "share-2",
        "shopping-cart",
        "sparkles",
        "store",
        "tag",
        "trash",
        "undo-2",
        "upload",
        "user-round-check",
        "x",
        "sun",
        "moon",
        "list-filter",
        "shopping-bag",
    ]

    public static func byKey(_ key: String) -> PulsoIcon? {
        switch key {
        case "arrow-up-down": .arrowUpDown
        case "banknote": .banknote
        case "calendar": .calendar
        case "chart-bar": .chartBar
        case "check": .check
        case "chevron-down": .chevronDown
        case "chevron-right": .chevronRight
        case "circle-check-big": .circleCheckBig
        case "circle-dollar-sign": .circleDollarSign
        case "circle-ellipsis": .circleEllipsis
        case "circle-equal": .circleEqual
        case "circle-user-round": .circleUserRound
        case "clock": .clock
        case "credit-card": .creditCard
        case "download": .download
        case "heart": .heart
        case "image": .image
        case "info": .info
        case "library-big": .libraryBig
        case "list": .list
        case "package": .package
        case "pencil": .pencil
        case "plus": .plus
        case "refresh-cw": .refreshCw
        case "ruler": .ruler
        case "search": .search
        case "share-2": .share2
        case "shopping-cart": .shoppingCart
        case "sparkles": .sparkles
        case "store": .store
        case "tag": .tag
        case "trash": .trash
        case "undo-2": .undo2
        case "upload": .upload
        case "user-round-check": .userRoundCheck
        case "x": .x
        case "sun": .sun
        case "moon": .moon
        case "list-filter": .listFilter
        case "shopping-bag": .shoppingBag
        default: nil
        }
    }
}
