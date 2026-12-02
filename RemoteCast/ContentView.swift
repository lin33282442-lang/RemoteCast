import SwiftUI

struct ContentView: View {
    @State private var config = CastConfig.load()
    @State private var showingPicker = false
    @State private var saved = false

    private let broadcastExtensionID = "com.remotecast.app.RemoteCastBroadcast"

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("电脑接收端")) {
                    TextField("IP 地址", text: $config.serverIP)
                        .textContentType(.none)
                        .keyboardType(.numbersAndPunctuation)
                        .disableAutocorrection(true)
                    TextField("端口", value: $config.serverPort, formatter: NumberFormatter())
                        .keyboardType(.numberPad)
                    Text("电脑上先运行 receiver.py，确保手机与电脑在同一 WiFi")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section(header: Text("画质")) {
                    Picker("清晰度", selection: $config.quality) {
                        Text("低清").tag("low")
                        Text("标清").tag("sd")
                        Text("高清").tag("hd")
                        Text("超清").tag("uhd")
                    }
                    Picker("帧率", selection: $config.fps) {
                        Text("15 fps").tag(15)
                        Text("24 fps").tag(24)
                        Text("30 fps").tag(30)
                    }
                    Text("目标码率 \(config.bitrate / 1_000_000) Mbps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button {
                        config.save()
                        saved = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { saved = false }
                    } label: {
                        Label("保存配置", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        config.save()
                        showingPicker = true
                    } label: {
                        Label("开始投屏", systemImage: "airplayvideo")
                    }
                }

                Section(header: Text("本机信息")) {
                    infoRow("设备名", DeviceInfo.name)
                    infoRow("机型", DeviceInfo.model)
                    infoRow("系统", DeviceInfo.osVersion)
                    infoRow("UDID", DeviceInfo.udid)
                }

                Section(header: Text("说明")) {
                    Text("越狱设备可用 TrollStore 安装本 IPA，避免 7 天重签名。点击「开始投屏」后在系统弹窗中选择 RemoteCast 即可。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("远控投屏")
            .sheet(isPresented: $showingPicker) {
                VStack(spacing: 12) {
                    Text("选择 RemoteCast 开始投屏")
                        .font(.headline)
                    BroadcastPicker(preferredExtension: broadcastExtensionID)
                        .frame(width: 60, height: 60)
                    Button("取消") { showingPicker = false }
                }
                .padding()
            }
            .overlay(alignment: .bottom) {
                if saved {
                    Text("配置已保存")
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.75), in: Capsule())
                        .foregroundStyle(.white)
                        .padding(.bottom, 24)
                }
            }
        }
    }

    @ViewBuilder
    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).lineLimit(1).truncationMode(.middle)
        }
    }
}
