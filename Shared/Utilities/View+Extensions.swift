//
//  View+Extensions.swift
//  SeedTruck
//
//  Created by Eduardo Almeida on 13/12/2020.
//

import SwiftUI

private struct Center: ViewModifier {
    
    func body(content: Content) -> some View {
        HStack {
            Spacer()
            content
            Spacer()
        }
    }
}

private struct ServerStoreErrorAlert: ViewModifier {

    @EnvironmentObject private var repository: ServerRepository

    func body(content: Content) -> some View {
        content
            .alert(
                "Unable to Save Data",
                isPresented: Binding(
                    get: { repository.errorMessage != nil },
                    set: { if !$0 { repository.errorMessage = nil } }
                )
            ) {
                Button("OK") {
                    repository.errorMessage = nil
                }
            } message: {
                Text(repository.errorMessage ?? "The server store is unavailable.")
            }
    }
}

private struct TorrentRemovalConfirmationAlert: ViewModifier {

    @Binding var confirmation: TorrentRemovalConfirmation?
    let onConfirm: (TorrentRemovalConfirmation) -> Void

    func body(content: Content) -> some View {
        content
            .alert(
                confirmation?.title ?? "",
                isPresented: Binding(
                    get: { confirmation != nil },
                    set: { if !$0 { confirmation = nil } }
                ),
                presenting: confirmation
            ) { confirmation in
                Button(confirmation.confirmButtonTitle, role: .destructive) {
                    onConfirm(confirmation)
                }
                Button("Cancel", role: .cancel) {}
            } message: { confirmation in
                Text(confirmation.message)
            }
    }
}

extension View {
    
    func centered() -> some View {
        self.modifier(Center())
    }

    func serverStoreErrorAlert() -> some View {
        modifier(ServerStoreErrorAlert())
    }

    /// Asks the user to confirm a torrent removal before `onConfirm` runs.
    func torrentRemovalConfirmation(
        _ confirmation: Binding<TorrentRemovalConfirmation?>,
        onConfirm: @escaping (TorrentRemovalConfirmation) -> Void
    ) -> some View {
        modifier(TorrentRemovalConfirmationAlert(confirmation: confirmation, onConfirm: onConfirm))
    }
}
