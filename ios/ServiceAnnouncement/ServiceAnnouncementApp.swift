import SwiftUI

@main
struct ServiceAnnouncementApp: App {
    @State private var model = Model()
    
    var body: some Scene {
        WindowGroup {
            ContentListView().environment(model)
        }
    }
}
