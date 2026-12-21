//
//  SeedTruckApp.swift
//  SeedTruck (macOS)
//
//  Created by Eduardo Almeida on 06/09/2020.
//

import SwiftUI

struct ImportCommandActions {

    let openTorrentFile: () -> Void
    let openMagnetLink: () -> Void
}

private struct ImportCommandActionsKey: FocusedValueKey {

    typealias Value = ImportCommandActions
}

struct TorrentCommandActions {

    let canStart: Bool
    let canPause: Bool
    let canRemove: Bool
    let start: () -> Void
    let pause: () -> Void
    let remove: (RemoteTorrent.RemovalPolicy) -> Void
}

private struct TorrentCommandActionsKey: FocusedValueKey {

    typealias Value = TorrentCommandActions
}

struct ServerCommandActions {

    let servers: [Server]
    let selectedServerID: UUID?
    let select: (Server) -> Void
}

private struct ServerCommandActionsKey: FocusedValueKey {

    typealias Value = ServerCommandActions
}

extension FocusedValues {

    var importCommandActions: ImportCommandActions? {
        get { self[ImportCommandActionsKey.self] }
        set { self[ImportCommandActionsKey.self] = newValue }
    }

    var torrentCommandActions: TorrentCommandActions? {
        get { self[TorrentCommandActionsKey.self] }
        set { self[TorrentCommandActionsKey.self] = newValue }
    }

    var serverCommandActions: ServerCommandActions? {
        get { self[ServerCommandActionsKey.self] }
        set { self[ServerCommandActionsKey.self] = newValue }
    }
}

private struct FileCommands: Commands {

    @FocusedValue(\.importCommandActions) private var actions

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Open Torrent File...") {
                actions?.openTorrentFile()
            }
            .keyboardShortcut("o")
            .disabled(actions == nil)

            Button("Open Link...") {
                actions?.openMagnetLink()
            }
            .keyboardShortcut("u")
            .disabled(actions == nil)
        }
    }
}

private struct TorrentCommands: Commands {

    @FocusedValue(\.torrentCommandActions) private var actions

    var body: some Commands {
        CommandMenu("Torrent") {
            Button("Start") {
                actions?.start()
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])
            .disabled(actions?.canStart != true)

            Button("Pause") {
                actions?.pause()
            }
            .keyboardShortcut("p", modifiers: [.command, .shift])
            .disabled(actions?.canPause != true)

            Divider()

            Button("Remove Torrent…") {
                actions?.remove(.keepLocalData)
            }
            .keyboardShortcut(.delete, modifiers: .command)
            .disabled(actions?.canRemove != true)

            Button("Remove Torrent and Delete Files…") {
                actions?.remove(.deleteLocalData)
            }
            .keyboardShortcut(.delete, modifiers: [.command, .option])
            .disabled(actions?.canRemove != true)
        }
    }
}

private struct ServerCommands: Commands {

    @ObservedObject var serverRepository: ServerRepository
    @FocusedValue(\.serverCommandActions) private var actions

    var body: some Commands {
        CommandMenu("Server") {
            let servers = serverRepository.servers

            if servers.isEmpty {
                Text("No Servers")
            } else {
                ForEach(Array(servers.prefix(9).enumerated()), id: \.element.id) { index, server in
                    Button {
                        actions?.select(server)
                    } label: {
                        label(for: server, selectedID: actions?.selectedServerID)
                    }
                    .keyboardShortcut(
                        KeyEquivalent(Character(String(index + 1))),
                        modifiers: .command
                    )
                    .disabled(actions == nil)
                }

                ForEach(servers.dropFirst(9), id: \.id) { server in
                    Button {
                        actions?.select(server)
                    } label: {
                        label(for: server, selectedID: actions?.selectedServerID)
                    }
                    .disabled(actions == nil)
                }
            }
        }
    }

    @ViewBuilder
    private func label(for server: Server, selectedID: UUID?) -> some View {
        if server.id == selectedID {
            Label(server.name, systemImage: "checkmark")
        } else {
            Text(server.name)
        }
    }
}

@main struct SeedTruckApp: App {

    @Environment(\.scenePhase) private var scenePhase
    
    @AppStorage(Constants.StorageKeys.appIcon) private var appIcon = AppIconOption.default
    @StateObject private var serverRepository = ServerRepository()
    
    #if DEBUG
    init() {
        Showcase.applyAppearance()
    }
    #endif
    
    @SceneBuilder
    var body: some Scene {
        //
        //  Main Window
        //
        
        Window("SeedTruck", id: "main") {
            MainView()
                .frame(minWidth: 700)
                .serverStoreErrorAlert()
                .environmentObject(serverRepository)
                .onAppear {
                    appIcon.applyToDock()
                    serverRepository.refresh()
                }
                #if DEBUG
                .task {
                    await Showcase.start()
                }
                #endif
        }
        .defaultSize(width: 850, height: 600)
        .commands {
            FileCommands()
            TorrentCommands()
            ServerCommands(serverRepository: serverRepository)
            CommandGroup(replacing: .help) {
                Link("Help Center", destination: SeedTruckSupportLinks.helpCenterURL)
                Link(
                    "Submit a Support Request",
                    destination: SeedTruckSupportLinks.supportTicketURL(
                        platformIdentifier: SeedTruckSupportLinks.currentPlatformIdentifier
                    )
                )
                Link("Privacy Policy", destination: SeedTruckSupportLinks.privacyPolicyURL)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                serverRepository.refresh()
            }
        }
        
        //
        //  Settings
        //
        
        Settings {
            SettingsView()
                .serverStoreErrorAlert()
                .environmentObject(serverRepository)
                .onAppear {
                    serverRepository.refresh()
                }
        }
    }
}
