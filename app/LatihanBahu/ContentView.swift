import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "applewatch")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Buka LatihanBahu di Apple Watch untuk mulai.")
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
