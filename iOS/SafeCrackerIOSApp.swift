import SwiftUI
import UIKit

@main
struct SafeCrackerIOSApp: App {
    @UIApplicationDelegateAdaptor(IOSAppDelegate.self) var appDelegate
    @StateObject private var engine = SafeGameEngine()

    var body: some Scene {
        WindowGroup {
            ContentView_iOS(engine: engine)
                .preferredColorScheme(.dark)
        }
    }
}

final class IOSAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        .portrait
    }
}
