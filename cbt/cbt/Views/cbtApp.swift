//
//  cbtApp.swift
//  cbt
//
//  Created by Ofer Irani on 23/08/2025.
//

import SwiftUI

@main
struct cbtApp: App {
    var body: some Scene {
        WindowGroup {
            let bluetoothManager = BluetoothManager()
            let bluetoothViewModel = BluetoothViewModel(bluetoothManager: bluetoothManager)
            ContentView(bluetoothViewModel: bluetoothViewModel)
        }
    }
}
