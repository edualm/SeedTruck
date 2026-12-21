//
//  AddMagnetView.swift
//  SeedTruck
//
//  Created by Eduardo Almeida on 24/08/2020.
//

import SwiftUI

struct TorrentImportActionBar<Status: View, PrimaryLabel: View>: View {

    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// One line of the buttons' body text. Labels are pinned to it so an icon or progress indicator can't make a
    /// button taller, which would also make the bar jump when a label changes.
    @ScaledMetric(relativeTo: .body) private var labelHeight: CGFloat = 22
    /// Wide enough that "Proceed" changing to "Checking…" doesn't resize the buttons in a regular-width layout.
    @ScaledMetric(relativeTo: .body) private var minimumButtonWidth: CGFloat = 160
    #endif

    let cancelAction: () -> Void
    let primaryAction: () -> Void
    let cancelDisabled: Bool
    let primaryDisabled: Bool
    let cancelAccessibilityIdentifier: String
    let primaryAccessibilityIdentifier: String

    private let status: Status
    private let primaryLabel: PrimaryLabel

    init(
        cancelAction: @escaping () -> Void,
        primaryAction: @escaping () -> Void,
        cancelDisabled: Bool = false,
        primaryDisabled: Bool,
        cancelAccessibilityIdentifier: String,
        primaryAccessibilityIdentifier: String,
        @ViewBuilder status: () -> Status,
        @ViewBuilder primaryLabel: () -> PrimaryLabel
    ) {
        self.cancelAction = cancelAction
        self.primaryAction = primaryAction
        self.cancelDisabled = cancelDisabled
        self.primaryDisabled = primaryDisabled
        self.cancelAccessibilityIdentifier = cancelAccessibilityIdentifier
        self.primaryAccessibilityIdentifier = primaryAccessibilityIdentifier
        self.status = status()
        self.primaryLabel = primaryLabel()
    }

    private var expandsButtons: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact
        #else
        false
        #endif
    }

    private var horizontalPadding: CGFloat {
        #if os(macOS)
        24
        #else
        16
        #endif
    }

    private var verticalPadding: CGFloat {
        #if os(macOS)
        14
        #else
        12
        #endif
    }

    private var cancelButton: some View {
        Button(action: cancelAction) {
            Text("Cancel")
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                #if os(iOS)
                .frame(maxWidth: .infinity)
                .frame(height: labelHeight)
                #else
                .fixedSize(horizontal: true, vertical: false)
                #endif
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .keyboardShortcut(.cancelAction)
        .disabled(cancelDisabled)
        .accessibilityIdentifier(cancelAccessibilityIdentifier)
    }

    private var primaryButton: some View {
        Button(action: primaryAction) {
            primaryLabel
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                #if os(iOS)
                .frame(maxWidth: .infinity)
                .frame(height: labelHeight)
                #else
                .frame(minWidth: 140)
                .fixedSize(horizontal: true, vertical: false)
                #endif
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .keyboardShortcut(.defaultAction)
        .disabled(primaryDisabled)
        .accessibilityIdentifier(primaryAccessibilityIdentifier)
    }

    @ViewBuilder
    private var actionButtons: some View {
        #if os(iOS)
        if expandsButtons {
            // Side by side when both labels fit at full size; otherwise, as with large accessibility text sizes,
            // stacked at full width rather than truncated.
            ViewThatFits(in: .horizontal) {
                EqualSizeButtonsLayout(spacing: 12, fillsWidth: true, minimumItemWidth: 0) {
                    cancelButton
                    primaryButton
                }

                VStack(spacing: 12) {
                    primaryButton
                    cancelButton
                }
            }
            .frame(maxWidth: .infinity)
        } else {
            EqualSizeButtonsLayout(spacing: 12, fillsWidth: false, minimumItemWidth: minimumButtonWidth) {
                cancelButton
                primaryButton
            }
            .layoutPriority(1)
        }
        #else
        HStack(spacing: 12) {
            cancelButton
            primaryButton
        }
        .layoutPriority(1)
        #endif
    }

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            if expandsButtons {
                VStack(alignment: .leading, spacing: 12) {
                    status
                    actionButtons
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) {
                        status
                        Spacer(minLength: 12)
                        actionButtons
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        status
                        HStack {
                            Spacer(minLength: 0)
                            actionButtons
                        }
                    }
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, verticalPadding)
            }
        }
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}

#if os(iOS)
/// Places buttons side by side at one shared width and height, so a longer label can't make one button bigger
/// than the other.
private struct EqualSizeButtonsLayout: Layout {

    let spacing: CGFloat
    /// Fills the proposed width. Otherwise each button is as wide as the widest label needs, and at least
    /// `minimumItemWidth`. Either way, the ideal size is that natural width, so `ViewThatFits` can tell
    /// whether the labels fit side by side.
    let fillsWidth: Bool
    let minimumItemWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else {
            return .zero
        }

        let itemWidth = itemWidth(for: proposal.width, subviews: subviews)
        let height = subviews
            .map { $0.sizeThatFits(.init(width: itemWidth, height: nil)).height }
            .max() ?? 0
        return CGSize(width: totalWidth(itemWidth: itemWidth, count: subviews.count), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else {
            return
        }

        let count = CGFloat(subviews.count)
        let itemWidth = max(0, (bounds.width - spacing * (count - 1)) / count)
        var x = bounds.minX
        for subview in subviews {
            subview.place(
                at: CGPoint(x: x, y: bounds.minY),
                anchor: .topLeading,
                proposal: .init(width: itemWidth, height: bounds.height)
            )
            x += itemWidth + spacing
        }
    }

    private func itemWidth(for proposedWidth: CGFloat?, subviews: Subviews) -> CGFloat {
        let count = CGFloat(subviews.count)
        if fillsWidth, let proposedWidth, proposedWidth.isFinite {
            return max(0, (proposedWidth - spacing * (count - 1)) / count)
        }

        let widestIdealWidth = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        return max(widestIdealWidth, minimumItemWidth)
    }

    private func totalWidth(itemWidth: CGFloat, count: Int) -> CGFloat {
        itemWidth * CGFloat(count) + spacing * CGFloat(count - 1)
    }
}
#endif

struct AddMagnetView: View {
    
    @Environment(\.presentationMode) private var presentation
    
    @State private var magnetLink: String = ""
    @State private var navigationLinkActive = false
    @State private var validationErrorMessage: String?
    @State private var validatedTorrent: LocalTorrent?
    @State private var importTask: Task<Void, Never>?
    
    @Binding var server: Server?
    
    private var isImporting: Bool {
        importTask != nil
    }

    private var canProceed: Bool {
        !isImporting && !magnetLink.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var baseMagnetTextField: some View {
        TextField("magnet:?xt=… or https://…", text: $magnetLink)
            .textFieldStyle(.plain)
            .disabled(isImporting)
            .onSubmit {
                if canProceed {
                    proceed()
                }
            }
            .onChange(of: magnetLink) {
                validationErrorMessage = nil
            }
            .accessibilityLabel("Torrent Link")
            .accessibilityHint("Paste a magnet link or a link to a .torrent file")
            .accessibilityIdentifier("magnet-link-input")
    }

    private var pasteButton: some View {
        PasteButton(payloadType: String.self) { strings in
            guard let link = strings.first else {
                return
            }

            Task { @MainActor in
                guard !isImporting else {
                    return
                }

                magnetLink = link.trimmingCharacters(in: .whitespacesAndNewlines)
                proceed()
            }
        }
        .labelStyle(.iconOnly)
        .buttonBorderShape(.capsule)
        .disabled(isImporting)
        .accessibilityIdentifier("magnet-paste")
    }

    @ViewBuilder
    private var magnetTextField: some View {
        #if os(iOS)
        baseMagnetTextField
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(.URL)
            .submitLabel(.continue)
        #else
        baseMagnetTextField
        #endif
    }

    private var entryCard: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(spacing: 12) {
                Image(systemName: "link.badge.plus")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 64, height: 64)
                    .background(
                        Color.accentColor.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 18)
                    )
                    .accessibilityHidden(true)

                Text("Paste a Link")
                    .font(.title2.weight(.semibold))

                Text("SeedTruck will validate the link before you choose where to download it.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Text("Link")
                    .font(.headline)

                HStack(spacing: 10) {
                    Image(systemName: "link")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                    magnetTextField

                    pasteButton
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    Color.primary.opacity(0.045),
                    in: RoundedRectangle(cornerRadius: 12)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            validationErrorMessage == nil
                                ? Color.secondary.opacity(0.2)
                                : Color.red,
                            lineWidth: 1
                        )
                }

                if let validationErrorMessage {
                    Label(validationErrorMessage, systemImage: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("magnet-validation-error")
                } else {
                    Text("Magnet links and links to .torrent files both work. Linked torrent files are read directly, without saving them to your device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(24)
        .background(
            Color.secondary.opacity(0.06),
            in: RoundedRectangle(cornerRadius: 22)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.secondary.opacity(0.14), lineWidth: 1)
        }
    }

    private var innerBody: some View {
        ScrollView {
            entryCard
                .frame(maxWidth: 560)
                .padding(24)
                .frame(maxWidth: .infinity)
        }
    }

    private var actionBar: some View {
        TorrentImportActionBar(
            cancelAction: {
                importTask?.cancel()
                presentation.wrappedValue.dismiss()
            },
            primaryAction: proceed,
            primaryDisabled: !canProceed,
            cancelAccessibilityIdentifier: "magnet-cancel",
            primaryAccessibilityIdentifier: "magnet-proceed"
        ) {
            EmptyView()
        } primaryLabel: {
            if isImporting {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                        #if os(iOS)
                        .tint(.white)
                        #endif
                        .accessibilityHidden(true)
                    Text("Checking…")
                }
            } else {
                Label("Proceed", systemImage: "arrow.right")
            }
        }
    }

    @ViewBuilder
    private var torrentHandlerDestination: some View {
        if let validatedTorrent {
            TorrentHandlerView(
                torrent: validatedTorrent,
                server: server,
                dismissHandler: {
                    presentation.wrappedValue.dismiss()
                }
            )
        }
    }

    @ViewBuilder
    private var navigationContent: some View {
        innerBody
            .safeAreaInset(edge: .bottom, spacing: 0) {
                actionBar
            }
            .navigationTitle("Add from Link")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationDestination(isPresented: $navigationLinkActive) {
                torrentHandlerDestination
            }
            .onDisappear {
                importTask?.cancel()
            }
    }

    private func proceed() {
        guard importTask == nil else {
            return
        }

        let link = magnetLink
        validationErrorMessage = nil
        importTask = Task {
            defer { importTask = nil }

            do {
                let torrent = try await LocalTorrent.importing(link: link)
                try Task.checkCancellation()
                validatedTorrent = torrent
                navigationLinkActive = true
            } catch is CancellationError {
                return
            } catch {
                validationErrorMessage = error.localizedDescription
            }
        }
    }
    
    @ViewBuilder
    var body: some View {
        NavigationStack {
            #if os(macOS)
            navigationContent
                .frame(minWidth: 500, idealWidth: 560, maxWidth: 640,
                       minHeight: 400, idealHeight: 500, maxHeight: 700)
            #else
            navigationContent
            #endif
        }
    }
}

struct AddMagnetView_Previews: PreviewProvider {
    
    static var previews: some View {
        AddMagnetView(server: .constant(PreviewMockData.server))
            .environmentObject(PreviewMockData.serverRepository)
    }
}

#if os(iOS)
struct AddMagnetView_iPad_Previews: PreviewProvider {

    static var previews: some View {
        AddMagnetView(server: .constant(PreviewMockData.server))
            .environmentObject(PreviewMockData.serverRepository)
            .previewDevice(PreviewDevice(rawValue: "iPad Air 13-inch (M4)"))
            .previewDisplayName("iPad")
    }
}
#endif
