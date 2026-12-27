"""Mutants of PhoneKeyRow.swift (iOSClient, issue #287, PR #315): each changes it in one place and must make
the check (main.swift, compiled with PhonePortraitLayout.swift as it is) fail. usage: mutants.py"""
import os, subprocess, sys
SP = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(SP, "..", "..", ".."))   # the repository
OUT = os.path.join(ROOT, ".build", "checks", "phone-key-row")
os.makedirs(OUT, exist_ok=True)
SRC = os.path.join(ROOT, "iOSClient/PhoneKeyRow.swift")
LAYOUT = os.path.join(ROOT, "iOSClient/PhonePortraitLayout.swift")
orig = open(SRC).read()
CONTENT = "CGFloat(count) * PhoneKeyRow.capSide + CGFloat(max(0, count - 1)) * gap"
MUTANTS = [
    # K1 the switch.
    ("M1 Arrow Keys on by default", "static let arrowKeysDefault = false", "static let arrowKeysDefault = true"),
    ("M2 the switch under another key", "static let arrowKeysKey = \"Sill.arrowKeys\"", "static let arrowKeysKey = \"Sill.arrowKey\""),
    ("M3 offered on an iPad", "static func offered(phoneArrangement: Bool) -> Bool { phoneArrangement }",
        "static func offered(phoneArrangement: Bool) -> Bool { true }"),
    # K2 the caps.
    ("M4 five caps that name a key", "static let named = 6", "static let named = 5"),
    ("M5 two arrows", "static let arrows = 4", "static let arrows = 2"),
    ("M6 the arrows whatever the switch", "static func capCount(toggles: Int = 0, arrowKeys: Bool) -> Int { named + toggles + (arrowKeys ? arrows : 0) }",
        "static func capCount(toggles: Int = 0, arrowKeys: Bool) -> Int { named + toggles + arrows }"),
    ("M7 the arrows only with the switch off", "static func capCount(toggles: Int = 0, arrowKeys: Bool) -> Int { named + toggles + (arrowKeys ? arrows : 0) }",
        "static func capCount(toggles: Int = 0, arrowKeys: Bool) -> Int { named + toggles + (arrowKeys ? 0 : arrows) }"),
    ("M9 the arrows start at shift", "static func firstArrow(toggles: Int = 0) -> Int { named + toggles }",
        "static func firstArrow(toggles: Int = 0) -> Int { named - 1 + toggles }"),
    ("M40 the arrows before the share switches", "static func firstArrow(toggles: Int = 0) -> Int { named + toggles }",
        "static func firstArrow(toggles: Int = 0) -> Int { named }"),
    ("M41 Camera without Flip", "(camera ? [.camera, .flip] : [])", "(camera ? [.camera] : [])"),
    ("M42 Mic whatever the Mac takes", "(microphone ? [.microphone] : [])", "[.microphone]"),
    ("M43 Flip live while Share Camera is off", "toggle != .flip || sharing", "true"),
    ("M44 Mic and Camera wait for Share Camera", "toggle != .flip || sharing", "sharing"),
    ("M45 Function Keys on by default", "static let functionKeysDefault = false", "static let functionKeysDefault = true"),
    # K3–K4 the square keys and scrolling.
    ("M10 keys down to 32 pt", "static let capSide: CGFloat = 40", "static let capSide: CGFloat = 32"),
    ("M19 the content without its gaps", CONTENT, "CGFloat(count) * PhoneKeyRow.capSide"),
    ("M20 a gap too many in the content", CONTENT, "CGFloat(count) * PhoneKeyRow.capSide + CGFloat(count) * gap"),
    ("M21 it scrolls a cap past its end", "var maxScroll: CGFloat { max(0, content - rowWidth) }",
        "var maxScroll: CGFloat { max(0, content - rowWidth + PhoneKeyRow.capSide) }"),
    # K5 the fades.
    ("M23 the fade without the gap", "var fadeWidth: CGFloat { 0.4 * PhoneKeyRow.capSide + gap }",
        "var fadeWidth: CGFloat { 0.4 * PhoneKeyRow.capSide }"),
    ("M24 the fade past half the row", "rowWidth > 0 ? min(0.5, fadeWidth / rowWidth) : 0", "rowWidth > 0 ? fadeWidth / rowWidth : 0"),
    ("M25 a fade on a row of no width", "rowWidth > 0 ? min(0.5, fadeWidth / rowWidth) : 0", "min(0.5, fadeWidth / rowWidth)"),
    ("M26 the leading edge fades at rest", "func fadesLeading(scrolled: CGFloat) -> Bool { scrolled > 0.5 }",
        "func fadesLeading(scrolled: CGFloat) -> Bool { scrolled >= 0 }"),
    ("M27 the leading edge fades late", "func fadesLeading(scrolled: CGFloat) -> Bool { scrolled > 0.5 }",
        "func fadesLeading(scrolled: CGFloat) -> Bool { scrolled > 1.5 }"),
    ("M28 the trailing edge fades at the end", "func fadesTrailing(scrolled: CGFloat) -> Bool { scrolled < maxScroll - 0.5 }",
        "func fadesTrailing(scrolled: CGFloat) -> Bool { scrolled <= maxScroll }"),
    ("M29 the trailing edge never fades", "func fadesTrailing(scrolled: CGFloat) -> Bool { scrolled < maxScroll - 0.5 }",
        "func fadesTrailing(scrolled: CGFloat) -> Bool { scrolled < 0 }"),
    ("M30 the end where the trailing edge fades", "func atEnd(scrolled: CGFloat) -> Bool { !fadesTrailing(scrolled: scrolled) }",
        "func atEnd(scrolled: CGFloat) -> Bool { fadesTrailing(scrolled: scrolled) }"),
    ("M31 the end once scrolled at all", "func atEnd(scrolled: CGFloat) -> Bool { !fadesTrailing(scrolled: scrolled) }",
        "func atEnd(scrolled: CGFloat) -> Bool { fadesLeading(scrolled: scrolled) }"),
    # K6 VoiceOver.
    ("M32 back to tab", "static func voiceOverFocus(atEnd: Bool, arrows: Int) -> Int { atEnd ? 0 : arrows }",
        "static func voiceOverFocus(atEnd: Bool, arrows: Int) -> Int { atEnd ? 1 : arrows }"),
    ("M33 on to the right arrow", "static func voiceOverFocus(atEnd: Bool, arrows: Int) -> Int { atEnd ? 0 : arrows }",
        "static func voiceOverFocus(atEnd: Bool, arrows: Int) -> Int { atEnd ? 0 : arrows + PhoneKeyRow.arrows - 1 }"),
    ("M34 the action's words swapped", "static func scrollAction(atEnd: Bool) -> String { atEnd ? showModifiers : showArrows }",
        "static func scrollAction(atEnd: Bool) -> String { atEnd ? showArrows : showModifiers }"),
    ("M35 the action's words changed", "static let showArrows = \"Show the arrow keys\"", "static let showArrows = \"Show arrows\""),
    # K7 the words.
    ("M36 the switch named otherwise", "static let title = \"Arrow Keys\"", "static let title = \"Arrows\""),
    ("M37 the group named otherwise", "static let group = \"Keys\"", "static let group = \"Key Row\""),
    ("M38 the footnote without the swipe", " Swipe the row to reach them.\"", "\""),
]
# The check must pass on the rule as it is first: a check that fails anyway catches every mutant for nothing.
base = os.path.join(OUT, "unmutated")
c = subprocess.run(["swiftc", "-O", SRC, LAYOUT, os.path.join(SP, "main.swift"), "-o", base], capture_output=True, text=True)
if c.returncode != 0 or subprocess.run([base], capture_output=True, text=True, timeout=600).returncode != 0:
    print("the check fails on the rule as it is: no mutant can be judged"); print(f"0 of {len(MUTANTS)} mutants caught"); sys.exit(1)
caught = 0
for name, old, new in MUTANTS:
    if orig.count(old) != 1:
        print(f"{name}: NOT APPLIED (pattern found {orig.count(old)} times)"); continue
    src = os.path.join(OUT, "PhoneKeyRow.swift")
    open(src, "w").write(orig.replace(old, new, 1))
    exe = os.path.join(OUT, "mutant")
    if os.path.exists(exe): os.remove(exe)
    c = subprocess.run(["swiftc", "-O", src, LAYOUT, os.path.join(SP, "main.swift"), "-o", exe], capture_output=True, text=True)
    if c.returncode != 0:
        print(f"{name}: did not compile: {c.stderr.strip().splitlines()[0] if c.stderr.strip() else ''}"); continue
    r = subprocess.run([exe], capture_output=True, text=True, timeout=600)
    failed = [l for l in r.stdout.splitlines() if l.startswith("FAIL")]
    if r.returncode != 0:
        caught += 1
        print(f"{name}: caught ({len(failed)} FAIL lines; first: {failed[0][:160] if failed else ''})")
    else:
        print(f"{name}: SURVIVED")
print(f"{caught} of {len(MUTANTS)} mutants caught")
sys.exit(0 if caught == len(MUTANTS) else 1)
