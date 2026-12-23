import SwiftUI

@main
struct T2CAN_iOSApp: App {
    @StateObject private var ble = BleManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(ble)
        }
    }
}
