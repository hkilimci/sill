// PhoneKeyRow (iOSClient/PhoneKeyRow.swift): the key row of a phone held upright and its switch, Arrow Keys
// (issue #287, PR #315 by oyyblin; the review's brief in keys.md, "#315 and #293"). Compiled with
// PhonePortraitLayout (iOSClient/PhonePortraitLayout.swift), whose row 3 the caps are laid across, with
// swiftc (run.sh).
//
// Checks the row's switches, Arrow Keys and Function Keys, this device's share switches in it (Mic, Camera, Flip), and the
// geometry and accessibility of its square scrolling caps.
import CoreGraphics
import Foundation

var fails = 0, passes = 0
func check(_ what: String, _ ok: Bool) {
    if ok { passes += 1; print("ok   \(what)") } else { fails += 1; print("FAIL \(what)") }
}
func eq<T: Equatable>(_ a: T, _ b: T, _ what: String) { check("\(what): \(a)" + (a == b ? "" : " (want \(b))"), a == b) }
func near(_ a: CGFloat, _ b: CGFloat, _ what: String, within: CGFloat = 1e-9) {
    check("\(what): \(String(format: "%.4f", Double(a)))" + (abs(a - b) <= within ? "" : " (want \(String(format: "%.4f", Double(b))))"),
          abs(a - b) <= within)
}

typealias R = PhoneKeyRow
typealias Strip = PhoneKeyRow.Strip

struct Rng {
    var s: UInt64
    mutating func next() -> UInt64 {
        s &+= 0x9E37_79B9_7F4A_7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> CGFloat { CGFloat(Double(next() >> 11) / Double(1 << 53)) }
    mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
}

// MARK: K1 the switch

eq(R.arrowKeysKey, "Sill.arrowKeys", "K1 the switch's key, this device's own (-Sill.arrowKeys 1 for one run)")
eq(R.arrowKeysDefault, false, "K1 Arrow Keys is off unless turned on")
eq(R.offered(phoneArrangement: true), true, "K1 offered on an iPhone (the phone's arrangement upright, the Duo's cover too)")
eq(R.offered(phoneArrangement: false), false, "K1 never offered on an iPad, whose key rows have the arrows")

eq(R.functionKeysKey, "Sill.functionKeys", "K1 Function Keys' key, this device's own")
eq(R.functionKeysDefault, false, "K1 Function Keys is off unless turned on")

// MARK: K2 the caps

eq(R.named, PhonePortraitLayout.capCount, "K2 the caps that name a key are PhonePortraitLayout's six")
eq(R.named, 6, "K2 esc, tab, ctrl, opt, cmd and shift")
eq(R.arrows, 4, "K2 ← ↓ ↑ →")
eq(R.capCount(arrowKeys: false), 6, "K2 off: the six, as the row was")
eq(R.capCount(arrowKeys: true), 10, "K2 on: the six and the four arrows")
eq(R.capCount(arrowKeys: R.arrowKeysDefault), PhonePortraitLayout.capCount, "K2 by default the row PhonePortraitLayout lays out")
eq(R.firstArrow(), 6, "K2 the arrows start right after shift (the seventh cap)")
eq(R.functions, 12, "K2 F1 to F12")
eq(R.toggles(microphone: false, camera: false), [], "K2 no share switch while the Mac takes neither")
eq(R.toggles(microphone: true, camera: false), [.microphone], "K2 Mic alone")
eq(R.toggles(microphone: false, camera: true), [.camera, .flip], "K2 Camera, with Flip beside it")
eq(R.toggles(microphone: true, camera: true), [.microphone, .camera, .flip], "K2 Mic, Camera, Flip")
eq(R.capCount(toggles: 3, arrowKeys: true), 13, "K2 the share switches stand between shift and the arrows")
eq(R.capCount(toggles: 3, arrowKeys: false), 9, "K2 and before the editing shortcuts without the arrows")
eq(R.firstArrow(toggles: 3), 9, "K2 the arrows start after the share switches")
eq(R.live(.flip, sharing: false), false, "K2 Flip waits for Share Camera")
eq(R.live(.flip, sharing: true), true, "K2 Flip is live while the camera is shared")
check("K2 Mic and Camera are always live", [R.Toggle.microphone, .camera].allSatisfy { R.live($0, sharing: false) && R.live($0, sharing: true) })

// MARK: K3–K4 square caps and scrolling

eq(R.capSide, 40, "each square shortcut is 40 points")
let gap = R.capGap
eq(R.capSide + gap, 44, "the distance between two adjacent shortcut centers")
let landscapeCount = R.capCount(arrowKeys: false) + 5
let layoutWide = Strip(rowWidth: 640 - R.capSide - gap, gap: gap, count: landscapeCount)
let layoutNarrow = Strip(rowWidth: 400 - R.capSide - gap, gap: gap, count: landscapeCount)
check("landscape leaves room for the pinned keyboard and shows all editing keys when they fit",
      layoutWide.content == 480 && layoutWide.maxScroll == 0)
check("landscape scrolls to the last editing shortcut without resizing the caps",
      layoutNarrow.content == layoutWide.content && layoutNarrow.maxScroll == 124)
let zeroGaps = Strip(rowWidth: 128, gap: 0, count: 4)
eq(zeroGaps.content, 160, "four squares with no gaps take exactly four times their side")
eq(zeroGaps.maxScroll, 32, "the final square can scroll fully into view")
let oneCap = Strip(rowWidth: 40, gap: gap, count: 1)
check("one square fits exactly with no extra gap", oneCap.content == 40 && oneCap.atEnd(scrolled: 0))
let empty = Strip(rowWidth: 100, gap: gap, count: 0)
check("an empty strip adds no width or scroll range", empty.content == 0 && empty.maxScroll == 0)
for width: CGFloat in [320, 375, 402, 440] {
    let layout = PhonePortraitLayout(size: CGSize(width: width, height: 750))
    let row = layout.keys.width - R.capSide - gap
    let strip = Strip(rowWidth: row, gap: gap, count: landscapeCount)
    check("at \(width) pt the keyboard remains outside the strip and all shortcuts can be reached",
          strip.maxScroll > 0 && strip.content - strip.maxScroll == row)
}

// MARK: K5 the fades

for width: CGFloat in [320, 402, 440] {
    let row = width - 2 * PhonePortraitLayout.side - R.capSide - gap
    let s = Strip(rowWidth: row, gap: gap, count: 10)
    let at = "\(Int(width)) pt"
    near(s.fadeWidth, 0.4 * R.capSide + gap, "K5 \(at): the fade covers part of a square and its gap")
    near(s.fadeShare, s.fadeWidth / row, "K5 \(at): its share of the row")
    check("K5 \(at): the fade is a short edge (\(s.fadeShare) of the row)", s.fadeShare > 0 && s.fadeShare < 0.25)
    eq(s.fadesLeading(scrolled: 0), false, "K5 \(at): at rest the leading edge is clear")
    eq(s.fadesTrailing(scrolled: 0), true, "K5 \(at): at rest the trailing edge fades (the left arrow, or shift, past it)")
    eq(s.atEnd(scrolled: 0), false, "K5 \(at): at rest, not at the end")
    eq(s.fadesLeading(scrolled: s.maxScroll), true, "K5 \(at): at the end the leading edge fades")
    eq(s.fadesTrailing(scrolled: s.maxScroll), false, "K5 \(at): at the end the trailing edge is clear")
    eq(s.atEnd(scrolled: s.maxScroll), true, "K5 \(at): at the end")
    let middle = s.maxScroll / 2
    eq(s.fadesLeading(scrolled: middle) && s.fadesTrailing(scrolled: middle), true, "K5 \(at): between, both edges fade")
    eq(s.atEnd(scrolled: middle), false, "K5 \(at): between, not at the end")
    eq(s.fadesLeading(scrolled: 0.5), false, "K5 \(at): half a point scrolled still counts as at rest")
    eq(s.fadesLeading(scrolled: 1), true, "K5 \(at): a point scrolled fades the leading edge")
    eq(s.fadesTrailing(scrolled: s.maxScroll - 0.5), false, "K5 \(at): half a point short of the end counts as the end")
    eq(s.fadesTrailing(scrolled: s.maxScroll - 1), true, "K5 \(at): a point short of the end still fades the trailing edge")
    eq(s.atEnd(scrolled: s.maxScroll - 0.5), true, "K5 \(at): half a point short of the end is the end")
    eq(s.atEnd(scrolled: s.maxScroll - 1), false, "K5 \(at): a point short of the end is not")
    eq(s.atEnd(scrolled: s.maxScroll + 3), true, "K5 \(at): past the end (a bounce) is the end")
}

// MARK: K6 VoiceOver's action

eq(R.Copy.scrollAction(atEnd: false), "Show the arrow keys", "K6 short of the end, every cap's action brings the arrows")
eq(R.Copy.scrollAction(atEnd: true), "Show the modifier keys", "K6 at the end, it takes the row back")
eq(R.Copy.showArrows, "Show the arrow keys", "K6 #293's words")
eq(R.Copy.showModifiers, "Show the modifier keys", "K6 #293's words")
eq(R.voiceOverFocus(atEnd: false, arrows: 6), 6, "K6 after bringing the arrows, VoiceOver is on the left arrow")
eq(R.voiceOverFocus(atEnd: false, arrows: 9), 9, "K6 with the share switches in the row too")
eq(R.Copy.showFunctions, "Show the function keys", "K6 and to F1, with Function Keys on")
eq(R.voiceOverFocus(atEnd: true, arrows: 9), 0, "K6 after taking the row back, VoiceOver is on esc")
// MARK: K7 the words

eq(R.Copy.group, "Keys", "K7 the group's heading")
eq(R.Copy.title, "Arrow Keys", "K7 the switch")
eq(R.Copy.footnote, "Adds ← ↓ ↑ → after shift in the key row. Swipe the row to reach them.", "K7 the words under it")

eq(R.Toggle.allCases.map(R.Copy.word), ["Mic", "Camera", "Flip"], "K7 the share switches' short names")
eq(R.Copy.flipWaits, "Turn on Share Camera to switch cameras.", "K7 VoiceOver's hint on Flip while it waits")

// MARK: K8 random rows, and the degenerate ones

var rng = Rng(s: 315)
var k8: [String: Int] = [:]
var k8First: [String: String] = [:]
func violated(_ what: String, _ detail: String) {
    k8[what, default: 0] += 1
    if k8First[what] == nil { k8First[what] = detail }
}
var scrolledCount = 0, endCount = 0, restCount = 0
for _ in 0..<20_000 {
    let row = 80 + rng.unit() * 520
    let g = rng.unit() * 16
    let count = 7 + rng.below(8)
    let s = Strip(rowWidth: row, gap: g, count: count)
    let detail = "row \(row), gap \(g), \(count) caps"
    if abs(s.content - (CGFloat(count) * R.capSide + CGFloat(count - 1) * g)) > 1e-6 { violated("the content", detail) }
    if abs(s.maxScroll - max(0, s.content - row)) > 1e-6 { violated("the scroll's end", detail) }
    if abs(s.fadeShare - min(0.5, (0.4 * R.capSide + g) / row)) > 1e-9 { violated("the fade's share", detail) }
    let at = (rng.unit() * 1.2 - 0.1) * (s.maxScroll + 4) - 2
    let where_ = detail + ", scrolled \(at) of \(s.maxScroll)"
    if s.fadesLeading(scrolled: at) != (at > 0.5) { violated("the leading fade not exactly while scrolled", where_) }
    if s.fadesTrailing(scrolled: at) != (at < s.maxScroll - 0.5) { violated("the trailing fade not exactly while short of the end", where_) }
    if s.atEnd(scrolled: at) == s.fadesTrailing(scrolled: at) { violated("the end not exactly where the trailing edge clears", where_) }
    if R.Copy.scrollAction(atEnd: s.atEnd(scrolled: at)) != (s.atEnd(scrolled: at) ? "Show the modifier keys" : "Show the arrow keys") {
        violated("VoiceOver's words", where_)
    }
    if s.maxScroll > 1 && at > 0.5 && at < s.maxScroll - 0.5 { scrolledCount += 1 }
    if s.atEnd(scrolled: at) { endCount += 1 }
    if !s.fadesLeading(scrolled: at) { restCount += 1 }
}
for (what, n) in k8.sorted(by: { $0.key < $1.key }) { check("K8 \(what): \(n) times; first: \(k8First[what] ?? "")", false) }
check("K8 20,000 random rows (\(scrolledCount) between the ends, \(endCount) at the end, \(restCount) at rest): K3–K6's invariants",
      k8.isEmpty && scrolledCount > 5_000 && endCount > 1_000 && restCount > 1_000)

let tooNarrow = Strip(rowWidth: 60, gap: 8, count: 10)
eq(tooNarrow.content, 472, "K8 a narrow row keeps the square caps at their full size")
let none = Strip(rowWidth: 0, gap: 8, count: 10)
eq(none.maxScroll, none.content, "K8 a row without a width has its full content past the viewport")
eq(none.fadeShare, 0, "K8 a row of no width: no fade")
let tiny = Strip(rowWidth: 20, gap: 8, count: 10)
near(tiny.fadeShare, 0.5, "K8 a fade wider than half a tiny row stops at half")

print("\(passes) passed, \(fails) failed")
exit(fails == 0 ? 0 : 1)
