import SwiftUI
import Combine

class BluetoothViewModel: ObservableObject {
    
    @Published var devices: [BluetoothDevice] = []
    @Published var selectedDevice: BluetoothDevice?
    
    private let bluetoothManager: BluetoothManagerProtocol
    private var cancellables = Set<AnyCancellable>()
    
    init(bluetoothManager: BluetoothManagerProtocol) {
        self.bluetoothManager = bluetoothManager
        
        // Subscribe to devices publisher
        bluetoothManager.devicesPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] devices in
                self?.devices = devices
                print("BluetoothViewModel: Updated devices list - \(devices.count) devices")
            }
            .store(in: &cancellables)
    }
    
    func connect(to device: BluetoothDevice) {
        selectedDevice = device
        bluetoothManager.connect(to: device)
        print("Connecting to device: \(device.name)")
    }
    
    func disconnect(from device: BluetoothDevice) {
        bluetoothManager.disconnect(from: device)
        print("Disconnecting from device: \(device.name)")
    }
    
    func sendMessage(_ message: String, to device: BluetoothDevice) {
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            print("Cannot send empty message")
            return
        }
        
        bluetoothManager.sendMessage(message, to: device.id)
        device.addMessage(message, direction: .outgoing)
        print("Sent message: \(message) to \(device.name)")
    }
    
    func subscribeToNotifications(for device: BluetoothDevice) {
        bluetoothManager.subscribeToNotifications(for: device.id)
        print("Subscribed to notifications for \(device.name)")
    }
}
