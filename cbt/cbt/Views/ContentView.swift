import SwiftUI

struct ContentView: View {
    @ObservedObject var bluetoothViewModel: BluetoothViewModel
    
    var body: some View {
        NavigationStack {
            List(bluetoothViewModel.devices, id: \.id) { device in
                NavigationLink(value: device.id) {
                    DeviceCell(device: device)
                }
            }
            .navigationTitle("Nearby Devices")
            .navigationDestination(for: String.self) { deviceId in
                DetailView(bluetoothViewModel: bluetoothViewModel, deviceId: deviceId)
            }
        }
    }
}

#Preview {
    var bluetoothManager = MockBluetoothManager()
    var bluetoothViewModel = BluetoothViewModel(bluetoothManager: bluetoothManager)
    ContentView(bluetoothViewModel: bluetoothViewModel)
}
