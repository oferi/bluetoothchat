import SwiftUI

struct DeviceCell: View {
    @ObservedObject var device: BluetoothDevice
    
    var body: some View {
        HStack(spacing: 12) {
            // Status indicator
            Circle()
                .fill(statusColor)
                .frame(width: 12, height: 12)
            
            // Device icon with RSSI color
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.title2)
                .foregroundColor(rssiColor)
                .frame(width: 30)
            
            // Device info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(device.name)
                        .font(.headline)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if device.canSendMessages {
                        Image(systemName: "message.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                    }
                }
                
                HStack {
                    Text(statusText(for: device.status))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    // RSSI value
                    Text("\(device.rssi) dBm")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if device.canSendMessages {
                        Text("Echo Server")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            
        }
        .padding(.vertical, 4)
    }
    
    private var statusColor: Color {
        switch device.status {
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
    
    private var rssiColor: Color {
        switch device.rssi {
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
    
    private func statusText(for status: ConnectionStatus) -> String {
        switch status {
        case .connected:
            return "Connected"
        case .connecting:
            return "Connecting"
        case .failed:
            return "Failed"
        case .disconnected:
            return "Disconnected"
        }
    }
}
