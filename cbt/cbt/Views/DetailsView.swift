import SwiftUI

struct DetailView: View {
    @ObservedObject var bluetoothViewModel: BluetoothViewModel
    let deviceId: String
    @State private var messageText: String = ""
    
    var body: some View {
        Group {
            if let device = bluetoothViewModel.devices.first(where: { $0.id == deviceId }) {
                DeviceDetailContent(device: device, bluetoothViewModel: bluetoothViewModel, messageText: $messageText)
            } else {
                Text("Device not found")
                    .navigationTitle("Error")
            }
        }
    }
}

struct DeviceDetailContent: View {
    @ObservedObject var device: BluetoothDevice
    @ObservedObject var bluetoothViewModel: BluetoothViewModel
    @Binding var messageText: String
    
    var body: some View {
        VStack(spacing: 20) {
            // Device Info Section
            VStack(alignment: .leading, spacing: 10) {
                Text(device.title)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                HStack {
                    Text("Status:")
                        .fontWeight(.medium)
                    Text("\(device.status.rawValue)")
                        .foregroundColor(statusColor(for: device.status))
                }
                
                HStack {
                    Text("Signal:")
                        .fontWeight(.medium)
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .foregroundColor(rssiColor(for: device.rssi))
                    Text("\(device.rssi) dBm (\(device.rssiDescription))")
                        .foregroundColor(.secondary)
                }
                
                if device.canSendMessages {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Messaging Supported")
                            .foregroundColor(.green)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
            
            
            
            // Messages Section
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Messages (\(device.messages.count))")
                        .font(.headline)
                    
                    Spacer()
                    
                    Button("Clear") {
                        device.clearMessages()
                    }
                    .buttonStyle(.bordered)
                }
                
                if device.messages.isEmpty {
                    Text("No messages yet")
                        .foregroundColor(.secondary)
                        .italic()
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            ForEach(device.messages) { message in
                                MessageBubble(message: message)
                            }
                        }
                    }
                    .frame(maxHeight: 200)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
            
            // Messaging Section
            if device.status == .connected && device.canSendMessages {
                VStack(spacing: 15) {
                    Text("Send Message")
                        .font(.headline)
                    
                    HStack {
                        TextField("Enter your message...", text: $messageText)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .onSubmit {
                                sendMessage()
                            }
                        
                        Button(action: sendMessage) {
                            Image(systemName: "paperplane.fill")
                                .foregroundColor(.white)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
            }
            
            // Connection Controls
            HStack(spacing: 15) {
                if device.status == .connected {
                    Button("Disconnect") {
                        bluetoothViewModel.disconnect(from: device)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                } else {
                    Button("Connect") {
                        bluetoothViewModel.connect(to: device)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(device.status == .connecting)
                }
            }
            
            Spacer()
        }
        .padding()
        .navigationTitle("Device Details")
        .onAppear {
            if device.status == .disconnected {
                bluetoothViewModel.connect(to: device)
            }
        }
        .id("\(device.id)-\(device.status.rawValue)-\(device.messages.count)") // Force view update when device changes
    }
    
    private func statusColor(for status: ConnectionStatus) -> Color {
        switch status {
        case .connected:
            return .green
        case .connecting:
            return .orange
        case .failed:
            return .red
        case .disconnected:
            return .gray
        }
    }
    
    private func rssiColor(for rssi: Int) -> Color {
        switch rssi {
        case -50...Int.max:
            return .green
        case -60...(-51):
            return .yellow
        case -70...(-61):
            return .orange
        case -80...(-71):
            return .red
        default:
            return .gray
        }
    }
    
    private func sendMessage() {
        let trimmedMessage = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedMessage.isEmpty else { return }
        
        print("DeviceDetailContent: Sending message '\(trimmedMessage)'")
        bluetoothViewModel.sendMessage(trimmedMessage, to: device)
        print("DeviceDetailContent: Message sent, device now has \(device.messages.count) messages")
        messageText = ""
    }
}

struct MessageBubble: View {
    let message: Message
    
    var body: some View {
        HStack {
            if message.direction == .outgoing {
                // Outgoing message (right side)
                Spacer()
                Text(message.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
                Text("📤")
            } else {
                // Incoming message (left side)
                Text("📥")
                Text(message.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(8)
                Spacer()
            }
        }
    }
}
