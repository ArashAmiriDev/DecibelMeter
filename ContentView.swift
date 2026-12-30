import SwiftUI

struct ContentView: View {
    @StateObject private var meter = AudioMeter()

    /// At or below this level the screen is fully blue.
    private let quietDB: Double = 60
    /// At or above this level the screen is fully red.
    private let loudDB: Double = 110

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeOut(duration: 0.25), value: meter.maxDB)

            VStack(spacing: 0) {
                Spacer()

                Text("MAX")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))

                Text("\(Int(meter.maxDB.rounded()))")
                    .font(.system(size: 260, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                Text("dB")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))

                Text(meter.isRunning ? "now \(Int(meter.currentDB.rounded())) dB" : " ")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.top, 16)

                Spacer()

                Button {
                    meter.isRunning ? meter.stop() : meter.start()
                } label: {
                    Text(meter.isRunning ? "Stop" : "Start")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                        .background(.white, in: RoundedRectangle(cornerRadius: 28))
                        .foregroundStyle(backgroundColor)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 16)
        }
        .preferredColorScheme(.dark)
        .persistentSystemOverlays(.hidden)
        .alert(
            "Microphone",
            isPresented: Binding(
                get: { meter.errorMessage != nil },
                set: { if !$0 { meter.errorMessage = nil } }
            ),
            actions: { Button("OK", role: .cancel) {} },
            message: { Text(meter.errorMessage ?? "") }
        )
    }

    /// Blue when quiet → purple → red when very loud, driven by the max level.
    private var backgroundColor: Color {
        let t = min(max((meter.maxDB - quietDB) / (loudDB - quietDB), 0), 1)
        let blueHue = 0.62
        let redHue = 1.0 // red, approached through purple/magenta so white text stays readable
        let hue = blueHue + (redHue - blueHue) * t
        return Color(hue: hue.truncatingRemainder(dividingBy: 1), saturation: 0.9, brightness: 0.8)
    }
}

#Preview {
    ContentView()
}
