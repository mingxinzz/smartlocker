import serial, serial.tools.list_ports, time, logging
from pathlib import Path

class SerialComm:
    def __init__(self, port=None, baud=115200):
        self.port, self.baud, self.ser = port, baud, None
        Path('logs').mkdir(exist_ok=True)
        self.logger = logging.getLogger('S')
        self.logger.setLevel(logging.INFO)
        self.logger.addHandler(logging.FileHandler('logs/unlock_log.csv'))
        self.logger.addHandler(logging.StreamHandler())

    def open(self):
        if self.port:
            self.ser = serial.Serial(self.port, self.baud, timeout=1)
            print(f'[Serial] {self.port} @ {self.baud}')
            return True
        for p in serial.tools.list_ports.comports():
            if any(k in p.description for k in ['USB','UART','CH340','CP210']):
                self.port = p.device; break
        if not self.port:
            self.port = '/dev/ttyAMA10'
        try:
            self.ser = serial.Serial(self.port, self.baud, timeout=1)
            print(f'[Serial] {self.port} @ {self.baud}')
            return True
        except:
            return False

    def send(self, c):
        if not self.ser or not self.ser.is_open: return False
        self.ser.write((c+'\n').encode()); self.logger.info(c); time.sleep(0.1); return True

    def close(self):
        if self.ser and self.ser.is_open: self.ser.close()
