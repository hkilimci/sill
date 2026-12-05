import CoreGraphics

/// The phone's base keys and Arrow Keys preference, and the sizing of the shared scrolling key strip.
/// The preference adds four arrows after shift. Editing shortcuts follow the base keys and any arrows.
enum PhoneKeyRow {
    /// Arrow Keys, this device's switch (Settings › This iPhone › Keys): off unless turned on, read by the
    /// key row and the Settings panel. The device's own preference, never sent.
    static let arrowKeysKey = "Sill.arrowKeys"
    static let arrowKeysDefault = false

    /// The six base caps, escape through shift.
    static let named = 6
    /// The arrows the switch adds after them.
    static let arrows = 4
    /// Where the arrows start among the caps: the left arrow, right after shift.
    static var firstArrow: Int { named }

    /// The number of caps before the editing shortcuts in a phone's key row.
    static func capCount(arrowKeys: Bool) -> Int { arrowKeys ? named + arrows : named }

    /// Whether Settings offers Arrow Keys: where the stream screen draws a phone's arrangement upright (an
    /// iPhone, the iPhone Duo's cover among them: DuoLayout.phoneArrangement), never on an iPad.
    static func offered(phoneArrangement: Bool) -> Bool { phoneArrangement }

    /// The square shortcut buttons, with 44 pt from one center to the next.
    static let capSide: CGFloat = 40
    /// Between two caps.
    static let capGap: CGFloat = 4

    /// The row that scrolls: `count` caps, `gap` apart, in a row `rowWidth` wide.
    struct Strip: Equatable {
        let rowWidth: CGFloat
        let gap: CGFloat
        let count: Int

        static func contentWidth(count: Int, gap: CGFloat) -> CGFloat {
            CGFloat(count) * PhoneKeyRow.capSide + CGFloat(max(0, count - 1)) * gap
        }

        /// The caps and the gaps between them, end to end.
        var content: CGFloat { Self.contentWidth(count: count, gap: gap) }
        /// How far the row scrolls from its start (0): to its end, the last cap's trailing edge at the row's.
        var maxScroll: CGFloat { max(0, content - rowWidth) }

        /// The fade takes up part of a cap when more keys are outside the viewport.
        var fadeWidth: CGFloat { 0.4 * PhoneKeyRow.capSide + gap }
        /// That as a share of the row, at most half: the fade's stops.
        var fadeShare: CGFloat { rowWidth > 0 ? min(0.5, fadeWidth / rowWidth) : 0 }
        /// Caps past the leading edge, so it fades: the row scrolled from its start (by over half a point).
        func fadesLeading(scrolled: CGFloat) -> Bool { scrolled > 0.5 }
        /// Caps past the trailing edge, so it fades: the row short of its end (by over half a point).
        func fadesTrailing(scrolled: CGFloat) -> Bool { scrolled < maxScroll - 0.5 }
        /// At the row's end, the last cap is in view.
        func atEnd(scrolled: CGFloat) -> Bool { !fadesTrailing(scrolled: scrolled) }
    }

    /// The VoiceOver jump between the base keys and the first arrow.
    static func voiceOverFocus(atEnd: Bool) -> Int { atEnd ? 0 : firstArrow }

    /// The words: Settings › This iPhone › Keys, and VoiceOver's action on the row's caps.
    enum Copy {
        /// The group's heading in Settings, under This iPhone: the key row's switches.
        static let group = "Keys"
        static let title = "Arrow Keys"
        /// Under the switch.
        static let footnote = "Adds ← ↓ ↑ → after shift in the key row. Swipe the row to reach them."
        /// VoiceOver's action on every cap of the row that scrolls (#293's): to the arrows, or back from them
        /// at the row's end.
        static let showArrows = "Show the arrow keys"
        static let showModifiers = "Show the modifier keys"
        static func scrollAction(atEnd: Bool) -> String { atEnd ? showModifiers : showArrows }
    }
}
