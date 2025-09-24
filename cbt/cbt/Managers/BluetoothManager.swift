//
//  BluetoothManager.swift
//  cbt
//
//  Created by Ofer Irani on 26/08/2025.
//

import CoreBluetooth
import Combine

protocol BluetoothManagerProtocol {
    var devicesPublisher: Published<[BluetoothDevice]>.Publisher { get }
    func connect(to device: BluetoothDevice)
    func disconnect(from device: BluetoothDevice)
    func sendMessage(_ message: String, to deviceId: String)
    func subscribeToNotifications(for deviceId: String)
}

class BluetoothManager: NSObject, BluetoothManagerProtocol, CBCentralManagerDelegate, CBPeripheralDelegate {
    private var centralManager: CBCentralManager!
    private var peripherals: [String: CBPeripheral] = [:] // Map device ID to CBPeripheral
    private var characteristics: [String: [CBCharacteristic]] = [:] // Map device ID to characteristics
    
    // Timers for scanning and cleanup
    private var scanTimer: Timer?
    private var cleanupTimer: Timer?
    
    @Published var devices: [BluetoothDevice] = []
    
    var devicesPublisher: Published<[BluetoothDevice]>.Publisher { $devices }
    
    // Service and characteristic UUIDs for the echo server
    private let echoServiceUUID = CBUUID(string: "12345678-1234-5678-1234-567812345678")
    private let echoCharacteristicUUID = CBUUID(string: "87654321-4321-8765-4321-876543218765")
    
    // Timer intervals
    private let scanInterval: TimeInterval = 20.0 // Scan every 20 seconds
    private let cleanupInterval: TimeInterval = 10.0 // Check cleanup every 10 seconds
    private let deviceTimeout: TimeInterval = 60.0 // Remove devices after 1 minute
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    deinit {
        stopScanning()
        stopCleanupTimer()
    }
    
    // MARK: - Timer Management
    
    private func startScanning() {
        guard centralManager.state == .poweredOn else {
            print("Bluetooth not available for scanning")
            return
        }
        
        print("Starting scan for echo service")
        centralManager.scanForPeripherals(withServices: [echoServiceUUID], options: nil)
        
        // Schedule next scan
        scanTimer = Timer.scheduledTimer(withTimeInterval: scanInterval, repeats: true) { [weak self] _ in
            self?.restartScan()
        }
    }
    
    private func stopScanning() {
        centralManager.stopScan()
        scanTimer?.invalidate()
        scanTimer = nil
        print("Stopped scanning")
    }
    
    private func restartScan() {
        print("Restarting scan")
        centralManager.stopScan()
        centralManager.scanForPeripherals(withServices: [echoServiceUUID], options: nil)
    }
    
    private func startCleanupTimer() {
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: cleanupInterval, repeats: true) { [weak self] _ in
            self?.performCleanup()
        }
    }
    
    private func stopCleanupTimer() {
        cleanupTimer?.invalidate()
        cleanupTimer = nil
    }
    
    private func performCleanup() {
        let now = Date()
        let devicesToRemove = devices.enumerated().compactMap { (index, device) -> Int? in
            let timeSinceLastSeen = now.timeIntervalSince(device.lastSeen)
            return timeSinceLastSeen > deviceTimeout && device.status != .connected ? index : nil
        }.reversed() // Remove from end to beginning to avoid index issues
        
        for index in devicesToRemove {
            let device = devices[index]
            print("Removing stale device: \(device.name)")
            devices.remove(at: index)
            peripherals.removeValue(forKey: device.id)
        }
        
        print("Device list updated - now has \(devices.count) devices")
    }
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        print("centralManagerDidUpdateState \(central.state)")
        if central.state == .poweredOn {
            startScanning()
            startCleanupTimer()
        } else {
            print("Bluetooth not available")
        }
    }
    
    func centralManager(_ central: CBCentralManager,
                            didDiscover peripheral: CBPeripheral,
                            advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        if !devices.contains(where: { $0.id == peripheral.identifier.uuidString }) {
            let name = peripheral.name ?? "Unknown"
            let device = BluetoothDevice(id: peripheral.identifier.uuidString,
                                         name: name,
                                         title: name,
                                         description: advertisementData.description,
                                         rssi: RSSI.intValue)
            devices.append(device)
            peripherals[device.id] = peripheral
            print("Added new device: \(name) - Total devices: \(devices.count)")
        } else {
            // Update RSSI and lastSeen for existing device
            if let deviceIndex = devices.firstIndex(where: { $0.id == peripheral.identifier.uuidString }) {
                devices[deviceIndex].updateRSSI(RSSI.intValue)
                devices[deviceIndex].lastSeen = Date()
                print("Updated existing device: \(peripheral.name ?? "Unknown")")
            }
        }
    }
    
    func connect(to device: BluetoothDevice) {
        guard let peripheral = peripherals[device.id] else {
            print("Peripheral not found for device: \(device.name)")
            return
        }
        
        // Update device status to connecting
        updateDeviceStatus(deviceId: device.id, status: .connecting)
        
        // Stop scanning when connecting
        centralManager.stopScan()
        
        // Set the peripheral delegate and connect
        peripheral.delegate = self
        centralManager.connect(peripheral, options: nil)
        
        print("Connecting to device: \(device.name)")
    }
    
    // MARK: - Connection Delegate Methods
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        print("Successfully connected to peripheral: \(peripheral.name ?? "Unknown")")
        
        // Update device status to connected
        if let deviceId = findDeviceId(for: peripheral) {
            updateDeviceStatus(deviceId: deviceId, status: .connected)
        }
        
        // Start discovering services
        peripheral.discoverServices([echoServiceUUID])
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        print("Failed to connect to peripheral: \(peripheral.name ?? "Unknown")")
        if let error = error {
            print("Connection error: \(error.localizedDescription)")
        }
        
        // Update device status to failed
        if let deviceId = findDeviceId(for: peripheral) {
            updateDeviceStatus(deviceId: deviceId, status: .failed)
        }
        
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        print("Disconnected from peripheral: \(peripheral.name ?? "Unknown")")
        if let error = error {
            print("Disconnection error: \(error.localizedDescription)")
        }
        
        // Update device status to disconnected
        if let deviceId = findDeviceId(for: peripheral) {
            updateDeviceStatus(deviceId: deviceId, status: .disconnected)
        }
        
    }
    
    func disconnect(from device: BluetoothDevice) {
        guard let peripheral = peripherals[device.id] else {
            print("Peripheral not found for device: \(device.name)")
            return
        }
        
        centralManager.cancelPeripheralConnection(peripheral)
        print("Disconnecting from device: \(device.name)")
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error = error {
            print("Error discovering services: \(error.localizedDescription)")
            return
        }
        
        guard let services = peripheral.services else { return }
        
        for service in services {
            print("🔹 Service: \(service.uuid)")
            if service.uuid == echoServiceUUID {
                peripheral.discoverCharacteristics([echoCharacteristicUUID], for: service)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error = error {
            print("Error discovering characteristics: \(error.localizedDescription)")
            return
        }
        
        guard let serviceCharacteristics = service.characteristics else { return }
        
        if let deviceId = findDeviceId(for: peripheral) {
            // Store characteristics internally for messaging
            characteristics[deviceId] = serviceCharacteristics
            
            // Check if device supports messaging (has echo characteristic)
            let hasEchoCharacteristic = serviceCharacteristics.contains { characteristic in
                characteristic.uuid == echoCharacteristicUUID
            }
            
            // Set messaging capability directly on the device
            if let deviceIndex = devices.firstIndex(where: { $0.id == deviceId }) {
                devices[deviceIndex].setMessagingCapability(hasEchoCharacteristic)
                
                // Automatically subscribe to notifications if messaging is supported
                if hasEchoCharacteristic {
                    print("Device \(devices[deviceIndex].name) supports messaging")
                    subscribeToNotifications(for: deviceId)
                }
            }
            
            for characteristic in serviceCharacteristics {
                print("   ➡️ Characteristic: \(characteristic.uuid)")
            }
        }
    }
    
    // MARK: - Messaging Methods
    
    func sendMessage(_ message: String, to deviceId: String) {
        guard let peripheral = peripherals[deviceId],
              let deviceCharacteristics = characteristics[deviceId],
              let echoCharacteristic = deviceCharacteristics.first(where: { $0.uuid == echoCharacteristicUUID }) else {
            print("Cannot send message: device not connected or characteristic not found")
            return
        }
        
        guard let data = message.data(using: .utf8) else {
            print("Failed to convert message to data")
            return
        }
        
        peripheral.writeValue(data, for: echoCharacteristic, type: .withResponse)
        print("Sent message: \(message) to device: \(deviceId)")
    }
    
    func subscribeToNotifications(for deviceId: String) {
        guard let peripheral = peripherals[deviceId],
              let deviceCharacteristics = characteristics[deviceId],
              let echoCharacteristic = deviceCharacteristics.first(where: { $0.uuid == echoCharacteristicUUID }) else {
            print("Cannot subscribe to notifications: device not connected or characteristic not found")
            return
        }
        
        peripheral.setNotifyValue(true, for: echoCharacteristic)
        print("Subscribed to notifications for device: \(deviceId)")
    }
    
    // MARK: - Notification Handling
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error {
            print("Error receiving notification: \(error.localizedDescription)")
            return
        }
        
        guard characteristic.uuid == echoCharacteristicUUID,
              let data = characteristic.value,
              let message = String(data: data, encoding: .utf8),
              let deviceId = findDeviceId(for: peripheral) else {
            return
        }
        
        // Update the device's messages property directly
        if let device = devices.first(where: { $0.id == deviceId }) {
            print("BluetoothManager: Adding incoming message '\(message)' to device '\(device.name)'")
            device.addMessage(message, direction: .incoming)
            print("BluetoothManager: Device now has \(device.messages.count) messages")
        }
        
        print("Received echo: \(message) from device: \(deviceId)")
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error {
            print("Error updating notification state: \(error.localizedDescription)")
            return
        }
        
        if characteristic.isNotifying {
            print("Successfully subscribed to notifications for characteristic: \(characteristic.uuid)")
        } else {
            print("Unsubscribed from notifications for characteristic: \(characteristic.uuid)")
        }
    }
    
    // MARK: - Helper Methods
    
    private func updateDeviceStatus(deviceId: String, status: ConnectionStatus) {
        if let index = devices.firstIndex(where: { $0.id == deviceId }) {
            devices[index].status = status
            devices[index].lastSeen = Date()
        }
    }
    
    private func findDeviceId(for peripheral: CBPeripheral) -> String? {
        return peripherals.first { $0.value == peripheral }?.key
    }
}
