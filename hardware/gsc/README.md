# GSC-1 · 引力场扫描通信实验平台

**[先读总结提炼报告](REPORT.md)**　[通信协议](PROTOCOL.md)　[编程手册](LANGUAGE.md)　[硬件与接线](board/README.md)　[验证记录](test/RESULTS.txt)

GSC-1 将[仓库的 GSC1–GSC12](../../docs/wiki/theory-space-field-modulation.md)拆成可验证的工程接口。配对主机在本地编译程序，通过半双工帧发送消息。可选 UDP 或 FPGA 双路数字基带。定位输入是对端提供的四个独立距离。线圈与模拟电路供研究候选物理通道，实际引力场传输尚未验证。

## 第一次运行

在本目录用 Node.js 24 执行以下命令。演示不需要第三方 JS 模块。它生成一次性密钥，启动两个进程，只绑定本机回环地址，结束时关闭服务端。

```sh
node test/demo.mjs
```

预期第一频段无应答，第二频段收到配对响应。输出包含 `source=fixture` 的二维坐标、两条带确认的消息和计数寄存器 6 的值 2。UDP 只模拟不同频段的应答条件。没有传感器时请保留 fixture 标记。

## 编写并部署

```sh
mkdir -p build
node host/gsc.mjs compile examples/locate.gsl build/custom.gsa
node host/gsc.mjs asm build/custom.gsa build/custom.gvm
```

双机联调时在两端用保密渠道配置相同的 GSC_KEY 环境变量，每对设备独立使用 32 字节随机密钥的 64 位十六进制表示。可单独运行 `openssl rand -hex 32` 生成。不要将密钥写入仓库。复制 examples 下两个 JSON，采集端 ip 填本机指定的 IPv4 监听地址，控制端 ip 填那台采集端的地址，端口一致，local 与 peer 互换。校准两端时间，优先使用受保护网络。仅与事先配对的自有设备联调。两端分别执行下列两行。

```sh
node host/gsc.mjs serve examples/node.json
node host/gsc.mjs run build/custom.gvm examples/client.json
```

采集端删除 sample 即可只做通信。无测距时使用包含 scan 和 if linked 下 send 的程序，省略 fix。使用真实测距时用 rangeFile 取代 sample，格式见[协议](PROTOCOL.md)。切换 SPI 前按[硬件手册](board/README.md)接线。程序只在控制端执行，对端从不执行收到的载荷。

## 重现工程验证

| 命令 | 检查 | 依赖 |
|---|---|---|
| make software | 六组软件测试与源码、汇编、字节码一致性 | Node.js 24，本机 UDP 42420 可用 |
| make test | 软件生成的三帧通过两台 SPI/IQ 收发器，缩短每位时钟数 | 上述工具与 Icarus Verilog 13 |
| make full | 每位 12000 拍，三频段和负对照 | 同上，耗时较长 |
| make fpga | 综合、布局布线和配置文件 | Yosys、nextpnr-ice40、IceStorm |
| make check | KiCad 板级 DRC | KiCad CLI 10 |
| make cad | 重新导出 GLB 和 PNG | Sculta 0.4.7 |

派生文件输出到 build。FPGA 仿真与布线分开检查。当前没有板上、远距离或非电磁传输实测。
