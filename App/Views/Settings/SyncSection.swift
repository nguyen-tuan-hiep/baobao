import CoreImage.CIFilterBuiltins
import SwiftUI

/// Sync with the web app and other devices: one private Sync Key, no account.
struct SyncSection: View {
    @State private var entering = false
    @State private var typed = ""
    @State private var showQR = false
    private var status: Sync.Status { Sync.status }

    @State private var copied = false

    var body: some View {
        Section {
            if let key = status.key {
                Toggle(isOn: Binding(get: { true }, set: { if !$0 { Sync.setKey(nil) } })) {
                    Label("Sync", icon: .cloud)
                }
                Button { Task { await Sync.run() } } label: {
                    LabeledContent {
                        if status.syncing { Loading(size: 30) }
                        else if let last = status.lastSync { Text(last, format: .relative(presentation: .named)) }
                    } label: {
                        Label { Text("Sync Now") } icon: {
                            IconView(icon: .sync)
                        }
                    }
                    .contentShape(.rect)
                }
                .disabled(status.syncing)
                Button { UIPasteboard.general.string = key; withAnimation { copied = true } } label: {
                    LabeledContent {
                        // The first two groups are enough to recognise the key; the whole key is in the QR sheet.
                        Text(copied ? "Copied" : key.split(separator: "-").prefix(2).joined(separator: "-") + "…")
                            .font(copied ? .body : .body.monospaced())
                            .contentTransition(.opacity)
                    } label: {
                        Label { Text("Copy Sync Key") } icon: {
                            if copied { CheckTick(size: 20).foregroundStyle(Palette.good).frame(width: 28) } else { IconView(icon: .copy) }
                        }
                    }
                    .contentShape(.rect)
                }
                .sensoryFeedback(.success, trigger: copied) { _, now in now }
                .task(id: copied) {
                    guard copied else { return }
                    try? await Task.sleep(for: .seconds(1.5))
                    withAnimation { copied = false }
                }
                if let web = Sync.web {
                    Button("Show Key and QR Code", icon: .qr) { showQR = true }
                        .sheet(isPresented: $showQR) { PairingCode(link: "\(web.absoluteString)#sync=\(key)", key: key) }
                }
            } else {
                if let previous = status.previous {
                    Button { Sync.setKey(previous) } label: {
                        LabeledContent {
                            Text(previous.split(separator: "-").prefix(2).joined(separator: "-") + "…").font(.body.monospaced())
                        } label: {
                            Label("Reconnect", icon: .sync)
                        }
                        .contentShape(.rect)
                    }
                    Button(role: .destructive) {
                        confirmDestructive("Forget this key?", message: "Progress stays on this device. To sync again you need the key from another device or a copy of it. Without one, nobody can open the copy on the server.", action: "Forget This Key") {
                            withAnimation { Sync.forgetKey() }
                        }
                    } label: { Label("Forget This Key", icon: .trash) }
                }
                Button("Use a Key from Another Device", icon: .key) { typed = ""; entering = true }
                Button("Create a New Key", icon: .plus) { Sync.setKey(Sync.newKey()) }
            }
        } footer: { Group {
            if let error = status.error { Text(error).foregroundStyle(.red) }
            else if status.key != nil { Text("Enter this key in the web app (Settings › Sync) or on another iPhone or iPad. Anyone with the key can see and change your progress, so keep it private.") }
            else { Text("Keep progress the same on the web and your other devices. No account: your devices share a private Sync Key. Create a new key only on your first device. If no device syncs for 15 days, the copy on the server is deleted.") }
        }.font(.ui(.footnote)) }
        .alert("Sync Key", isPresented: $entering) {
            TextField("XXXX-XXXX-…", text: $typed).keyboardType(.asciiCapable).textInputAutocapitalization(.characters).autocorrectionDisabled().font(.body.monospaced())
            Button("Cancel", role: .cancel) {}
            Button("Connect") { if let k = Sync.normalize(typed) { Sync.setKey(k) } else { Sync.status.error = "A Sync Key has 32 letters and digits." } }
        } message: { Text("The key from Settings › Sync on your other device.") }
    }
}

/// The pairing link as a QR code: scanned with the camera, it opens the web app already connected.
private struct PairingCode: View {
    let link: String
    let key: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let image = Self.qr(link) {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit().frame(maxWidth: 260)
                        .padding(16).background(.white, in: .rect(cornerRadius: 20, style: .continuous))
                }
                Text(key).font(.callout.monospaced().weight(.medium)).textSelection(.enabled).multilineTextAlignment(.center)
                Text("Scan with the camera on the device that has the web app open, or type the key there.")
                    .font(.ui(.footnote, .semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(24)
            .toolbar { ToolbarItem(placement: .topBarLeading) { CloseButton() } }
        }
        .presentationDetents([.medium])
    }

    private static func qr(_ text: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8); f.correctionLevel = "M"
        guard let out = f.outputImage, let cg = CIContext().createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
