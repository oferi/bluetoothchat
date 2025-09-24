import Combine
import Foundation

enum ConnectionStatus: String{
    case disconnected
    case connecting
    case connected
    case failed
}

enum MessageDirection {
    case outgoing
    case incoming
}

struct Message: Identifiable, Hashable {
    let id = UUID()
    let text: String
    let direction: MessageDirection
    let timestamp: Date
    
    init(text: String, direction: MessageDirection) {
        self.text = text
        self.direction = direction
        self.timestamp = Date()
    }
}

class BluetoothDevice: ObservableObject, Identifiable, Hashable  {
    let id: String
    let name: String
    let title: String
    let description: String
    
    @Published var status: ConnectionStatus = .disconnected
    @Published var messages: [Message] = []
    @Published var canSendMessages: Bool = false
    @Published var rssi: Int = 0 // Signal strength in dBm
    @Published var lastSeen: Date = Date()
    
    init(id: String, name: String, title: String, description: String, status: ConnectionStatus = .disconnected, rssi: Int = 0) {
        self.id = id
        self.name = name
        self.title = title
        self.description = description
        self.status = status
        self.rssi = rssi
        self.lastSeen = Date()
    }
    
    static func == (lhs: BluetoothDevice, rhs: BluetoothDevice) -> Bool {
        lhs.id == rhs.id
    }
        
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    func addMessage(_ text: String, direction: MessageDirection) {
        let message = Message(text: text, direction: direction)
        messages.append(message)
    }
    
    func clearMessages() {
        messages.removeAll()
    }
    
    func setMessagingCapability(_ canSend: Bool) {
        canSendMessages = canSend
    }
    
    func updateRSSI(_ newRSSI: Int) {
        rssi = newRSSI
    }
    
    var sentMessages: [String] {
        messages.filter { $0.direction == .outgoing }.map { $0.text }
    }
    
    var receivedMessages: [String] {
        messages.filter { $0.direction == .incoming }.map { $0.text }
    }
    
    var rssiDescription: String {
        switch rssi {
        case -50...Int.max:
            return "Excellent"
        case -60...(-51):
            return "Good"
        case -70...(-61):
            return "Fair"
        case -80...(-71):
            return "Poor"
        default:
            return "Very Poor"
        }
    }
    
    var rssiColor: String {
        switch rssi {
        case -50...Int.max:
            return "🟢"
        case -60...(-51):
            return "🟡"
        case -70...(-61):
            return "🟠"
        case -80...(-71):
            return "🔴"
        default:
            return "⚫"
        }
    }
}
