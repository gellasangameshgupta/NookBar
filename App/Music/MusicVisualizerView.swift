import SwiftUI

struct MusicVisualizerView: View {
    let isPlaying: Bool
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? nil : 0.16)) { timeline in
            HStack(alignment: .center, spacing: 3) {
                ForEach(0..<8, id: \.self) { index in
                    Capsule(style: .continuous)
                        .fill(tint.opacity(isPlaying ? 0.92 : 0.32))
                        .frame(width: 3, height: barHeight(index: index, at: timeline.date))
                }
            }
            .frame(height: 22, alignment: .center)
            .accessibilityLabel(isPlaying ? "Ambient playback visual" : "Playback paused")
        }
    }

    private func barHeight(index: Int, at date: Date) -> CGFloat {
        guard isPlaying, !reduceMotion else {
            return index.isMultiple(of: 2) ? 8 : 13
        }

        let phase = date.timeIntervalSinceReferenceDate * 4 + Double(index) * 0.9
        return 7 + CGFloat((sin(phase) + 1) * 7)
    }
}
