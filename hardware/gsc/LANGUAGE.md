# GSL 与 GSA 编程手册

GSL 是控制配对设备的领域语言。编译器生成 GSA 汇编，汇编器产生 GVM1 字节码，执行器在主机调用 UDP 或 FPGA 传输。语言没有文件访问、系统命令和远程执行指令。GSC-1 FPGA 负责基带，主机负责指令执行。

## 示例

```text
let r6 0
scan
if linked {
  fix
  if fixed {
    print r1
    print r2
    repeat 2 {
      send "GSC ready"
      if acked {
        add r6 1
      }
    }
  }
}
print r6
```

[源码](examples/locate.gsl) · [编译后汇编](examples/locate.gsa) · [字节码](examples/locate.gvm)

每行一个语句，整行注释用 # 开头。左花括号跟在条件或次数后，右花括号独占一行。使用小写关键字。支持 if linked、if fixed、if acked 或 if r0 到 if r7，非零时执行。repeat 允许 1 到 64 次，最多嵌套 8 层。编译器自动追加 halt。let 和 add 允许操作 r6、r7。字符串使用 JSON 双引号和转义。

## 指令表

| 码 | GSA | GSL | 作用 |
|---|---|---|---|
| 00 | HALT | halt | 结束 |
| 01 | SET r6 3 | let r6 3 | 写入有符号 16 位立即数 |
| 02 | ADD r6 -1 | add r6 -1 | 32 位整数回绕加法 |
| 03 | JZ r0 end | if linked { | 零时跳到标签 |
| 04 | JNZ r8 loop | repeat 3 { | 非零跳转，编译器另生成计数操作 |
| 05 | BAND 2 | band 2 | 只探测给定档位 |
| 06 | SCAN | scan | 顺序探测 1–3，首个有效应答停止 |
| 07 | SEND "你好" | send "你好" | 发送 1–20 字节 UTF-8 字符串 |
| 08 | FIX | fix | 从四个距离解算二维位置，输入无效则终止 |
| 09 | PRINT r1 | print r1 | 输出一条 JSON 日志 |
| 10 | WAIT 250 | wait 250 | 等待 0–5000 ms |
| 11 | LOCK | lock | 依据 site.calibration 选频并探测 |
| 12 | SENDR r6 | sendr r6 | 发送寄存器的有符号十进制文本 |

表中操作码为十进制。GSA 标签用独占一行的 ASCII 标识符加冒号定义，示例为 `loop:`。例如在 site 下加入 `"calibration":{"curlAbs":32,"hzPerUnit":1000,"toleranceHz":50}` 可用 lock 单独测试第二档的选择。参数只用于示范。

r0 是链路标志，r1/r2 是取整后的 x/y 毫米坐标，r3 是当前档，r4 是定位成功标志，r5 是最近 ACK，r6/r7 供用户使用，r8–r15 用作循环计数。GSA 可写全部寄存器，改写状态寄存器不会创建有效会话或伪造外部观测。新探测和发送超时会清空 r0–r5。未建立链路不得发送。

GVM1 头为四个 ASCII 字节，后面是 1–256 条 24 字节定长指令。字节 0 为操作码，1 为寄存器号或 SEND 字节数，2–3 为大端有符号立即数或从零开始的绝对指令号，4–23 为 SEND 内容。未用位必须为零。执行器首先校验整张指令表，最多执行 256 条指令，越界、缺失 HALT、非法跳转或超出预算均报错退出。GSL 和 GSA 也可直接用 run 执行。
