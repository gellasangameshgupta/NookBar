import SwiftUI

struct SettingsView: View {
    @ObservedObject var preferences: AppPreferences
    @State private var availableDisplays: [DisplayOption] = []

    var body: some View {
        Form {
            Section("NookBar") {
                Text("NookBar is ready at the top edge of your screen.")
                    .font(.headline)
                Text("Hover or click the compact surface to open it.")
                    .foregroundStyle(.secondary)
            }

            Section("Appearance") {
                Toggle(
                    "Expand on hover",
                    isOn: Binding(
                        get: { preferences.expandsOnHover },
                        set: preferences.setExpandsOnHover
                    )
                )

                if preferences.expandsOnHover {
                    Slider(
                        value: Binding(
                            get: { preferences.hoverOpenDelay },
                            set: preferences.setHoverOpenDelay
                        ),
                        in: 0...1,
                        step: 0.1
                    ) {
                        Text("Hover delay")
                    } minimumValueLabel: {
                        Text("0 s")
                    } maximumValueLabel: {
                        Text("1 s")
                    }

                    Text("Opens after \(preferences.hoverOpenDelay, format: .number.precision(.fractionLength(1))) s")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Features") {
                Toggle(
                    "Show Calendar Today",
                    isOn: Binding(
                        get: { preferences.calendarTodayEnabled },
                        set: preferences.setCalendarTodayEnabled
                    )
                )

                Toggle(
                    "Enable Camera Mirror",
                    isOn: Binding(
                        get: { preferences.cameraMirrorEnabled },
                        set: preferences.setCameraMirrorEnabled
                    )
                )

                Text("These controls change NookBar only. macOS permissions stay under your control.")
                    .foregroundStyle(.secondary)
            }

            Section("Music Activity") {
                Picker(
                    "Music provider",
                    selection: Binding(
                        get: { preferences.musicProvider },
                        set: preferences.setMusicProvider
                    )
                ) {
                    ForEach(MusicProviderKind.allCases) { provider in
                        Text(provider.title).tag(provider)
                    }
                }

                Toggle(
                    "Enable Music Activity",
                    isOn: Binding(
                        get: { preferences.musicActivityEnabled },
                        set: preferences.setMusicActivityEnabled
                    )
                )

                Toggle(
                    "Show track sneak peek",
                    isOn: Binding(
                        get: { preferences.musicSneakPeekEnabled },
                        set: preferences.setMusicSneakPeekEnabled
                    )
                )

                Toggle(
                    "Show local lyrics when available",
                    isOn: Binding(
                        get: { preferences.musicLyricsEnabled },
                        set: preferences.setMusicLyricsEnabled
                    )
                )

                Toggle(
                    "Show ambient visualizer",
                    isOn: Binding(
                        get: { preferences.musicVisualizerEnabled },
                        set: preferences.setMusicVisualizerEnabled
                    )
                )

                Text(musicProviderDisclosure)
                    .foregroundStyle(.secondary)
            }

            Section("Display placement") {
                Picker(
                    "Show NookBar on",
                    selection: Binding(
                        get: { preferences.displaySelection },
                        set: preferences.setDisplaySelection
                    )
                ) {
                    ForEach(displayPickerOptions) { option in
                        Text(option.title).tag(option.selection)
                    }
                }

                Text(displaySelectionDescription)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 360, minHeight: 360)
        .navigationTitle("NookBar Settings")
        .onAppear(perform: reloadDisplays)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            reloadDisplays()
        }
    }

    private var displayPickerOptions: [DisplaySelectionPickerOption] {
        DisplaySelectionPickerOptions.make(
            availableDisplays: availableDisplays,
            selected: preferences.displaySelection
        )
    }

    private var displaySelectionDescription: String {
        switch preferences.displaySelection {
        case .allDisplays:
            "NookBar appears once on every connected display."
        case .display:
            "NookBar follows this display when your screen configuration changes."
        }
    }

    private var musicProviderDisclosure: String {
        switch preferences.musicProvider {
        case .appleMusic, .spotify:
            "NookBar reads and controls this player only after you enable it. macOS may ask for Automation approval."
        case .youTubeMusic:
            "NookBar can open YouTube Music, but direct playback control requires a future browser integration."
        }
    }

    private func reloadDisplays() {
        availableDisplays = DisplayRegistry.availableDisplayOptions()
    }
}
