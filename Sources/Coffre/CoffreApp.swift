import SwiftUI

@main
struct CoffreApp: App {
    @State private var modele = CoffreModele()

    var body: some Scene {
        WindowGroup {
            RacineView()
                .environment(modele)
                #if DEBUG
                .onAppear {
                    Capture.appliquerApparence()
                    Capture.demanderCapture()
                }
                #endif
        }
        .defaultSize(width: 960, height: 600)
    }
}
