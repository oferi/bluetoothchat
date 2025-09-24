//
//  ContentView.swift
//  BTEchoServer
//
//  Created by Ofer Irani on 26/08/2025.
//

import SwiftUI
import CoreBluetooth


class BLEPeripheralManager: NSObject, ObservableObject, CBPeripheralManagerDelegate {
    @Published var messages: [String] = []
    
    private var peripheralManager: CBPeripheralManager!
    private var messageCharacteristic: CBMutableCharacteristic!
    
    private let serviceUUID = CBUUID(string: "12345678-1234-5678-1234-567812345678")
    private let characteristicUUID = CBUUID(string: "87654321-4321-8765-4321-876543218765")
    
    override init() {
        super.init()
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil)
    }
    
    // MARK: Peripheral Manager Delegate
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        if peripheral.state == .poweredOn {
            // Create characteristic
            messageCharacteristic = CBMutableCharacteristic(
                type: characteristicUUID,
                properties: [.write, .notify],
                value: nil,
                permissions: [.writeable]
            )
            
            // Create service
            let service = CBMutableService(type: serviceUUID, primary: true)
            service.characteristics = [messageCharacteristic]
            
            // Add service and start advertising
            peripheralManager.add(service)
            peripheralManager.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [serviceUUID]])
            
            print("BLE Peripheral powered on and advertising...")
        } else {
            print("BLE not available")
        }
    }
    
    // Receive writes from central
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for request in requests {
            if request.characteristic.uuid == characteristicUUID, let data = request.value {
                let message = String(data: data, encoding: .utf8) ?? "<invalid>"
                DispatchQueue.main.async {
                    self.messages.append("Received: \(message)")
                }
                
                // Echo back with "Echo: " prefix
                let echoMessage = "Echo: \(message)"
                let echoData = echoMessage.data(using: .utf8) ?? data
                messageCharacteristic.value = echoData
                peripheralManager.updateValue(echoData, for: messageCharacteristic, onSubscribedCentrals: nil)
            }
        }
    }
    
    func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didSubscribeTo characteristic: CBCharacteristic) {
        print("Central subscribed to characteristic")
    }
}

// MARK: - SwiftUI View
struct ContentView: View {
    @StateObject private var bleManager = BLEPeripheralManager()
    
    var body: some View {
        VStack {
            Text("BLE Peripheral Echo Server")
                .font(.title)
                .padding()
            
            List(bleManager.messages, id: \.self) { message in
                Text(message)
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }
}

// MARK: - Preview
#Preview {
    ContentView()
}
