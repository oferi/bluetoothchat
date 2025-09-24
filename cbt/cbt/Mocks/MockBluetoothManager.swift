import Foundation

class MockBluetoothManager : BluetoothManagerProtocol {
    
    @Published var devices: [BluetoothDevice] = []
    
    var devicesPublisher: Published<[BluetoothDevice]>.Publisher { $devices }
    
    init() {
        // Simulate discovering devices
        simulateDeviceDiscovery()
    }
    
    private func simulateDeviceDiscovery() {
        // Simulate discovering devices after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.devices = [
                BluetoothDevice(id: "\(UUID())", name: "first", title: "title", description: "description", rssi: -45),
                BluetoothDevice(id: "\(UUID())", name: "secod", title: "title", description: "description", rssi: -65),
                BluetoothDevice(id: "\(UUID())", name: "third", title: "title", description: "description", rssi: -75)
            ]
            print("MockBluetoothManager: Discovered \(self.devices.count) devices")
        }
    }
    
    func connect(to device: BluetoothDevice) {
        // Mock connect logic - simulate connection lifecycle
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            // Set to connecting
            devices[index].status = .connecting
            print("Mock connecting to device: \(device.name)")
            
            // Simulate connection delay and success
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if let currentIndex = self.devices.firstIndex(where: { $0.id == device.id }) {
                    self.devices[currentIndex].status = .connected
                    print("Mock connected to device: \(device.name)")
                    
                    // Simulate discovering messaging capability
                    self.devices[currentIndex].setMessagingCapability(true)
                }
            }
        }
    }
    
    func disconnect(from device: BluetoothDevice) {
        // Mock disconnect logic - update status instead of removing
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index].status = .disconnected
        }
        print("Mock disconnecting from device: \(device.name)")
    }
    
    func sendMessage(_ message: String, to deviceId: String) {
        // Mock sending message and receiving echo
        print("Mock sending message: \(message) to device: \(deviceId)")
        
        // Simulate echo response after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let echoMessage = "Echo: \(message)"
            // Update the device's messages property directly
            if let device = self.devices.first(where: { $0.id == deviceId }) {
                device.addMessage(echoMessage, direction: .incoming)
                print("Mock received echo: \(echoMessage)")
            }
        }
    }
    
    func subscribeToNotifications(for deviceId: String) {
        print("Mock subscribed to notifications for device: \(deviceId)")
    }
    
    func refreshDevices() {
        print("MockBluetoothManager: Refreshing devices...")
        
        // Clear existing devices
        devices.removeAll()
        
        // Simulate discovering new devices after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.devices = [
                BluetoothDevice(id: "\(UUID())", name: "first", title: "title", description: "description", rssi: -45),
                BluetoothDevice(id: "\(UUID())", name: "secod", title: "title", description: "description", rssi: -65),
                BluetoothDevice(id: "\(UUID())", name: "third", title: "title", description: "description", rssi: -75)
            ]
            print("MockBluetoothManager: Refreshed - discovered \(self.devices.count) devices")
        }
    }
}
