"""Linux spidev bridge. A single full duplex, chip-select-held transaction."""
import re
import sys
import spidev

bus, device = map(int, re.fullmatch(r"/dev/spidev(\d+)\.(\d+)", sys.argv[1]).groups())
word = bytes.fromhex(sys.argv[2])
if len(word) != 65:
    raise ValueError("65 bytes required")
spi = spidev.SpiDev()
try:
    spi.open(bus, device)
    spi.mode = 0
    spi.max_speed_hz = 250000
    sys.stdout.buffer.write(bytes(spi.xfer2(list(word))))
finally:
    spi.close()
