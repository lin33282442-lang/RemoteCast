# RemoteCast 投屏协议 v1

## 设计目标

- 简单：单 TCP 长连接，固定 24 字节头 + 变长 payload
- 低延迟：视频包直接透传 Annex-B H.264，接收端可直接喂给 ffplay
- 可扩展：类型字段预留音频、控制、心跳

## 传输

- 手机端为 TCP **客户端**，PC 端为 TCP **服务端**
- 默认端口：`8899`
- 连接建立后手机端先发 `HELLO`，随后持续发 `VIDEO`
- 没有应答机制（无 ACK），靠 TCP 保证顺序与可靠

## 包格式

所有多字节整数均为 **大端序 (network byte order)**。

| 偏移 | 长度 | 字段 | 说明 |
|---|---|---|---|
| 0 | 4 | magic | 固定 `RCP1` (0x52 0x43 0x50 0x31) |
| 4 | 1 | version | 固定 `1` |
| 5 | 1 | type | 包类型，见下表 |
| 6 | 1 | flags | 位掩码：bit0 = 关键帧，其余保留 |
| 7 | 1 | reserved | 固定 `0` |
| 8 | 4 | length | payload 字节数 |
| 12 | 4 | seq | 包序号，从 1 开始递增 |
| 16 | 8 | pts | 时间戳，毫秒（视频为编码后 PTS） |

头部共 24 字节，紧跟 `length` 字节 payload。

## 包类型

| 值 | 名称 | payload |
|---|---|---|
| 0x01 | HELLO | UTF-8 JSON，设备信息 |
| 0x02 | VIDEO | Annex-B H.264（含 SPS/PPS） |
| 0x03 | AUDIO | 预留，AAC ADTS |
| 0x04 | PING | 空 |
| 0x05 | PONG | 空 |
| 0x06 | GOODBYE | UTF-8 原因字符串 |

## HELLO JSON

```json
{
  "app": "RemoteCast",
  "ver": 1,
  "deviceName": "Zhang's iPhone",
  "model": "iPhone",
  "os": "17.5.1",
  "udid": "XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX",
  "width": 1179,
  "height": 2556,
  "fps": 30,
  "quality": "hd",
  "bitrate": 2500000
}
```

## 视频流约定

1. 编码格式 H.264 / Main Profile / AutoLevel
2. NAL 单元使用 **Annex-B 起始码** `00 00 00 01`
3. SPS / PPS 在 `VIDEO` 流的第一个包之前插入；分辨率或格式变化时重新插入
4. flags bit0 = 1 表示该包含 IDR 关键帧
5. pts 为毫秒时间戳，接收端可用于同步；ffplay 可直接按 `-f h264` 消费字节流

## 接收端最小实现

```python
header = recv_exact(sock, 24)
magic, ver, typ, flags, rsv, length, seq, pts = unpack(">4sBBBBIIQ", header)
payload = recv_exact(sock, length)
if typ == 0x02:
    ffplay_stdin.write(payload)
```

## 与 RemotePro 的关系

本协议为**自定义协议**，与 `RemotePro.exe` 不兼容。RemotePro 使用 AES + 识别码 + WebSocket/UDP 混合通道，需要逆向才能对接。
