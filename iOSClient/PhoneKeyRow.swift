import CoreGraphics

/// What the shared scrolling key strip holds, and its sizing. One order on every screen: escape through shift, this
/// device's share switches while the Mac takes them (Mic, Camera and Flip, right after shift), the arrows (on a phone
/// only with Arrow Keys on), the editing shortcuts, and with Function Keys on F1 to F12, last, so that no switch
/// moves Copy and Paste far from the arrows. The caps are equal squares and the strip scrolls; a rule stands between groups.
enum PhoneKeyRow {
    /// Arrow Keys, this device's switch (Settings › Keyboard and Dictation › Keys): off unless turned on, read by the
    /// key row and the Settings panel. The device's own preference, never sent.
    static let arrowKeysKey = "Sill.arrowKeys"
    static let arrowKeysDefault = false
    /// Function Keys, this device's switch in the same place: off unless turned on, for the phone's row and the halves'.
    static let functionKeysKey = "Sill.functionKeys"
    static let functionKeysDefault = false

    /// The six base caps, escape through shift.
    static let named = 6
    /// The arrows the switch adds after them.
    static let arrows = 4
    /// F1 to F12, which Function Keys adds at the strip's end.
    static let functions = 12

    /// This device's share switches as caps of the row, Share Microphone and Share Camera, and which camera it shares.
    enum Toggle: Hashable, CaseIterable { case microphone, camera, flip }

    /// The toggles in the row, in their order: Mic and Camera each while this Mac takes it from this device; Flip beside Camera.
    static func toggles(microphone: Bool, camera: Bool) -> [Toggle] {
        (microphone ? [.microphone] : []) + (camera ? [.camera, .flip] : [])
    }

    /// Whether a tap on `toggle` does something now: Flip only while this device shares its camera (`sharing`: Share Camera is on
    /// for this Mac); else its cap is grey, and VoiceOver says why (`Copy.flipWaits`).
    static func live(_ toggle: Toggle, sharing: Bool) -> Bool { toggle != .flip || sharing }

    /// Where the arrows start among the caps: the left arrow, right after shift and the share switches' caps.
    static func firstArrow(toggles: Int = 0) -> Int { named + toggles }

    /// The number of caps before the editing shortcuts in the key row.
    static func capCount(toggles: Int = 0, arrowKeys: Bool) -> Int { named + toggles + (arrowKeys ? arrows : 0) }

    /// Whether Settings offers Arrow Keys: where the stream screen draws a phone's arrangement upright (an
    /// iPhone, the iPhone Duo's cover among them: DuoLayout.phoneArrangement), never on an iPad. Function Keys is offered
    /// everywhere: every device has a key row upright.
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

    /// The VoiceOver jump between the base keys and the first arrow, the cap at `arrows`.
    static func voiceOverFocus(atEnd: Bool, arrows: Int) -> Int { atEnd ? 0 : arrows }

    /// The words: Settings › Keyboard and Dictation › Keys, and VoiceOver's action on the row's caps.
    enum Copy {
        /// The group's heading in Settings: the key row's switches.
        static let group = "Keys"
        static let title = "Arrow Keys"
        /// Under the switch.
        static let footnote = "Adds ← ↓ ↑ → after shift in the key row. Swipe the row to reach them."
        /// VoiceOver's action on every cap of the row that scrolls (#293's): to the arrows, or back from them
        /// at the row's end.
        static let showArrows = "Show the arrow keys"
        static let showModifiers = "Show the modifier keys"
        static func scrollAction(atEnd: Bool) -> String { atEnd ? showModifiers : showArrows }
        /// To F1, on every cap while Function Keys is on.
        static let showFunctions = "Show the function keys"
        /// A toggle's short name, in the Large Content Viewer and for Voice Control. VoiceOver says the switch's own name
        /// (Share Microphone, Share Camera), and Flip's camera to come (CameraPolicy.Copy.flip).
        static func word(_ toggle: Toggle) -> String {
            switch toggle {
            case .microphone: return "Mic"
            case .camera: return "Camera"
            case .flip: return "Flip"
            }
        }
        /// VoiceOver's hint on Flip while it is grey, after iOS's own "dimmed".
        static let flipWaits = "Turn on Share Camera to switch cameras."
    }
}
