import UIKit
import SwiftUI

// MARK: - AppDelegate for iPad Orientation Support

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        // Allow all orientations on iPad to prevent UIApplicationInvalidInterfaceOrientation crash
        return .all
    }
}