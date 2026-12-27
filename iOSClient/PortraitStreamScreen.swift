import SwiftUI
import StreamProtocol

// MARK: - Screen

/// Everything the portrait layouts size: the halves at the inner display's size (`.regular`) and at
/// the outer display's (`.compact`), which an iPad window narrower than 600 pt keeps, and a phone
/// held upright (`.phone`), whose rects come from `PhonePortraitLayout`.
///
/// The compact halves are the same screen as the inner display's, not a different one: same 50/50
/// split, same three rows in the same order. They are only 500 pt wide, so the numbers shrink — but
/// nothing shrinks below a 44 pt touch target, which is what forces the one real change: twelve caps
/// do not fit across 472 pt at 44 pt each, so the key row folds into two rows of six.
struct PortraitMetrics {
    let padTop: CGFloat
    let padSide: CGFloat
    let padBottom: CGFloat
    let rowGap: CGFloat

    let barHeight: CGFloat
    let buttonWidth: CGFloat
    let buttonHeight: CGFloat
    let buttonRadius: CGFloat
    let buttonIcon: CGFloat
    let buttonSpacing: CGFloat

    let thumbWidth: CGFloat
    let thumbHeight: CGFloat
    let thumbRadius: CGFloat
    let thumbSpacing: CGFloat
    let thumbPad: CGFloat
    let thumbFade: Double
    let badge: CGFloat

    let capHeight: CGFloat
    let keyGap: CGFloat
    let keyRowGap: CGFloat
    /// Whether the key row folds into two.
    let splitKeys: Bool
    /// The phone's arrangement (`PhonePortraitLayout`) rather than the halves.
    let phone: Bool
    #if DEBUG
    /// The Small Trackpad's mockups (SmallTrackpadMock): the caps in rows of this many; nil: one row, or `splitKeys`' two.
    var keyColumns: Int? = nil
    #endif

    var keyBlockHeight: CGFloat {
        #if DEBUG
        if let keyColumns { return CGFloat(12 / keyColumns) * (capHeight + keyRowGap) - keyRowGap }
        #endif
        return splitKeys ? capHeight * 2 + keyRowGap : capHeight
    }

    /// The Laptop board at the inner display's 710×1000.
    static let regular = PortraitMetrics(
        padTop: 12, padSide: 14, padBottom: 22, rowGap: 10,
        barHeight: 78, buttonWidth: 64, buttonHeight: 58, buttonRadius: 16,
        buttonIcon: 22, buttonSpacing: 3,
        thumbWidth: 92, thumbHeight: 58, thumbRadius: 9, thumbSpacing: 14, thumbPad: 10,
        thumbFade: 0.88, badge: 24,
        capHeight: PhoneKeyRow.capSide, keyGap: PhoneKeyRow.capGap, keyRowGap: 8, splitKeys: false, phone: false)

    /// The same thing on the outer display's 500×710: an iPad window narrower than 600 pt held
    /// upright (Slide Over, a narrow Split View), as before the phone's arrangement.
    static let compact = PortraitMetrics(
        padTop: 10, padSide: 14, padBottom: 16, rowGap: 10,
        barHeight: 62, buttonWidth: 56, buttonHeight: 50, buttonRadius: 14,
        buttonIcon: 20, buttonSpacing: 3,
        thumbWidth: 80, thumbHeight: 50, thumbRadius: 8, thumbSpacing: 12, thumbPad: 6,
        thumbFade: 0.88, badge: 22,
        capHeight: PhoneKeyRow.capSide, keyGap: PhoneKeyRow.capGap, keyRowGap: 8, splitKeys: true, phone: false)

    /// A phone held upright, and the Duo's outer display upright (500×710): the compact styles
    /// (radii, symbol and thumbnail sizes, the badge, the fade). The sizes that place things are
    /// `PhonePortraitLayout`'s, and a button's width is its share of the row at the screen's width.
    static let phone = PortraitMetrics(
        padTop: PhonePortraitLayout.underPicture, padSide: PhonePortraitLayout.side,
        padBottom: PhonePortraitLayout.bottom, rowGap: PhonePortraitLayout.rowGap,
        barHeight: PhonePortraitLayout.stripHeight, buttonWidth: 0,
        buttonHeight: PhonePortraitLayout.buttonHeight, buttonRadius: 14,
        buttonIcon: 20, buttonSpacing: 3,
        thumbWidth: 80, thumbHeight: 50, thumbRadius: 8, thumbSpacing: 12,
        thumbPad: (PhonePortraitLayout.stripHeight - 50) / 2,
        thumbFade: 0.88, badge: 22,
        // The slim bar (PhoneKeyRow.capSide), centred in the layout's 44 pt row, which stays as approved.
        capHeight: PhoneKeyRow.capSide, keyGap: PhoneKeyRow.capGap,
        keyRowGap: PhonePortraitLayout.gap, splitKeys: false, phone: true)

    /// Row 1's symbols sit in a box this tall on the phone, so their labels share one line whatever
    /// each symbol's height (the keyboard's is 15 pt, the gear's 21), as a tab bar's do; Aa's text
    /// gets the same box (`TextScaleControl.iconBox`).
    static let phoneIconBox: CGFloat = 24

    /// The same for the bar of whichever arrangement this is (BarMetrics.iconBox for the halves').
    var iconBox: CGFloat { phone ? Self.phoneIconBox : BarMetrics.iconBox(symbol: buttonIcon) }

    /// These metrics with the laptop pose's key row alone above the software keyboard (#215): its caps
    /// `caps` tall, the row's gaps between them, in one row.
    func keyboardRow(caps: CGFloat) -> PortraitMetrics {
        PortraitMetrics(padTop: padTop, padSide: padSide, padBottom: padBottom, rowGap: rowGap,
                        barHeight: barHeight, buttonWidth: buttonWidth, buttonHeight: buttonHeight,
                        buttonRadius: buttonRadius, buttonIcon: buttonIcon, buttonSpacing: buttonSpacing,
                        thumbWidth: thumbWidth, thumbHeight: thumbHeight, thumbRadius: thumbRadius,
                        thumbSpacing: thumbSpacing, thumbPad: thumbPad, thumbFade: thumbFade, badge: badge,
                        capHeight: caps, keyGap: PhoneKeyRow.capGap, keyRowGap: keyRowGap, splitKeys: false,
                        phone: false)
    }
}

/// Portrait, in two arrangements. The halves (the inner display's, and an iPad window's) are the
/// "Laptop mode, half folded" board: the upper half is the streamed window on its own, touched
/// directly like in landscape; the lower half is the machine you drive it with (window bar, key
/// row, trackpad), the way a folded laptop's bottom half carries them. A phone's (Noah, 2026-09-27)
/// puts the picture in a fixed 16:10 pane at the top and gives the rest to the controls: row 1
/// (Apps, Aa, Keyboard, Desktop, Settings), the thumbnails, six keys and a taller trackpad
/// (`PhonePortraitLayout`). With Larger Picture (the Settings panel's This iPhone; issue #58) the
/// phone's thumbnails go and the picture grows down to the software keyboard while a window
/// streams; the Desktop keeps the usual arrangement (`largerKeyboard`; docs/larger-picture-plan.md).
/// The picture pane, the key row, the trackpad and the drawer are the same views in both; each
/// arrangement places them. Settings is a whole-screen pane over either (StreamScreen's).
struct PortraitStreamScreen: View {
    static let trackpadKey = "Sill.portraitTrackpad"

    @ObservedObject var client: StreamClient
    var metrics: PortraitMetrics = .regular
    @Binding var drawerOpen: Bool
    /// AppDrawer's `searchPending`: StreamScreen's, set as the drawer opens.
    @Binding var drawerSearchPending: Bool
    @Binding var keyboardShown: Bool
    @Binding var textScale: Double?
    @Binding var scaleOpen: Bool
    @Binding var windowMenu: UInt32?
    @Binding var latched: KeyModifiers
    /// The part of `latched` a use does not spend: a modifier locked by a long press on its cap (ModifierLock).
    @Binding var locked: KeyModifiers
    let overlay: InputOverlayProxy
    /// Settings, the whole-screen pane `StreamScreen` owns and draws (see its `openSettings`): open lights
    /// the Settings button, which opens it.
    let settingsOpen: Bool
    let setSettings: (_ open: Bool, _ restoreKeyboard: Bool) -> Void
    /// The Menus pull-down opened and went (see `StreamScreen.menusOpened`).
    let menusOpened: () -> Void
    let menusClosed: () -> Void
    /// The stream panel's size in points, for the viewport `StreamScreen` sends the host.
    let onPanelSize: (CGSize) -> Void
    /// The line over the stream while the link cannot carry the quality, as StreamScreen shows it
    /// (docs/remote-bundle-plan.md §6.7); nil for none.
    var linkLine: String? = nil
    /// The line's most lines: the off-console view's three, the link's two (StreamScreen).
    var linkLineLines = 2
    /// Larger Picture on a phone: the software keyboard's height its rows are kept above
    /// (`PhonePortraitLayout.keyboard(for:largerPicture:foldable:)`, while a window streams with the
    /// switch on: `PhonePortraitLayout.largerPicture(switchOn:streaming:)`); nil for the phone's usual
    /// arrangement (the switch off, the Desktop or nothing streaming), and in the halves.
    var largerKeyboard: CGFloat? = nil
    @Binding var trackpadVisible: Bool
    /// The iPhone Duo's cover upright (StreamScreen's `coverColumn`): the camera's column at the screen's trailing
    /// edge, which the phone's rows under the picture reach into below what iOS keeps of it (Noah, 2026-12-20,
    /// mockup A); nil everywhere else. `coverScreen`: the screen's width with the column, from this screen's
    /// leading edge: this screen reaches over the column (it ignores the safe area there), and where it cannot
    /// (the swipe in's preview, framed in the safe area) the arrangement is drawn that wide all the same.
    var cover: PhonePortraitLayout.Column? = nil
    var coverScreen: CGFloat = 0
    /// This device's touch mode on the stream picture (`TouchMode`, issue #178).
    @AppStorage(TouchMode.defaultsKey) private var touchModeRaw: String?
    /// The picture's pinch zoom (StreamScreen's; StreamZoom): not watched here, only by the picture's
    /// own view, so a pinch redraws nothing else.
    let zoom: StreamZoomModel
    /// Full screen (docs/full-screen-plan.md; StreamScreen's `chrome`): nothing but the picture, at `room` (in
    /// this screen's space, which then covers the whole screen), with no margin, corner or rim. The picture's
    /// pane is the same view hidden or not, so it keeps its input view and its frame animates.
    var hidden = false
    var room: CGRect = .zero
    /// Whether the bar has Aa (AaButton.inBar, StreamScreen's `aaInBar`).
    var aaInBar = true
    /// The swipe in's picture of this layout (StreamScreen's `revealPreview`): the controls with the black they
    /// sit on and nothing of the picture's place (RevealCut.halves, RevealCut.phone), its trackpad only the well,
    /// no viewport and no console lines.
    var preview = false
    /// How the controls go and come as the interface hides and shows (StreamScreen's `chromeTransition`).
    var chromeTransition: AnyTransition = .identity
    /// The hidden picture's Show Controls (HiddenPictureElement).
    var showChrome: () -> Void = {}

    private var streamShape: RoundedRectangle { RoundedRectangle(cornerRadius: hidden ? 0 : 12, style: .continuous) }
    /// The trackpad's room is there: Portrait Trackpad is on, or the touch controller stands in it.
    private var padStands: Bool { trackpadVisible || touchPadOn }
    private var fitsMacWindow: Bool { client.textScaleSelectable && textScale != nil }
    /// The Duo's fold across this screen (StreamScreen, iOS 27.1): where the halves split.
    @Environment(\.duoFold) private var duoFold
    /// Where the fold lies, in the way or not: a keyboard UIKit reports from its top edge is the laptop pose's page, no
    /// keyboard's place open flat (DuoPane.reportsLaptopPage).
    @Environment(\.duoFoldBand) private var duoFoldBand
    /// Where the software keyboard is: the laptop pose's key row goes above its glass (#215), and a phone's
    /// rows above its top (PhoneKeyboardLift).
    @ObservedObject private var keyboardFrame = KeyboardFrameMonitor.shared
    /// Hide Thumbnails While Typing (PhoneKeyboardLift.switchKey): off unless turned on, never sent.
    @AppStorage(PhoneKeyboardLift.switchKey) private var hideThumbnailsWhileTyping = PhoneKeyboardLift.defaultOn
    /// Share Microphone's switch, Sill's one: the key row's Mic lights with it (ShareKeys).
    @ObservedObject private var microphoneSwitch = MicrophoneSwitch.shared
    /// Settings opened at a row (StreamScreen): where Mic or Camera was tapped and iOS refuses it.
    var openSettingsAt: (SettingsMenus.Row) -> Void = { _ in }
    /// The screen's pixels a point: Follow the Pointer finds the picture where PictureFit draws it (#408's one for one).
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geo in
            if metrics.phone {
                // On the Duo's cover upright the arrangement runs on over the camera's column (this screen reaches
                // over it, below); where this screen could not, drawn from its top leading corner, wider than it.
                let size = CGSize(width: cover == nil ? geo.size.width : max(geo.size.width, coverScreen), height: geo.size.height)
                phone(PhonePortraitLayout(size: size, keyboard: largerKeyboard, column: cover, textSize: aaInBar, trackpadVisible: padStands), origin: geo.frame(in: .global).origin)
                    .frame(width: size.width, height: size.height, alignment: .topLeading)
            } else {
                halves(geo.size, origin: geo.frame(in: .global).origin)
            }
        }
        // The Duo's cover upright: over the camera's column, which the safe area keeps it out of (its rows reach
        // into it below what iOS keeps of it, and only there; PhonePortraitLayout.Column). Nowhere else.
        .ignoresSafeArea(.container, edges: cover != nil && metrics.phone ? .trailing : [])
        // Follow the Pointer (StreamZoom.FollowPointer, PR #327; off unless turned on), for every trackpad on
        // this screen (TrackpadFollow): each reads the picture's zoom at each move of its pointer and, with the
        // switch on, the zoomed picture follows that pointer near the pane's edges.
        .environment(\.trackpadFollow, TrackpadFollow(
            zoom: { [zoom] in zoom.zoom },
            follow: { [zoom, client, displayScale] point in
                zoom.followTrackpadPointer(point, videoSize: client.videoSize, screenScale: displayScale)
            }))
    }

    // MARK: Two halves: the inner display, an iPad window

    /// `origin`: this layout's origin in the window.
    private func halves(_ size: CGSize, origin: CGPoint) -> some View {
        // At the middle, as before; on the Duo (iOS 27.1) at the fold's real band half-folded, and
        // open flat at the picture's own shape (docs/iphone-duo-plan.md, (b1) and (b2)).
        let natural = DuoPosture.portraitSplit(size, duoFold, aspect: client.duoPaneAspect(textScale: textScale),
                                             controls: metrics.controlsHeight, trackpadVisible: padStands)
        #if DEBUG
        let split = SmallTrackpadMock.upright(natural, size: size, metrics: metrics, fold: duoFold)
        #else
        let split = natural
        #endif
        let half = split.picture
        let controlsOrigin = CGPoint(x: origin.x, y: origin.y + split.controls)
        let controlsTopOnScreen = (overlay.view?.window).map {
            $0.convert(controlsOrigin, to: $0.screen.coordinateSpace).y
        } ?? controlsOrigin.y
        // The inner display upright with the person's software keyboard over the key row: the key row alone
        // above the keyboard's glass, or for a keyboard that leaves it no room (or whose glass Sill cannot
        // know) the Keyboard toggle on the picture's corner (#215).
        let standIn = keyboardStandIn(size, origin: origin, split: split)
        let keyboardRow = standIn?.row ?? shortcutRowAboveKeyboard(size, origin: origin, standIn: standIn)
        // With the keyboard up, the whole window above the key row on it (or the keyboard itself), 8 pt clear.
        let clearLine: CGFloat? = keyboardShown && !hidden && !preview
            ? keyboardRow.map { origin.y + $0.minY - 8 } ?? keyboardOverlap(size, origin: origin).map { $0.minY - 8 } : nil
        // What the picture's input view carries of the key row's modifiers: nothing while no key row is on
        // screen to show them (full screen; the toggle, or nothing yet, in the row's place), #268.
        let keys = ModifierLock.keyRowOnScreen(upright: true, controlsHidden: hidden, rowDisplaced: standIn != nil && keyboardRow == nil)
        return ZStack(alignment: .topLeading) {
            // The swipe in's preview draws the controls with the black they sit on and nothing of the picture's
            // place (RevealCut.halves): the black only behind the controls' block, its top margin included.
            if preview {
                Color.black.placed(RevealCut.shown(RevealCut.halves(split), in: size), in: size)
            } else {
                Color.black
            }

            VStack(spacing: split.controls - half) {
                // Full screen: the room, with no margin (the pane's padding is the room's place in this screen).
                picturePane(measured: true, keys: keys, clearLine: clearLine)
                    .padding(hidden ? EdgeInsets(top: room.minY, leading: room.minX, bottom: max(0, size.height - room.maxY),
                                                 trailing: max(0, size.width - room.maxX))
                                    : EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .frame(height: hidden ? size.height : half)
                // While the key row is alone or the toggle stands in, the window bar, the key row and the
                // trackpad stay where they are (the thumbnails' scroll, the trackpad's state), out of sight,
                // touch and VoiceOver, and come back as they were with the keyboard. Hidden from VoiceOver
                // only then: on an iPad, an iPhone and with the keyboard down the controls are exactly main's.
                if !hidden {
                    controls(width: size.width, height: size.height - split.controls, hidden: standIn != nil, keysAboveKeyboard: keyboardRow != nil)
                        #if DEBUG
                        .modifier(SmallTrackpadUpright(controls: SmallTrackpadControls(client: client, latched: $latched, locked: $locked,
                                                                                       windowMenu: $windowMenu, keyboardShown: keyboardShown,
                                                                                       toggleKeyboard: { overlay.toggleKeyboard() }),
                                                       metrics: metrics, fold: duoFold))
                        #endif
                        .opacity(standIn == nil ? 1 : 0)
                        .allowsHitTesting(standIn == nil)
                        .accessibilityHidden(while: standIn != nil)
                        .frame(height: size.height - split.controls, alignment: .top)
                        .transition(chromeTransition)
                }
            }

            if let row = keyboardRow {
                rowAlone(row)
                    .placed(row, in: size)
                    .transition(.opacity.lettingGo)
            }

            // Over the picture (above the input overlay, so a tap on it never reaches the Mac), right
            // after it for VoiceOver.
            if standIn?.toggle == true, keyboardRow == nil, !preview {
                let rect = toggleRect(size, origin: origin, split: split)
                keyboardToggle
                    .background { KeyboardToggleFrame() }      // the toggle's own 44 pt, before it is placed
                    .placed(rect, in: size)
                    .transition(.opacity.lettingGo)
            }

            // Same order as landscape: the dim goes over the stream so a tap with the drawer
            // open closes the drawer instead of clicking the Mac. It covers both halves. Never in the swipe
            // in's preview (nothing is open while the controls are hidden; nor is the picture's place drawn).
            if drawerOpen, !preview {
                dim

                drawer
                    .frame(width: min(380, size.width - 44))
                    .frame(maxHeight: .infinity)
                    .padding(.leading, 22)
                    .padding(.top, padStands ? split.controls + metrics.padTop + metrics.barHeight + 8 : 8)
                    .padding(.bottom, padStands ? metrics.padBottom : size.height - half + 8)
                    .modifier(AfterRow1(active: !padStands))
                    .transition(.opacity.lettingGo)
            }
        }
        // The laptop pose with the person's keyboard up: KeyboardFrameMonitor reads where its glass is after
        // each change (a fold among them); nowhere else does it reload anything.
        .onChange(of: KeyboardReadings(wanted: !preview && wantsKeyboardReadings(size, origin: origin, split: split),
                                       controlsTop: controlsTopOnScreen, openFlat: duoFold.horizontalBand == nil), initial: true) { _, now in
            if !preview { KeyboardFrameMonitor.shared.setWantsReadings(now.wanted, controlsTop: now.controlsTop, openFlat: now.openFlat) }
        }
        .onChange(of: DuoPane.flatHeight(keyboardHere(origin), size: size, fold: duoFold, band: duoFoldBand),
                  initial: true) { _, height in
            if !preview, let height { KeyboardFrameMonitor.shared.lastFlat = height }
        }
        .onChange(of: duoFold) { _, _ in if !preview { KeyboardFrameMonitor.shared.poseChanged() } }
        .onDisappear { if !preview { KeyboardFrameMonitor.shared.setWantsReadings(false, controlsTop: 0) } }
        #if DEBUG
        .onChange(of: standIn, initial: true) { old, now in
            if now != nil || old != nil { print(keyboardStandInLine(now, size: size, origin: origin, split: split)) }
        }
        #endif
    }

    // MARK: The inner display upright with the software keyboard up (#215)

    /// On an iPad, keep the row with the keyboard as it moves. With a fold, use the upper pane
    /// when the ordinary row will not fit between the fold and the keyboard.
    private func shortcutRowAboveKeyboard(_ size: CGSize, origin: CGPoint, standIn: DuoPosture.KeyboardStandIn?) -> CGRect? {
        guard keyboardShown, !hidden, !preview, !drawerOpen,
              duoFold == .inferred || standIn?.toggle == true,
              let frame = keyboardOverlap(size, origin: origin) else { return nil }
        let reportedTop = frame.minY - origin.y
        let top = duoFold.horizontalBand.map { min($0.minY, reportedTop) } ?? reportedTop
        let height = metrics.keyBlockHeight
        guard let y = DuoPosture.keyboardRowTop(above: top, screenHeight: size.height, rowHeight: height) else { return nil }
        return CGRect(x: metrics.padSide, y: y, width: max(0, size.width - 2 * metrics.padSide), height: height)
    }

    /// What stands in for the window bar and the key row, or nil (the controls as they are): the inner
    /// display upright while the person's software keyboard is up and its glass (`DuoPosture.keyboardGlass`,
    /// from `KeyboardFrameMonitor`, in this screen's space) leaves them no room (`DuoPosture.keyboardStandIn`):
    /// the key row alone above the glass, or the toggle.
    private func keyboardStandIn(_ size: CGSize, origin: CGPoint, split: DuoPosture.PortraitSplit) -> DuoPosture.KeyboardStandIn? {
        guard keyboardShown else { return nil }
        // What the window bar and the key row take from the controls' top.
        let standard = metrics.padTop + metrics.barHeight + metrics.rowGap + metrics.keyBlockHeight
        return DuoPosture.keyboardStandIn(size: size, fold: duoFold, controlsTop: split.controls,
                                          glass: keyboardGlass(size, origin: origin, split: split),
                                          standardRows: standard, sides: metrics.padSide,
                                          settling: keyboardFrame.settling
                                            || (wantsKeyboardReadings(size, origin: origin, split: split) && !keyboardFrame.readingsWanted))
    }

    /// A frame of the keyboard's (the screen's coordinates) in this screen's space.
    private func here(_ frame: CGRect?, origin: CGPoint) -> CGRect? { frame?.offsetBy(dx: -origin.x, dy: -origin.y) }

    /// The glass in this screen's space: open flat as UIKit reports it, in the laptop pose as Sill read it (DuoPane.glass).
    private func keyboardGlass(_ size: CGSize, origin: CGPoint, split: DuoPosture.PortraitSplit) -> DuoPosture.KeyboardGlass? {
        DuoPane.glass(reported: keyboardHere(origin), read: keyboardHere(origin, read: true),
                      lastFlat: keyboardFrame.lastFlat, size: size, fold: duoFold, band: duoFoldBand, controlsTop: split.controls)
    }

    private func keyboardOverlap(_ size: CGSize, origin: CGPoint) -> CGRect? {
        DuoPosture.keyboardOverlap(keyboardFrame.keyboardFrame(in: overlay.view?.window), in: CGRect(origin: origin, size: size))
    }

    /// The keyboard's frame in this screen's space, from the window's own conversion (an iPad window anywhere on the screen).
    private func keyboardHere(_ origin: CGPoint, read: Bool = false) -> CGRect? {
        here(keyboardFrame.keyboardFrame(in: overlay.view?.window, fromReading: read), origin: origin)
    }

    /// The Duo's inner display upright in the laptop pose, or with UIKit's laptop page reported open flat, with the
    /// person's keyboard up: where a reading of the keyboard is needed (DuoPane.glass).
    private func wantsKeyboardReadings(_ size: CGSize, origin: CGPoint, split: DuoPosture.PortraitSplit) -> Bool {
        guard keyboardShown, size.height > size.width else { return false }
        return duoFold.horizontalBand != nil
            || DuoPane.reportsLaptopPage(DuoPane.reportedTop(keyboardHere(origin), size: size), fold: duoFold, band: duoFoldBand)
    }

    /// The Keyboard toggle's place: the picture's corner, above the glass where a tall keyboard reaches the picture
    /// (DuoPane.toggleFoot).
    private func toggleRect(_ size: CGSize, origin: CGPoint, split: DuoPosture.PortraitSplit) -> CGRect {
        DuoPosture.keyboardToggle(paneBottom: DuoPane.toggleFoot(paneBottom: split.picture - DuoPosture.paneInset,
                                                                 glass: keyboardGlass(size, origin: origin, split: split)?.top),
                                  sides: metrics.padSide)
    }

    /// What KeyboardFrameMonitor is told: readings wanted, and where the controls begin on the screen.
    private struct KeyboardReadings: Equatable {
        var wanted: Bool
        var controlsTop: CGFloat
        var openFlat: Bool
    }

    /// Keep the normal key layout above the keyboard. A fold can leave only enough room for one row.
    private func rowAlone(_ rect: CGRect) -> some View {
        let rowMetrics = rect.height >= metrics.keyBlockHeight ? metrics : metrics.keyboardRow(caps: metrics.capHeight)
        return keyRow(.full, metrics: rowMetrics)
            .frame(width: rect.width)
            .frame(maxHeight: .infinity, alignment: .bottom)
    }

    /// The Keyboard toggle (Noah, 2026-11-10): the bar's look, lit, the key row's Keyboard symbol; a tap puts
    /// the keyboard away, as the row's Keyboard cap does. At the accessibility text sizes a long press shows
    /// it large, as a phone's bar buttons do.
    private var keyboardToggle: some View {
        BarButton(open: true, width: DuoPosture.keyboardToggleSize, height: DuoPosture.keyboardToggleSize, radius: 11,
                  accessibilityLabel: "Hide the keyboard", action: { overlay.toggleKeyboard() }) {
            Image(systemName: "keyboard")
                .font(.system(size: 20))
                .foregroundStyle(Palette.accent)
        }
        .accessibilityShowsLargeContentViewer { Label("Keyboard", systemImage: "keyboard") }
    }

    #if DEBUG
    /// The console's line for the gates: `keyboard: the row 500–551 (51 pt): the glass at 555, 59 pt under
    /// the fold's edge at 496 (read: 0,555 669×396; reported 455.5)`, `keyboard: the toggle at 14,395
    /// (44 pt): the glass at 506, 10 pt under …` (its place from the leading edge), `keyboard: nothing yet
    /// (a reading on its way)`, `keyboard: the toggle …: the glass not known (no reading since the last
    /// change)`, open flat `keyboard: the row 498–549 (51 pt): the glass at 553, 129 pt under the picture's
    /// pane (reported)`, or `keyboard: none`.
    private func keyboardStandInLine(_ standIn: DuoPosture.KeyboardStandIn?, size: CGSize, origin: CGPoint,
                                     split: DuoPosture.PortraitSplit) -> String {
        func n(_ v: CGFloat) -> String { abs(v - v.rounded()) < 0.01 ? "\(Int(v.rounded()))" : String(format: "%.1f", v) }
        guard let standIn else { return "keyboard: none (the controls as they are)" }
        let laptop = duoFold.horizontalBand != nil
        let page = DuoPane.reportsLaptopPage(DuoPane.reportedTop(keyboardHere(origin), size: size), fold: duoFold, band: duoFoldBand)
        let reported = keyboardOverlap(size, origin: origin).map { n($0.minY - origin.y) } ?? "none"
        let read = keyboardFrame.keyboardFrame(in: overlay.view?.window, fromReading: true)
            .map { KeyboardFrameMonitor.describe($0.offsetBy(dx: -origin.x, dy: -origin.y)) } ?? "none"
        var parts: [String] = []
        if let row = standIn.row { parts.append("the row \(n(row.minY))–\(n(row.maxY)) (\(n(row.height)) pt)") }
        if standIn.toggle {
            let rect = toggleRect(size, origin: origin, split: split)
            parts.append("the toggle at \(n(rect.minX)),\(n(rect.minY)) (\(n(rect.width)) pt)")
        }
        let what = parts.isEmpty ? "nothing yet (a reading on its way)" : parts.joined(separator: " and ")
        guard let top = keyboardGlass(size, origin: origin, split: split)?.top else {
            return "keyboard: \(what): the glass not known (read: \(read); reported \(reported))"
        }
        let place = "the glass at \(n(top)), \(n(top - split.controls)) pt under "
            + (laptop ? "the fold's edge at \(n(split.controls))" : "the picture's pane")
        return "keyboard: \(what): \(place) (" + (laptop ? "read: \(read); reported \(reported)"
            : page ? "UIKit's laptop page, open flat; read: \(read)" : "reported") + ")"
    }
    #endif

    /// `height`: theirs, the trackpad's what the rows leave of it. `hidden`: the key row alone or the toggle above the
    /// software keyboard stands in for them (#215). `keysAboveKeyboard`: the key row is drawn over the keyboard instead.
    private func controls(width: CGFloat, height: CGFloat, hidden: Bool = false, keysAboveKeyboard: Bool = false) -> some View {
        let pad = CGSize(width: max(0, width - 2 * metrics.padSide), height: height - metrics.controlsHeight)
        return VStack(spacing: metrics.rowGap) {
            windowBar(width: pad.width)
            // The key row stays: it holds the halves' Keyboard key.
            keyRow(.full, metrics: metrics, hidden: hidden || keysAboveKeyboard)
                .frame(width: pad.width)
                .tourTarget(.keys)
                .opacity(keysAboveKeyboard ? 0 : 1)
                .allowsHitTesting(!keysAboveKeyboard)
                .accessibilityHidden(keysAboveKeyboard)
            if padStands {
                // The touch controller, while it is on, in the trackpad's place, which stays empty here (StreamScreen draws it
                // there, in Full Screen too: TouchPadRoom.standing): no trackpad drawn or reachable
                // (TouchPadLayout.Placement.trackpadShown).
                if TouchPadLayout.Placement.trackpadShown(controllerOn: touchPadOn) {
                    // The pad's own height, or a tall picture's shape (PhonePortraitLayout.tallPictureSpan), or on the Duo's
                    // flat pad any picture's (DuoPane.padSpan).
                    trackpad(verticalSpan: PhonePortraitLayout.tallPictureSpan(padWidth: pad.width, video: client.videoSize)
                                ?? DuoPane.padSpan(pad: pad, video: client.videoSize, fold: duoFold))
                } else {
                    Color.clear
                }
            }
        }
        .padding(.top, metrics.padTop)
        .padding(.horizontal, metrics.padSide)
        .padding(.bottom, metrics.padBottom)
    }

    /// The same Apps button and thumbnails as landscape, at the board's tighter size, with no
    /// Keyboard button (it is in the key row) but with the Aa control, whose ruler opens centred on
    /// it; the strip's end and the Desktop button fade while it is open. `width`: the bar's row.
    private func windowBar(width: CGFloat) -> some View {
        // Apps, Menus while the Mac sent some, Aa (AaButton), Desktop, Settings, and the strip, which gives way first in a
        // narrow window (DuoPosture.barRoom).
        let bar = DuoPosture.barRoom(width: width, buttons: 3 + (client.menus.hasMenus ? 1 : 0) + (aaInBar ? 1 : 0),
                                     buttonWidth: metrics.buttonWidth, gap: 12, thumbWidth: metrics.thumbWidth)
        return HStack(spacing: bar.gap) {
            appsButton(width: bar.buttonWidth)

            if bar.strip != nil {
                windowStrip
                    .opacity(scaleOpen ? 0.2 : 1)      // the slider unfolds over the strip's end
                    .allowsHitTesting(!scaleOpen)
                    .transition(.opacity.lettingGo)
            }

            // The Mac's menus, as in the landscape bar: only while the Mac sent some.
            if client.menus.hasMenus {
                MacMenuButton(client: client, width: bar.buttonWidth, height: metrics.buttonHeight,
                              radius: metrics.buttonRadius, iconSize: metrics.buttonIcon, spacing: metrics.buttonSpacing,
                              iconBox: metrics.iconBox, onOpen: menusOpened, onClose: menusClosed)
                    .opacity(scaleOpen ? 0 : 1)
                    .allowsHitTesting(!scaleOpen)
                    .transition(.opacity.lettingGo)
            }

            if aaInBar {
                TextScaleControl(scale: $textScale, open: $scaleOpen,
                                 width: bar.buttonWidth, height: metrics.buttonHeight,
                                 radius: metrics.buttonRadius, pointsPerStep: 36,
                                 iconBox: metrics.iconBox, iconSpacing: metrics.buttonSpacing,
                                 offered: client.textScaleOffersOff, available: client.textScaleSelectable,
                                 unavailableHint: client.textScaleUnavailableHint)
                    .transition(.opacity.lettingGo)
            }

            desktopButton(width: bar.buttonWidth)
                .opacity(scaleOpen ? 0 : 1)
                .allowsHitTesting(!scaleOpen)

            settingsButton(width: bar.buttonWidth)
                .opacity(scaleOpen ? 0 : 1)
                .allowsHitTesting(!scaleOpen)
        }
        .frame(height: metrics.barHeight)
        .animation(.easeOut(duration: 0.18), value: aaInBar)
        .animation(.easeOut(duration: 0.16), value: scaleOpen)
        .animation(.easeOut(duration: 0.18), value: client.menus.hasMenus)
    }

    // MARK: A phone held upright

    /// Every rect is `PhonePortraitLayout`'s, from this screen's size alone: the picture's pane is
    /// fixed at 16:10, so a 16:9 window gets black bars above and below and nothing under it moves.
    /// Row 1 holds the Keyboard button, which the software keyboard never covers; the keyboard
    /// covers the trackpad (this screen ignores its safe area, so nothing moves up). The drawer
    /// hangs under row 1, which stays live and undimmed while it is open, as the landscape bar does;
    /// the dim covers everything else, so a tap outside closes it and never reaches the Mac.
    /// Settings covers the whole screen (StreamScreen's pane).
    ///
    /// With Larger Picture (`layout.largerPicture`: the switch on while a window streams; the
    /// Desktop, which Aa never resizes, and nothing streaming keep the usual arrangement, so
    /// StreamScreen hands this no keyboard then) there is no thumbnails' row: the picture gets every
    /// point that keeps the key row 10 pt above the software keyboard, its pane at the picture's own
    /// shape at the top of that room (`pane(video:)`), the trackpad is the keyboard's footprint, and
    /// the Menus button joins row 1 after Apps. Windows come from Apps (an open app again shows its
    /// next window) and from the Mac's Window menu; the drawer opens above row 1, over the room
    /// (`layout.drawer`), so a keyboard up, the Mac's or its own search field's, covers none of it.
    /// The viewport is the layout's picture in both arrangements (with Larger Picture the whole
    /// room), so the Mac fits a window to all of it; a switch between the Desktop and a window
    /// changes the arrangement and so sends one new viewport, as a rotation does.
    private func phone(_ layout: PhonePortraitLayout, origin: CGPoint) -> some View {
        // The rows over the person's keyboard, whatever its height (PhoneKeyboardLift): placed from its real top,
        // and with Hide Thumbnails While Typing in the thumbnails' place. Never in full screen or the swipe in's
        // preview, whose rows are hidden or the layout's own. On the Duo's cover a lift up beside the camera's
        // column takes every row back to its width without the column (`lift.layout`, the widths drawn).
        let glass = keyboardShown && !hidden && !preview ? keyboardOverlap(layout.size, origin: origin).map { $0.minY - origin.y } : nil
        let lift = PhoneKeyboardLift(layout, glass: glass,
                                     tuck: hideThumbnailsWhileTyping)
        let viewport = hidden ? room.size
            : fitsMacWindow && !layout.trackpadVisible ? lift.room.size : layout.picture.size
        let span = lift.layout.trackpadSpan(video: client.videoSize)
        return phoneStack(layout, lift: lift, span: span)
            // The rows go up and come back with the keyboard (its own animation carries the frame's reports;
            // this one too a change that `keyboardShown` makes a moment after it).
            .animation(.easeOut(duration: 0.25), value: [lift.lift, lift.tucked ? 1 : 0])
            // The trackpad-free arrangement fits the window to the room above its lifted controls.
            .onChange(of: viewport, initial: true) { _, size in onPanelSize(size) }
            // A thumbnail's lights hang from the strip: as it tucks away they close, rather than wait unseen.
            .onChange(of: lift.tucked) { _, tucked in if tucked, windowMenu != nil { windowMenu = nil } }
            #if DEBUG
            .modifier(PhoneConsole(layout: layout, lift: lift, span: span, video: client.videoSize, origin: origin, quiet: preview || hidden))
            #endif
    }

    private func phoneStack(_ layout: PhonePortraitLayout, lift: PhoneKeyboardLift, span: CGFloat) -> some View {
        let larger = layout.largerPicture
        // In reading order, which is also top to bottom: the picture, row 1, the strip (none with
        // Larger Picture), the key row, the trackpad. Full screen: the picture alone, at the room; the rows keep
        // their rects for the moment they slide out (and in), so none is ever placed anywhere else. With the
        // keyboard up, where PhoneKeyboardLift puts them (the layout's own while nothing needs to move), the
        // picture's frame at its shape in the room left above them.
        // The touch controller, while it is on, in the trackpad's place, and the key row's while the keyboard is down
        // (TouchPadLayout.Placement; StreamScreen draws it, TouchPadRoom.standing): both stay empty here. Row 1 keeps the
        // Keyboard button, and with the keyboard up the rows lift as ever.
        let keysShown = TouchPadLayout.Placement.phoneKeyRowShown(controllerOn: touchPadOn, keyboardUp: keyboardShown)
        let controls = larger ? [lift.row1, lift.keys] : [lift.row1, lift.strip, lift.keys]
        let rows = layout.trackpadVisible ? controls + [lift.trackpad] : controls
        let rects: [CGRect] = [hidden ? room : lift.frame(video: client.videoSize)] + rows
        return ZStack(alignment: .topLeading) {
            // The swipe in's preview draws the rows with the black they sit on and nothing of the picture's place
            // (RevealCut.phone): the black from the bottom of the picture's room down, so the gap above row 1
            // stays as it is once they land; never from the pane at the video's shape.
            if preview {
                // Never over what iOS keeps of the Duo's cover column, should that reach below the picture.
                Color.black.placed(RevealCut.shown(RevealCut.phone(layout), in: layout.size), in: layout.size)
                    .clipShape(RectWithout(hole: layout.column?.taken(in: layout.size)), style: FillStyle(eoFill: true))
            } else {
                Color.black
                    .clipShape(RectWithout(hole: layout.column?.taken(in: layout.size)), style: FillStyle(eoFill: true))
            }

            // While the drawer is open VoiceOver skips what it dims (a double-tap there would reach
            // the Mac, where a tap only closes the drawer): row 1, then the drawer. The drawer covers
            // the strip but for its first thumbnail's badge, which sticks out past row 1's leading
            // edge; the strip goes while it is open, so nothing cut shows beside it.
            PhoneRows(size: layout.size, rects: rects) {
                picturePane(measured: false, keys: ModifierLock.keyRowOnScreen(upright: true, controlsHidden: hidden, rowDisplaced: false))
                    .accessibilityHidden(drawerOpen)
                if !hidden {
                    phoneRow1(lift.layout, menus: larger && client.menus.hasMenus)
                        .transition(chromeTransition)
                    if !larger {
                        phoneRow2(lift.layout)
                            .opacity(drawerOpen ? 0 : 1)
                            .accessibilityHidden(drawerOpen)
                            .modifier(TuckedAway(tucked: lift.tucked))
                            .transition(chromeTransition)
                    }
                    if keysShown {
                        keyRow(.phone, metrics: metrics).tourTarget(.keys).accessibilityHidden(drawerOpen)
                            .transition(chromeTransition)
                    } else {
                        Color.clear.accessibilityHidden(true)
                    }
                    if layout.trackpadVisible {
                        if TouchPadLayout.Placement.trackpadShown(controllerOn: touchPadOn) {
                            trackpad(verticalSpan: span).accessibilityHidden(drawerOpen)
                                .transition(chromeTransition)
                        } else {
                            Color.clear.accessibilityHidden(true)
                        }
                    }
                }
            }

            // The drawer and its dim follow row 1 when the keyboard lifts it (Apps leaves the keyboard up).
            if drawerOpen, !preview {
                ForEach(lift.dim.indices, id: \.self) { index in
                    dim.placed(lift.dim[index], in: layout.size)
                }
                drawer
                    .modifier(AfterRow1(active: layout.drawerAboveControls))
                    .placed(lift.drawer, in: layout.size)
                    .transition(.opacity.lettingGo)
            }
        }
    }

    /// Row 1: the landscape bar's five, in its order, widened to share the row with the key row's
    /// whitespace between them (Noah). Aa's ruler unfolds over the row; the other four fade and take
    /// no touch until it folds. `menus`: Larger Picture's row 1 while the Mac sent menus, the Menus
    /// button after Apps, six to the row (`buttonsBesideMenus`), where the landscape bar has it.
    private func phoneRow1(_ layout: PhonePortraitLayout, menus: Bool) -> some View {
        let width = (menus ? layout.buttonsBesideMenus : layout.buttons)[PhonePortraitLayout.Button.apps.rawValue].width
        return HStack(spacing: PhonePortraitLayout.gap) {
            appsButton(width: width)
                .opacity(scaleOpen ? 0 : 1)
                .allowsHitTesting(!scaleOpen)
                .tourTarget(.apps)

            if menus {
                MacMenuButton(client: client, width: layout.menus.width, height: layout.menus.height,
                              radius: metrics.buttonRadius, iconSize: metrics.buttonIcon, spacing: metrics.buttonSpacing,
                              iconBox: PortraitMetrics.phoneIconBox, onOpen: menusOpened, onClose: menusClosed)
                    .opacity(scaleOpen ? 0 : 1)
                    .allowsHitTesting(!scaleOpen)
                    .transition(.opacity.lettingGo)
            }

            // Hide Aa When It Can’t Be Used: gone while it could do nothing, the row shared by the rest (AaButton).
            if aaInBar {
                TextScaleControl(scale: $textScale, open: $scaleOpen,
                                 width: width, height: layout.row1.height,
                                 radius: metrics.buttonRadius, pointsPerStep: menus ? layout.rulerStepBesideMenus : layout.rulerStep,
                                 iconBox: PortraitMetrics.phoneIconBox, iconSpacing: metrics.buttonSpacing,
                                 offered: client.textScaleOffersOff, available: client.textScaleSelectable,
                                 unavailableHint: client.textScaleUnavailableHint)
                    .transition(.opacity.lettingGo)
            }

            barButton(open: keyboardShown, symbol: "keyboard", label: "Keyboard", width: width,
                      accessibilityLabel: keyboardShown ? "Hide the keyboard" : "Show the keyboard",
                      action: {
                          setSettings(false, false)
                          overlay.toggleKeyboard()
                      })
                .opacity(scaleOpen ? 0 : 1)
                .allowsHitTesting(!scaleOpen)

            desktopButton(width: width)
                .opacity(scaleOpen ? 0 : 1)
                .allowsHitTesting(!scaleOpen)

            settingsButton(width: width)
                .opacity(scaleOpen ? 0 : 1)
                .allowsHitTesting(!scaleOpen)
        }
        .animation(.easeOut(duration: 0.18), value: aaInBar)
        .animation(.easeOut(duration: 0.16), value: scaleOpen)
        .animation(.easeOut(duration: 0.18), value: menus)
    }

    /// Row 2: the thumbnails, and at the row's end, under Settings, the Menus button while the Mac
    /// sent menus (`PhonePortraitLayout.menus`), which it takes from the strip's width: next to the
    /// thumbnails because its menus are the picked window's app's, as in the other bars, and out of
    /// row 1, whose five share the row (the approved mockup's). The strip still shows a whole
    /// thumbnail and more on every phone.
    private func phoneRow2(_ layout: PhonePortraitLayout) -> some View {
        let menus = client.menus.hasMenus
        let strip = menus ? layout.stripBesideMenus : layout.strip
        return ZStack(alignment: .topLeading) {
            windowStrip.frame(width: strip.width, height: strip.height)
            if menus {
                MacMenuButton(client: client, width: layout.menus.width, height: layout.menus.height,
                              radius: metrics.buttonRadius, iconSize: metrics.buttonIcon, spacing: metrics.buttonSpacing,
                              iconBox: PortraitMetrics.phoneIconBox, onOpen: menusOpened, onClose: menusClosed)
                    .offset(x: layout.menus.minX - layout.strip.minX, y: layout.menus.minY - layout.strip.minY)
                    .transition(.opacity.lettingGo)
            }
        }
        .frame(width: layout.strip.width, height: layout.strip.height, alignment: .topLeading)
        .animation(.easeOut(duration: 0.18), value: aaInBar)      // Menus keeps Settings' width
        .animation(.easeOut(duration: 0.18), value: menus)
    }

    // MARK: Shared by both

    /// Identical to the landscape stream panel, including the direct-touch overlay: in every layout
    /// this is the view that holds first responder, so the software keyboard types here. `measured`:
    /// its size is the panel the video is fitted into, which the viewport sends the Mac (the halves);
    /// a phone sends its layout's picture instead (`phone`), the same rect or, with Larger Picture,
    /// the room this pane sits at the top of.
    /// In the swipe in's preview, nothing at all: the picture's place (RevealCut), so no pane, panel, rim, cover
    /// or line can come in with the controls, by construction (there is one picture view, the hidden one).
    /// `keys`: a key row is on screen (ModifierLock.keyRowOnScreen), so what it latched and locked rides the
    /// keyboard's characters; none is, and nothing does (ModifierLock.carried, #268).
    @ViewBuilder
    private func picturePane(measured: Bool, keys: Bool, clearLine: CGFloat? = nil) -> some View {
        if preview {
            Color.clear
        } else {
            livePicturePane(measured: measured, keys: keys, clearLine: clearLine)
        }
    }

    private func livePicturePane(measured: Bool, keys: Bool, clearLine: CGFloat?) -> some View {
        KeyboardClearPicture(clearLine: clearLine, videoSize: client.videoSize,
                             fitsMacWindow: fitsMacWindow, onPanelSize: measured ? onPanelSize : nil) { pictureSize in
            ZStack {
                // Scaled and moved by the picture's zoom, inside the clip below.
                ZoomedStreamView(client: client, zoom: zoom, videoSize: client.videoSize)
            #if DEBUG
                if HarnessPictureFill.on { HarnessPictureFill(videoSize: client.videoSize) }
            #endif
                InputOverlay(videoSize: client.videoSize,
                             send: { client.sendInput($0) },
                             setOwnPointer: { client.setOwnPointer($0, from: $1) },
                             proxy: overlay,
                             isKeyboardShown: $keyboardShown,
                             latchedModifiers: ModifierLock.carried(latched, keyRowOnScreen: keys),
                             lockedModifiers: ModifierLock.carried(locked, keyRowOnScreen: keys),
                             onModifiersConsumed: { latched = ModifierLock.spent(locked: locked) },
                             sendGesture: { client.sendGesture($0, fingers: $1) },
                             pen: client.penLink,
                             dictatedBreaks: client.dictatedBreakLink,
                             macRepeatsKeys: { KeyTyping.macRepeats(keyRepeat: client.hostKeyRepeat) },
                             macTakesPinch: { PinchRouting.macTakes(client.hostPinch) },
                             macHasISOKeys: { ISOKeys.macHasThem(keyRepeat: client.hostKeyRepeat) },
                             macHasLanguageKeys: { LanguageKeys.macHasThem(keyRepeat: client.hostKeyRepeat) },
                             macSwitching: { client.macSwitching },
                             readZoom: { [zoom] in zoom.zoom },
                             writeZoom: { [zoom] in zoom.set($0) },
                             native: client.nativeTouchLink)
                // Trackpad mode (TouchMode, #178): the whole picture is the Mac's trackpad, as StreamScreen's is, over
                // the one below it in the halves and on a phone upright. Its clicks carry the key row's latch and lock
                // as the input view's touches do, only while the row shows them (`keys`, #268); and it takes this
                // screen's Follow the Pointer link as the pad below does, with nothing to follow: no pinch reaches
                // the picture in Trackpad mode, and the mode's change gave back the whole picture (#327).
                if TouchMode.stored(touchModeRaw) == .trackpad {
                    TrackpadView(send: { client.sendInput($0) },
                                 setPointer: { client.setOwnPointer($0, from: .trackpad) },
                                 feed: { let f = client.pointerFeedState; return (f.anchor, f.reseeds) },
                                 onFingers: { client.trackpadFingers($0) },
                                 latched: ModifierLock.carried(latched, keyRowOnScreen: keys),
                                 onModifiersConsumed: { latched = ModifierLock.spent(locked: locked) },
                                 locked: ModifierLock.carried(locked, keyRowOnScreen: keys),
                                 verticalSpan: nil,
                                 sendGesture: { client.sendGesture($0, fingers: $1) },
                                 overPicture: true,
                                 pointerTouch: { [overlay] in overlay.view?.takePointerTouch($0, $1, with: $2) },
                                 // A palm resting here while the Pencil draws on the picture under it (PenStrokes.Palm, #175) says nothing.
                                 fingersSilent: { client.fingersSilent(strokeBeganAt: $0) })
                }
                // The touch controller, upright in the trackpad's place, leaves the picture its touches; in Full Screen, where
                // the picture runs under it, it takes none (TouchPadRoom.pictureTakesTouches).
                PictureTouchGate()
            }
            // Full screen's letterbox is black, as a film's; the panel's own grey otherwise.
            .frame(width: pictureSize.width, height: pictureSize.height)
            .background(hidden ? Color.black : Palette.panel)
            // A locked Mac: its cover over the picture (LockedMac), under the link's line.
            .overlay { LockedMacShade(client: client) }
            // A recording's count and light (#284), over the cover too: it records what the Mac sends.
            .overlay { RecordingLight(client: client, linkLineShown: linkLine != nil) }
            .overlay(alignment: .top) { LinkLineView(text: linkLine, lines: linkLineLines) }
            // Full screen: the picture as one element for VoiceOver, Switch Control and Voice Control.
            .overlay { HiddenPictureElement(hidden: hidden, mac: client.macName.isEmpty ? "The Mac" : client.macName, show: showChrome) }
            .clipShape(streamShape)
            .overlay(streamShape.strokeBorder(Color.white.opacity(hidden ? 0 : 0.09), lineWidth: 1))
            .tourTarget(.stream)
        }
    }

    private var windowStrip: some View {
        WindowStrip(client: client, width: metrics.thumbWidth, height: metrics.thumbHeight,
                    radius: metrics.thumbRadius, spacing: metrics.thumbSpacing,
                    pad: metrics.thumbPad, fade: metrics.thumbFade, badge: metrics.badge,
                    menuFor: $windowMenu)
            .tourTarget(.strip, inset: WindowStrip.tourBand(pad: metrics.thumbPad))
    }

    private func sendKey(_ event: InputEvent) {
        if trackpadVisible || TouchMode.stored(touchModeRaw) == .trackpad {
            client.sendFromKeyRow(event)
        } else {
            client.sendInput(event)
        }
    }

    private func keyRow(_ keys: KeyRow.Keys, metrics: PortraitMetrics, hidden: Bool = false) -> KeyRow {
        KeyRow(metrics: metrics, keys: keys, latched: $latched, locked: $locked, keyboardShown: keyboardShown,
               trackpadVisible: $trackpadVisible,
               send: sendKey,
               toggleKeyboard: { overlay.toggleKeyboard() },
               showSpotlight: client.active == .desktop, share: ShareKeys(client, openSettingsAt: openSettingsAt), hidden: hidden)
    }

    @ViewBuilder
    private func trackpad(verticalSpan: CGFloat?) -> some View {
        if preview {
            // The swipe in's preview: the well as it looks, no surface (its recognizers, the pointer's feed).
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Palette.trackpad)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
        } else {
            liveTrackpad(verticalSpan: verticalSpan)
        }
    }

    private func liveTrackpad(verticalSpan: CGFloat?) -> some View {
        Trackpad(send: { client.sendInput($0) },
                 setPointer: { client.setOwnPointer($0, from: .trackpad) },
                 feed: { let f = client.pointerFeedState; return (f.anchor, f.reseeds) },
                 onFingers: { client.trackpadFingers($0) },
                 latched: latched,
                 onModifiersConsumed: { latched = ModifierLock.spent(locked: locked) },
                 locked: locked,
                 verticalSpan: verticalSpan,
                 sendGesture: { client.sendGesture($0, fingers: $1) },
                 fingersSilent: { client.fingersSilent(strokeBeganAt: $0) })
            .tourTarget(.trackpad)
    }

    /// The touch controller shows (StreamClient.touchPadShown, or the harness's `-SillTouchPad 1`).
    private var touchPadOn: Bool { TouchPadDebug.shows(client.touchPadShown) }

    private var drawer: some View { AppDrawer(client: client, drawerOpen: $drawerOpen, searchPending: $drawerSearchPending) }

    /// The drawer's dim: a tap on it closes the drawer instead of clicking the Mac.
    private var dim: some View {
        Color.black.opacity(0.58)
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(.easeOut(duration: 0.18)) { drawerOpen = false } }
            .accessibilityHidden(true)
            .transition(.opacity.lettingGo)
    }

    private func appsButton(width: CGFloat? = nil) -> some View {
        barButton(open: drawerOpen, symbol: "magnifyingglass", label: "Apps", width: width,
                  accessibilityLabel: drawerOpen ? "Close the app list" : "Open the app list",
                  action: {
                      setSettings(false, false)
                      withAnimation(.easeOut(duration: 0.18)) { drawerOpen.toggle() }
                  })
    }

    /// The Desktop on the Mac's stop it shows, and with two stops or more the next at a tap
    /// (DesktopDisplays): "Desktop 2", a dot per stop while the Desktop streams, in each bar's bottom margin.
    private func desktopButton(width: CGFloat? = nil) -> some View {
        let desktop = client.desktopButton
        return barButton(open: client.active == .desktop, symbol: desktop.symbol, label: desktop.label, width: width,
                         accessibilityLabel: desktop.accessibilityLabel,
                         action: { client.tapDesktop() })
            .desktopStops(desktop, inset: metrics.phone ? 1.5 : metrics.buttonHeight >= 58 ? 3.5 : 2.5,
                          dot: metrics.phone ? 3 : 4)
            .tourTarget(.desktop)
    }

    /// Leave's old slot: Disconnect is the Settings panel's pinned last row now.
    private func settingsButton(width: CGFloat? = nil) -> some View {
        barButton(open: settingsOpen, symbol: "gearshape", label: "Settings", width: width,
                  accessibilityLabel: settingsOpen ? "Close settings" : "Settings for \(client.macName.isEmpty ? "the Mac" : client.macName)",
                  action: { setSettings(!settingsOpen, true) })
            .tourTarget(.settings)
    }

    /// A bar button at the board's size, or at `width` (its share of a phone's row or a narrow window's).
    /// The symbol sits in a fixed box, so the labels share one line, and the labels stay on one
    /// line, shrinking a little before they would wrap (Bold Text at 320 pt); a phone's row does not grow
    /// with the text size, so at the accessibility sizes a long press shows the button large.
    @ViewBuilder
    private func barButton(open: Bool, symbol: String, label: String, width: CGFloat? = nil,
                           accessibilityLabel: String, action: @escaping () -> Void) -> some View {
        if metrics.phone {
            BarButton(open: open, width: width ?? metrics.buttonWidth, height: metrics.buttonHeight,
                      radius: metrics.buttonRadius, accessibilityLabel: accessibilityLabel,
                      action: action) {
                VStack(spacing: metrics.buttonSpacing) {
                    Image(systemName: symbol)
                        .font(.system(size: metrics.buttonIcon))
                        .foregroundStyle(open ? Palette.accent : Palette.text)
                        .frame(height: PortraitMetrics.phoneIconBox)
                    Text(label)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(open ? Palette.accent : Palette.barLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .accessibilityShowsLargeContentViewer { Label(label, systemImage: symbol) }
        } else {
            BarButton(open: open, width: width ?? metrics.buttonWidth, height: metrics.buttonHeight,
                      radius: metrics.buttonRadius, accessibilityLabel: accessibilityLabel,
                      action: action) {
                VStack(spacing: metrics.buttonSpacing) {
                    Image(systemName: symbol)
                        .font(.system(size: metrics.buttonIcon))
                        .foregroundStyle(open ? Palette.accent : Palette.text)
                        .frame(height: metrics.iconBox)
                    Text(label)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(open ? Palette.accent : Palette.barLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 2)
                }
            }
        }
    }
}

/// Larger Picture's drawer, above row 1, read after it: the accessibility tree orders what is at one
/// level top to bottom, which would put the whole list before the Apps button that opened it, so a
/// swipe on from Apps would never reach it. As one container sorted after the rest, VoiceOver reads
/// row 1, then the list, as under row 1 in every other arrangement.
private struct AfterRow1: ViewModifier {
    let active: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if active {
            content.accessibilityElement(children: .contain).accessibilitySortPriority(-1)
        } else {
            content
        }
    }
}

/// The thumbnails' row while Hide Thumbnails While Typing tucks it away (`PhoneKeyboardLift.tucked`): out of
/// sight, touch and VoiceOver, and the same view, so its thumbnails' scroll is as it was when it comes back.
private struct TuckedAway: ViewModifier {
    let tucked: Bool

    func body(content: Content) -> some View {
        content
            .opacity(tucked ? 0 : 1)
            .allowsHitTesting(!tucked)
            .accessibilityHidden(while: tucked)
    }
}

/// The phone's parts at their `PhonePortraitLayout` rects, each proposed exactly its rect, in the
/// order they are declared (picture, row 1, strip, key row, trackpad; no strip with Larger Picture),
/// which is the reading order VoiceOver takes.
private struct PhoneRows: Layout {
    let size: CGSize
    let rects: [CGRect]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, rect) in zip(subviews, rects) {
            subview.place(at: CGPoint(x: bounds.minX + rect.minX, y: bounds.minY + rect.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(rect.size))
        }
    }
}

#if DEBUG
/// The phone's console lines for the gates (ContentView's contract): `trackpad: 412×304 pt, vertical
/// span 410.1 pt (Larger Picture, …)` whenever the pad or its span changes, and `keyboard: up, 320 pt
/// tall, its top at 574 pt in the stream screen; the key row ends 10 pt above it, …` each time the
/// software keyboard has moved (its frame is the screen's; `origin` is the stream screen's in the
/// window). Once it has moved (the did-change notification): on fresh simulators the will-change
/// one went unheard now and then. And PhoneKeyboardLift's `keys: …` line each time the rows' places over the
/// keyboard change (`keys: lifted 34 pt, the key row 10 pt above the keyboard at 414, …`).
private struct PhoneConsole: ViewModifier {
    let layout: PhonePortraitLayout
    let lift: PhoneKeyboardLift
    let span: CGFloat
    let video: CGSize
    let origin: CGPoint
    /// Full screen's hidden layout and the swipe in's preview: no trackpad, nothing to say.
    var quiet = false

    func body(content: Content) -> some View {
        content
            .onChange(of: [layout.trackpad.width, layout.trackpad.height, span], initial: true) { _, _ in
                if !quiet { print(trackpadLine) }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidChangeFrameNotification)) { note in
                guard !quiet, let end = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                print(keyboardLine(end))
            }
            .onChange(of: lift.line(video: video)) { _, line in
                if !quiet { print(line) }
            }
    }

    private var trackpadLine: String {
        var line = "trackpad: \(Self.points(layout.trackpad.width))×\(Self.points(layout.trackpad.height)) pt, vertical span "
        line += String(format: "%.1f", span) + " pt"
        if layout.largerPicture {
            let pane = layout.pane(video: video)
            line += " (Larger Picture: the picture \(Self.points(pane.width))×\(Self.points(pane.height))"
            line += " in a room of \(Self.points(layout.picture.width))×\(Self.points(layout.picture.height)))"
        }
        return line
    }

    /// Where the key row and row 1 are as the keyboard's frame lands (PhoneKeyboardLift's, which is the
    /// layout's own while nothing moved; the frame may come before the lift does, `keyboardShown` a moment
    /// later: the `keys: …` line then says where they went).
    private func keyboardLine(_ end: CGRect) -> String {
        let top: CGFloat = end.minY - origin.y
        guard end.height > 0, top < layout.size.height else { return "keyboard: down" }
        let clear: CGFloat = top - lift.keys.maxY
        var line = "keyboard: up, \(Self.points(end.height)) pt tall, its top at \(Self.points(top)) pt in the stream screen; "
        line += "the key row ends \(Self.points(abs(clear))) pt " + (clear >= 0 ? "above" : "under") + " it, "
        line += "row 1 \(Self.points(top - lift.row1.maxY)) pt above it"
        if let planned = layout.keyboard { line += " (Larger Picture, planned for a keyboard of \(Self.points(planned)) pt)" }
        return line
    }

    /// Whole points as whole numbers, anything else to a tenth.
    private static func points(_ value: CGFloat) -> String {
        abs(value - value.rounded()) < 0.01 ? "\(Int(value.rounded()))" : String(format: "%.1f", value)
    }
}
#endif

private extension View {
    /// This view with its top-leading corner at `origin`, in a view the size of the whole screen, so
    /// a transition's anchor is a point of the screen; the room around it takes no touch.
    func placed(at origin: CGPoint, in size: CGSize) -> some View {
        padding(.leading, origin.x)
            .padding(.top, origin.y)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    /// This view at exactly `rect`, in a view the size of the whole screen.
    func placed(_ rect: CGRect, in size: CGSize) -> some View {
        frame(width: rect.width, height: rect.height).placed(at: rect.origin, in: size)
    }

    /// Hidden from VoiceOver and the other assistive technologies while `hidden`, and otherwise as if the
    /// modifier were not there: an `accessibilityHidden(false)` over the window bar shows what its views
    /// hide themselves (MacMenuButton's drawn look, an unlabeled element beside "‹App› menus"). The same
    /// view either way, so what it holds (the thumbnails' scroll, the trackpad) stays. Before iOS 18 (no
    /// `isEnabled:`) nothing: what it hides for, the laptop pose's key row alone (#215), needs the iPhone
    /// Duo's fold, which only iOS 27.1 reports.
    @ViewBuilder func accessibilityHidden(while hidden: Bool) -> some View {
        if #available(iOS 18.0, *) {
            accessibilityHidden(true, isEnabled: hidden)
        } else {
            self
        }
    }
}

// MARK: - Key row

/// A key row cap tints its symbol while pressed or active. For a cap that is held
/// (HeldCap: escape, tab and the arrows) its press is told as it begins and ends (`pressed`, the Button's
/// own pressed state), so its key is down on the Mac from the touch to the release; nil for the other caps.
/// The Button's action (which also ends a press whose end was not told), the Large Content Viewer and the
/// accessibility activation are the Button's, as for every other cap.
private struct KeyCapStyle: ButtonStyle {
    let active: Bool
    let pressed: ((Bool) -> Void)?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(active || configuration.isPressed ? Palette.accent : Palette.text)
            .onChange(of: configuration.isPressed) { _, isPressed in pressed?(isPressed) }
    }
}

/// Draws the current frame whole above the keyboard and reports the full available room for a fitted
/// Mac window. The input view stays in place in the view hierarchy and keeps keyboard focus.
private struct KeyboardClearPicture<Content: View>: View {
    /// Where the picture must end, in the global space; nil while nothing covers it.
    let clearLine: CGFloat?
    let videoSize: CGSize
    let fitsMacWindow: Bool
    let onPanelSize: ((CGSize) -> Void)?
    @ViewBuilder let content: (CGSize) -> Content

    var body: some View {
        GeometryReader { proxy in
            let clearBottom = clearLine.map { $0 - proxy.frame(in: .global).minY }
            let viewport = fitsMacWindow
                ? DuoPosture.pictureRoomAboveKeyboard(pane: proxy.size, clearBottom: clearBottom) : proxy.size
            let fit = DuoPosture.pictureAboveKeyboard(pane: proxy.size, clearBottom: clearBottom, video: videoSize)
                ?? CGRect(origin: .zero, size: proxy.size)
            content(fit.size)
                .position(x: fit.midX, y: fit.midY)
                .animation(.easeOut(duration: 0.25), value: fit)
                .onChange(of: viewport, initial: true) { _, size in onPanelSize?(size) }
        }
    }
}

/// The thin rule between two groups of the key row.
private struct KeyGroupRule: View {
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.16))
            .frame(width: 1, height: 20)
            .accessibilityHidden(true)
    }
}

/// One cap in the key row, as data, so each layout can pick its own set and fold it.
private enum Key {
    /// A key that types itself: its symbol, HID usage and accessibility label.
    case press(String, UInt16, String)
    /// A latching modifier: its symbol, the bit it holds and its name.
    case modifier(String, KeyModifiers, String)
    /// The software keyboard toggle.
    case keyboard
    /// Spotlight on the Mac: always exactly ⌘Space, whatever is latched.
    case spotlight
    /// An editing command with its own modifiers, independent of the latch.
    case command(String, String, EditingShortcut)
    /// One of this device's share switches: Mic, Camera or Flip.
    case toggle(PhoneKeyRow.Toggle)
    /// One of F1 to F12.
    case function(FunctionKey)

    /// Which of the row's groups the cap is in, for the rules between them: escape and tab, the
    /// modifiers, the share switches, the arrows, then delete, return and the editing commands, then F1
    /// to F12. Keyboard and Spotlight stand before the scrolling caps, a rule of their own after them.
    var group: Int {
        switch self {
        case .keyboard, .spotlight: return 0
        case .modifier: return 2
        case .toggle: return 3
        case .command: return 5
        case .function: return 6
        case .press(_, let usage, _):
            switch usage {
            case HIDKey.escape, HIDKey.tab: return 1
            case HIDKey.leftArrow, HIDKey.downArrow, HIDKey.upArrow, HIDKey.rightArrow: return 4
            default: return 5
            }
        }
    }

    #if DEBUG
    /// The symbol `-SillInputTest` finds the cap by.
    var testSymbol: String? {
        switch self {
        case .press(let symbol, _, _), .modifier(let symbol, _, _): return symbol
        case .keyboard, .spotlight, .command, .toggle, .function: return nil
        }
    }
    #endif
}

/// The on-screen Mac keys, shared by the portrait controls and the landscape shortcuts panel.
/// Editing shortcuts follow the existing keys in the scrolling row (the second row in compact halves).
struct KeyRow: View {
    enum Keys { case full, phone }

    let metrics: PortraitMetrics
    let keys: Keys
    @Binding var latched: KeyModifiers
    /// The part of `latched` a use does not spend (ModifierLock).
    @Binding var locked: KeyModifiers
    let keyboardShown: Bool
    @Binding var trackpadVisible: Bool
    let send: (InputEvent) -> Void
    let toggleKeyboard: () -> Void
    /// Spotlight's panel is its own Mac window, so it only shows up in the stream while the whole
    /// desktop is the source. Anywhere else the key would be a cap that does something invisible.
    let showSpotlight: Bool
    /// Mic, Camera and Flip: which are in the row, which are on, and what a tap does (none in the mockups' rows).
    var share = ShareKeys()
    /// Out of sight and touch under another row (the halves' key row while the laptop pose's key row
    /// stands alone above the software keyboard, #215): a cap held as that happens comes up at once, as
    /// it would leaving the screen, not when the finger that held it lifts.
    var hidden: Bool = false
    /// Escape, tab or an arrow held down (HeldCap): its key is down on the Mac until the finger leaves.
    @State private var heldCap = HeldCap()
    /// Hold to Lock Modifiers (Settings › This iPad › Keys; ModifierLock.switchKey): off unless turned on.
    /// Off, the modifiers' caps act on their tap alone, as before the lock, and VoiceOver offers no lock.
    @AppStorage(ModifierLock.switchKey) private var holdToLock = ModifierLock.defaultOn
    /// The fingers on the modifiers' caps (ModifierHold): whether a hold locked, so the action as its finger
    /// lifts is the hold's end and not a tap, each cap on its own.
    @State private var modifierHold = ModifierHold()
    /// Each modifier's hold timer (by its raw value), started as a finger lands on its cap and cancelled as
    /// it leaves: at `ModifierLock.holdSeconds` it locks the modifier, if that finger is still on the cap.
    @State private var lockTimers: [UInt64: Task<Void, Never>] = [:]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Whether escape, tab and the arrows are held from the touch to the release: everywhere but where a
    /// long press shows a cap large (the phone's caps at the accessibility text sizes), so that long press
    /// stays a look, a tap at its release as before, and never a key held down and repeating on the Mac.
    private var capsHold: Bool { !(keys == .phone && dynamicTypeSize.isAccessibilitySize) }
    /// Arrow Keys (Settings › This iPhone › Keys; PhoneKeyRow.arrowKeysKey): off unless turned on. On, a
    /// phone's row adds the four arrows and scrolls; an iPad's rows (`.full`) have them either way.
    @AppStorage(PhoneKeyRow.arrowKeysKey) private var arrowKeys = PhoneKeyRow.arrowKeysDefault
    /// Whether the Mac takes what the function keys' icons show (StreamScreen); else they are the plain F keys.
    @Environment(\.macTakesSpecialKeys) private var macTakesSpecialKeys
    /// Function Keys (PhoneKeyRow.functionKeysKey), and Standard Function Keys under it (FunctionKey.standardKey): both off
    /// unless turned on.
    @AppStorage(PhoneKeyRow.functionKeysKey) private var functionKeys = PhoneKeyRow.functionKeysDefault
    @AppStorage(FunctionKey.standardKey) private var standardFunctionKeys = FunctionKey.standardDefault
    /// The function caps under fingers (FunctionCaps), each one's hold timer, and those a hold has lit.
    @State private var functionCaps = FunctionCaps()
    @State private var functionTimers: [FunctionKey: Task<Void, Never>] = [:]
    @State private var functionsHeld: Set<FunctionKey> = []

    private static let all: [Key] = [
        .press("escape", HIDKey.escape, "Escape"),
        .press("arrow.right.to.line", HIDKey.tab, "Tab"),
        .modifier("control", .control, "Control"),
        .modifier("option", .option, "Option"),
        .modifier("command", .command, "Command"),
        .modifier("shift", .shift, "Shift"),
        .press("chevron.left", HIDKey.leftArrow, "Left arrow"),
        .press("chevron.down", HIDKey.downArrow, "Down arrow"),
        .press("chevron.up", HIDKey.upArrow, "Up arrow"),
        .press("chevron.right", HIDKey.rightArrow, "Right arrow"),
    ]

    private static let editing: [Key] = [
        .press("delete.left", HIDKey.deleteBackward, "Delete"),
        .press("return", HIDKey.returnKey, "Enter"),
        .command("doc.on.doc", "Copy", .copy),
        .command("clipboard", "Paste", .paste),
        .command("selection.pin.in.out", "Select All", .selectAll),
    ]

    private static let functions: [Key] = FunctionKey.allCases.map(Key.function)

    /// The scrolling caps in their order (PhoneKeyRow): escape to shift and the share switches (`leading`), then the
    /// arrows, the editing shortcuts and F1 to F12 (`trailing`). The narrow iPad window's two lines split there.
    private var leading: [Key] { Self.all.prefix(PhoneKeyRow.named) + share.shown.map(Key.toggle) }
    private var trailing: [Key] {
        (keys == .full || arrowKeys ? Array(Self.all.dropFirst(PhoneKeyRow.named)) : []) + Self.editing
            + (functionKeys ? Self.functions : [])
    }
    private var shown: [Key] { leading + trailing }

    var body: some View {
        Group {
            if metrics.splitKeys {
                VStack(alignment: .leading, spacing: metrics.keyRowGap) {
                    primaryStrip(leading)
                        .frame(height: metrics.capHeight)
                    keyStrip(trailing)
                        .frame(height: metrics.capHeight)
                }
            } else {
                primaryStrip(shown)
            }
        }
        // A change to the visible shortcuts can move a cap that is still held.
        .onChange(of: [arrowKeys, showSpotlight, functionKeys, standardFunctionKeys, macTakesSpecialKeys]) { _, _ in
            heldCap.releaseAll().forEach(send); stopFunctions()
        }
        .onChange(of: share.shown) { _, _ in heldCap.releaseAll().forEach(send); stopHolds(); stopFunctions() }
        .padding(.horizontal, 4)
        .frame(height: metrics.keyBlockHeight)
        // One rounded bar of plain symbols, its groups set apart by thin rules, as a keyboard's own
        // shortcuts bar: the same upright and sideways (StreamScreen's shortcuts panel).
        .background {
            let shape = RoundedRectangle(cornerRadius: metrics.capHeight / 2, style: .continuous)
            if #available(iOS 26.0, *) {
                Color.clear.glassEffect(.regular, in: shape)
            } else {
                shape.fill(Palette.bar)
                    .overlay(shape.strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        // Gone from the screen (a turn, the stream's end) with a cap held: no release comes, so it
        // comes up here, and a modifier's hold under way locks nothing; and hidden under the key row
        // alone, whose caps are now the ones to touch.
        .onDisappear { heldCap.releaseAll().forEach(send); stopHolds(); stopFunctions() }
        .onChange(of: hidden) { _, now in if now { heldCap.releaseAll().forEach(send); stopHolds(); stopFunctions() } }
        #if DEBUG
        .onAppear(perform: runInputTest)
        #endif
    }

    /// Local controls and, on the desktop, Spotlight stay visible while the other keys scroll.
    private func primaryStrip(_ caps: [Key]) -> some View {
        HStack(spacing: metrics.keyGap) {
            key(.keyboard)
            if !DuoLayout.phoneArrangement {
                cap("rectangle.bottomthird.inset.filled", active: trackpadVisible,
                    label: trackpadVisible ? "Hide the portrait trackpad" : "Show the portrait trackpad") {
                    trackpadVisible.toggle()
                }
            }
            if keys == .full && showSpotlight {
                key(.spotlight)
            }
            KeyGroupRule()
            keyStrip(caps)
        }
    }

    private func keyStrip(_ caps: [Key]) -> some View {
        // A rule before each cap that starts another group (modifiers, share switches, arrows, editing, functions).
        let rules = Set(caps.indices.dropFirst().filter { caps[$0].group != caps[$0 - 1].group })
        return KeyStrip(count: caps.count, editingStart: caps.firstIndex { $0.group == 5 },
                        arrows: caps.firstIndex { $0.group == 4 }, functions: caps.firstIndex { $0.group == 6 },
                        gap: metrics.keyGap, rules: rules) { index in
            key(caps[index])
        }
    }

    @ViewBuilder private func key(_ key: Key) -> some View {
        switch key {
        case .press(let symbol, let usage, let label):
            cap(symbol, label: label, held: capsHold ? { touch(usage, down: $0) } : nil,
                action: { activate(usage) })
        case .modifier(let symbol, let flag, let label):
            let isLocked = locked.contains(flag)
            let on = latched.contains(flag)
            cap(symbol, active: on, label: ModifierLock.Copy.capLabel(label, latched: on, locked: isLocked),
                largeLabel: label, held: holdToLock && capsHold ? { modifierTouch(flag, down: $0) } : nil,
                action: { tap(key) })
                .overlay(alignment: .topTrailing) {
                    if isLocked {
                        Image(systemName: "lock.fill").font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Palette.accent).offset(x: -2, y: 2)
                            .accessibilityHidden(true).allowsHitTesting(false)
                    }
                }
                .accessibilityActions {
                    if holdToLock && !isLocked { Button(ModifierLock.Copy.lockAction) { lock(flag) } }
                }
        case .keyboard:
            cap("keyboard", active: keyboardShown,
                label: keyboardShown ? "Hide the keyboard" : "Show the keyboard",
                largeLabel: "Keyboard", action: { tap(key) })
        case .spotlight:
            cap(Spotlight.symbol, label: "Open Spotlight on the Mac", largeLabel: "Spotlight", action: { tap(key) })
        case .command(let symbol, let label, _):
            cap(symbol, label: label, action: { tap(key) })
        case .toggle(let toggle):
            toggleCap(toggle)
        case .function(let function):
            functionCap(function)
        }
    }

    /// Mic or Camera: this device's Share Microphone or Share Camera, lit while it is on. Its state is the switch's alone, in
    /// the row's own colours: that the Mac uses it now is iOS's dot to say (Noah, 2026-12-23). A tap turns the switch, as in
    /// Settings; it sends the Mac no key and leaves what is latched as it is. Flip is a button, never lit: Camera: Front | Back,
    /// the other one; grey, with no press, while Share Camera is off (PhoneKeyRow.live), its place in the row the same.
    private func toggleCap(_ toggle: PhoneKeyRow.Toggle) -> some View {
        let on = share.on.contains(toggle), live = share.live(toggle)
        return cap(ShareKeys.symbol(toggle, on: on), active: on, label: share.label(toggle),
                   largeLabel: PhoneKeyRow.Copy.word(toggle), action: { share.tap(toggle) })
        .opacity(live ? 1 : TextScaleControl.unavailableOpacity)     // as Aa while nothing streams that it could size
        .disabled(!live)     // VoiceOver: "dimmed"
        .accessibilityHint(live ? "" : PhoneKeyRow.Copy.flipWaits)
        .accessibilityAddTraits(toggle == .flip ? [] : .isToggle)
        .accessibilityValue(share.value(toggle))
        .accessibilityInputLabels([share.label(toggle), PhoneKeyRow.Copy.word(toggle)])
    }

    // MARK: F1 to F12

    /// One of F1 to F12: its icon over its name, the brighter of the two what a tap presses (FunctionKey.presses). Held, the
    /// cap lights as the other one goes out.
    private func functionCap(_ key: FunctionKey) -> some View {
        let presses = FunctionKey.presses(macTakes: macTakesSpecialKeys, standard: standardFunctionKeys)
        let lit = functionsHeld.contains(key)
        return cap(active: lit, label: key.label(tap: presses.tap), largeLabel: "\(key.name), \(key.action)",
                   held: capsHold ? { functionTouch(key, presses, down: $0) } : nil,
                   action: { functionActivated(key, presses) }) {
            FunctionCapFace(key: key, tap: presses.tap, lit: lit)
        }
        .accessibilityActions {
            if let other = presses.hold {
                Button(key.otherAction(other)) { sendFunction(FunctionCaps.press(key, other, latched: latched)) }
            }
        }
    }

    /// A finger landed on a function cap, or left it (FunctionCaps): landed, its hold's timer starts. For a Mac that takes
    /// only the plain F keys, the cap is escape's: its key down as long as the finger is on it.
    private func functionTouch(_ key: FunctionKey, _ presses: (tap: FunctionKey.Press, hold: FunctionKey.Press?), down: Bool) {
        guard let hold = presses.hold else { touch(key.usage, down: down); return }
        functionTimers[key]?.cancel()
        functionTimers[key] = nil
        guard down else {
            let ups = functionCaps.touchUp(key, at: ProcessInfo.processInfo.systemUptime)
            note("\(key.name)'s press ended", ups)
            ups.forEach(send)
            functionsHeld.remove(key)
            return
        }
        let touch = functionCaps.touchDown(key)
        note("\(key.name)'s press began")
        functionTimers[key] = Task { @MainActor in
            try? await Task.sleep(for: .seconds(FunctionCaps.holdSeconds))
            guard !Task.isCancelled, let events = functionCaps.holdElapsed(key, touch: touch, press: hold, latched: latched) else { return }
            functionsHeld.insert(key)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()     // an iPhone's, as a modifier's lock has it
            note("\(key.name) held", events)
            sendFunction(events)
        }
    }

    /// A function cap's own action: a tap, or the end of a hold (FunctionCaps.activated).
    private func functionActivated(_ key: FunctionKey, _ presses: (tap: FunctionKey.Press, hold: FunctionKey.Press?)) {
        guard presses.hold != nil else { activate(key.usage); return }
        functionsHeld.remove(key)
        let events = functionCaps.activated(key, press: presses.tap, latched: latched, at: ProcessInfo.processInfo.systemUptime)
        note("\(key.name)'s action", events)
        sendFunction(events)
    }

    private func sendFunction(_ events: [InputEvent]) {
        events.forEach(send)
        if FunctionCaps.spendsLatch(events) { spendLatch() }
    }

    /// Every hold on a function cap stopped, and an F key one has down let go.
    private func stopFunctions() {
        functionTimers.values.forEach { $0.cancel() }
        functionTimers = [:]
        functionsHeld = []
        functionCaps.releaseAll().forEach(send)
    }

    /// A finger landed on escape, tab or an arrow, or left it (HeldCap): its key down with what is
    /// latched, which is spent, or its key up.
    private func touch(_ usage: UInt16, down: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        guard down else {
            let ups = heldCap.touchUp(usage, at: now)
            note("key \(usage)'s press ended", ups)
            ups.forEach(send)
            return
        }
        let events = heldCap.touchDown(usage, latched: latched, at: now)
        note("key \(usage)'s press began", events)
        events.forEach(send)
        if HeldCap.spendsLatch(events) { spendLatch() }
    }

    /// Escape's, tab's or an arrow's action: nothing after a finger's touch (its key went down and up
    /// with it; or its up, if the press's end was not told yet); from a quick tap in a row that slides, whose
    /// press is told after it (`HeldCap.latePress`), from VoiceOver, Switch Control, Voice Control or a
    /// keyboard, or where the caps do not hold (`capsHold`), the whole press, as `tap`.
    private func activate(_ usage: UInt16) {
        let events = heldCap.activated(usage, latched: latched, at: ProcessInfo.processInfo.systemUptime)
        note("key \(usage)'s action", events)
        events.forEach(send)
        if HeldCap.spendsLatch(events) { spendLatch() }
    }

    /// DEBUG `-SillKeyRowLog 1`: a console line for each thing a held cap is told (its press begun, its press ended, its
    /// action), in the order told, with what is latched and locked then and what the cap sends for it.
    private func note(_ told: @autoclosure () -> String, _ events: [InputEvent] = []) {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "SillKeyRowLog") else { return }
        let sent = events.map { event -> String in
            switch event {
            case .key(let usage, let down, let modifiers): return "\(usage)\(down ? "↓" : "↑")/\(modifiers)"
            case .specialKey(let name, let modifiers): return "\(name)/\(modifiers)"
            default: return "?"
            }
        }
        print(String(format: "keyrow: %.3f ", ProcessInfo.processInfo.systemUptime) + told()
              + "; latched \(latched.rawValue), locked \(locked.rawValue); sends [\(sent.joined(separator: " "))]")
        #endif
    }

    /// What a tap on each cap does (escape, tab and the arrows: a whole press at once, as an assistive
    /// technology's activation sends it).
    private func tap(_ key: Key) {
        switch key {
        case .press(_, let usage, _):
            press(usage)
        case .modifier(_, let flag, _):
            // The release after a hold that locked the cap is the hold's own, not a tap (ModifierHold).
            let isTap = modifierHold.activated(flag, at: ProcessInfo.processInfo.systemUptime)
            note("modifier \(flag.rawValue)'s action, " + (isTap ? "a tap" : "its hold's end"))
            guard isTap else { return }
            (latched, locked) = ModifierLock.tapped(flag, latched: latched, locked: locked)
        case .keyboard:
            toggleKeyboard()
        case .spotlight:
            // Latched modifiers do not join ⌘Space, but the tap still spends them.
            Spotlight.press(send: send)
            spendLatch()
        case .command(_, _, let shortcut):
            shortcut.events.forEach(send)
            spendLatch()
        case .toggle(let toggle):
            share.tap(toggle)
        case .function(let function):
            functionActivated(function, FunctionKey.presses(macTakes: macTakesSpecialKeys, standard: standardFunctionKeys))
        }
    }

    // MARK: Caps

    /// The phone can show the key's name on a long press at accessibility text sizes.
    private func cap(_ symbol: String, active: Bool = false, label: String, largeLabel: String? = nil,
                     held: ((Bool) -> Void)? = nil, action: @escaping () -> Void) -> some View {
        cap(active: active, label: label, largeLabel: largeLabel, held: held, action: action) {
            Image(systemName: symbol).font(.system(size: 18, weight: .regular))
        }
    }

    /// A cap with a face of its own: a function key's icon over its name.
    @ViewBuilder
    private func cap(active: Bool, label: String, largeLabel: String?, held: ((Bool) -> Void)?,
                     action: @escaping () -> Void, @ViewBuilder face: () -> some View) -> some View {
        let button = Button(action: action) {
            face()
                .frame(width: PhoneKeyRow.capSide, height: PhoneKeyRow.capSide)
                .contentShape(Rectangle())
        }
        .buttonStyle(KeyCapStyle(active: active, pressed: held))
        .accessibilityLabel(label)
        if keys == .phone {
            button.accessibilityShowsLargeContentViewer { Text(largeLabel ?? label) }
        } else {
            button
        }
    }

    private func modifierTouch(_ flag: KeyModifiers, down: Bool) {
        lockTimers[flag.rawValue]?.cancel()
        lockTimers[flag.rawValue] = nil
        guard down else {
            modifierHold.touchUp(flag, at: ProcessInfo.processInfo.systemUptime)
            note("modifier \(flag.rawValue)'s press ended")
            return
        }
        let touch = modifierHold.touchDown(flag)
        note("modifier \(flag.rawValue)'s press began")
        lockTimers[flag.rawValue] = Task { @MainActor in
            try? await Task.sleep(for: .seconds(ModifierLock.holdSeconds))
            guard !Task.isCancelled, modifierHold.holdElapsed(flag, touch: touch) else { return }
            lock(flag)
        }
    }

    /// Every hold under way stopped (the row gone from the screen, or hidden under the row alone): none
    /// locks, and a finger still on a cap there is no longer one this row hears lift.
    private func stopHolds() {
        lockTimers.values.forEach { $0.cancel() }
        lockTimers = [:]
        modifierHold = ModifierHold()
    }

    /// `flag` locked, with a tap of the Taptic Engine where there is one (an iPhone's) the first time.
    private func lock(_ flag: KeyModifiers) {
        if !locked.contains(flag) { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        (latched, locked) = ModifierLock.held(flag, latched: latched, locked: locked)
        note("modifier \(flag.rawValue) locks")
    }

    /// escape, tab and the arrows: down and up, carrying whatever is latched, and the latch is
    /// spent — ⌥← is one tap on opt then one on the left arrow.
    private func press(_ usage: UInt16) {
        KeyChord.press(usage, with: latched).forEach(send)
        spendLatch()
    }

    /// A key has used what is latched: a tapped modifier is gone, a locked one stays (ModifierLock).
    private func spendLatch() { latched = ModifierLock.spent(locked: locked) }

    #if DEBUG
    /// DEBUG `-SillInputTest 1` (ContentView's contract), the key row's half: once per launch, taps
    /// cmd, esc, shift and ctrl through `tap`, as the caps do, 1.0, 1.4, 1.8 and 2.0 s after the row
    /// shows: ⌘esc goes out and spends the ⌘ latch, and shift and ctrl stay latched for the
    /// trackpad's tap (TrackpadSurface's half).
    private func runInputTest() {
        guard InputTest.claim("key row") else { return }
        for (time, title, symbol) in [(1.0, "cmd", "command"), (1.4, "esc", "escape"), (1.8, "shift", "shift"), (2.0, "ctrl", "control")] {
            DispatchQueue.main.asyncAfter(deadline: .now() + time) {
                guard let key = shown.first(where: { $0.testSymbol == symbol }) else {
                    print("input test: no \(title) cap in this key row"); return
                }
                tap(key)
                print("input test: the key row's \(title) tapped; latched now " + InputTest.describe(latched))
            }
        }
    }
    #endif
}

/// Where the Keyboard toggle is, in the stream screen's space (TourSpace), for the clipboard's chip to keep
/// clear of it (DuoPosture.clipboardChipMaxWidth); nil while it is not shown.
struct KeyboardToggleFrameKey: PreferenceKey {
    static let defaultValue: CGRect? = nil
    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) { value = nextValue() ?? value }
}

private struct KeyboardToggleFrame: View {
    var body: some View {
        GeometryReader { g in Color.clear.preference(key: KeyboardToggleFrameKey.self, value: g.frame(in: .named(TourSpace.name))) }
    }
}

/// A scrolling row that keeps the original keys at the leading edge and shows part of the next cap.
/// VoiceOver actions jump to a group of keys without requiring a horizontal swipe.
private struct KeyStrip<Cap: View>: View {
    let count: Int
    let editingStart: Int?
    let arrows: Int?
    /// F1's place, while Function Keys is on.
    let functions: Int?
    let gap: CGFloat
    /// The caps a group starts at, a rule in the gap before each.
    var rules: Set<Int> = []
    @ViewBuilder let cap: (Int) -> Cap

    /// How far the row has scrolled from its start: 0 at rest.
    @State private var scrolled: CGFloat = 0
    /// The first cap of the group requested by a VoiceOver action.
    @AccessibilityFocusState private var focus: Int?

    /// The scroll view's own space, which the caps' place is read in (computed: a generic type stores none).
    private static var space: String { "keyStrip" }

    var body: some View {
        GeometryReader { geo in
            let strip = PhoneKeyRow.Strip(rowWidth: geo.size.width, gap: gap, count: count)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: gap) {
                        ForEach(0..<count, id: \.self) { index in
                            cap(index)
                                // In the gap, so the caps keep their places (PhoneKeyRow.Strip's sums).
                                .overlay(alignment: .leading) {
                                    if rules.contains(index) { KeyGroupRule().offset(x: -(gap + 1) / 2) }
                                }
                                .accessibilityFocused($focus, equals: index)
                                .accessibilityActions {
                                    if let editingStart {
                                        Button("Show Editing Shortcuts") { moveFocus(to: editingStart, using: proxy) }
                                    }
                                    if let functions {
                                        Button(PhoneKeyRow.Copy.showFunctions) { moveFocus(to: functions, using: proxy) }
                                    }
                                    if let arrows, arrows > 0 {
                                        let afterModifiers = index >= arrows
                                        Button(PhoneKeyRow.Copy.scrollAction(atEnd: afterModifiers)) {
                                            moveFocus(to: PhoneKeyRow.voiceOverFocus(atEnd: afterModifiers, arrows: arrows), using: proxy)
                                        }
                                    } else if index != 0 {
                                        Button("Show the first keys") { moveFocus(to: 0, using: proxy) }
                                    }
                                }
                                .id(index)
                        }
                    }
                    .scrollTargetLayout()
                    .onGeometryChange(for: CGFloat.self, of: { -$0.frame(in: .named(Self.space)).minX },
                                      action: { scrolled = $0 })
                }
                .coordinateSpace(name: Self.space)
                .scrollTargetBehavior(.viewAligned)
                .mask(fade(strip))
                #if DEBUG
                .onAppear {
                    guard UserDefaults.standard.string(forKey: "SillKeyScroll") == "end", editingStart != nil else { return }
                    let last = arrows.map { $0 + PhoneKeyRow.arrows - 1 } ?? count - 1
                    DispatchQueue.main.async { proxy.scrollTo(last, anchor: .trailing) }
                }
                #endif
            }
        }
        .frame(maxWidth: PhoneKeyRow.Strip.contentWidth(count: count, gap: gap))
        .frame(height: PhoneKeyRow.capSide)
    }

    private func moveFocus(to index: Int, using proxy: ScrollViewProxy) {
        proxy.scrollTo(index, anchor: .leading)
        focus = index
    }

    /// Clear at an edge with caps past it (PhoneKeyRow.Strip), over the cut cap and the gap before it.
    private func fade(_ strip: PhoneKeyRow.Strip) -> LinearGradient {
        let span = strip.fadeShare
        var stops: [Gradient.Stop] = strip.fadesLeading(scrolled: scrolled)
            ? [.init(color: .clear, location: 0), .init(color: .black, location: span)]
            : [.init(color: .black, location: 0)]
        stops += !strip.atEnd(scrolled: scrolled)
            ? [.init(color: .black, location: 1 - span), .init(color: .clear, location: 1)]
            : [.init(color: .black, location: 1)]
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }
}
