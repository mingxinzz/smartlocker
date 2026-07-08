import cv2, time, signal
from camera import Camera
from recognize import FaceRecognizer
from database import FaceDatabase
from serial_comm import SerialComm

class SmartLocker:
    def __init__(self):
        self.cam = None
        self.rec = None
        self.ser = None
        self.running = False

    def init(self):
        db = FaceDatabase()
        if not db.known_face_names:
            print("[!] 数据库为空，请先采集人脸")
            return False
        self.rec = FaceRecognizer(db)
        self.cam = Camera()
        if not self.cam.open():
            print("[!] 摄像头打开失败")
            return False
        self.ser = SerialComm()
        if self.ser.open():
            print("[+] 串口就绪")
        else:
            print("[-] 未检测到串口，仅显示识别结果")
        return True

    def run(self):
        if not self.init():
            return
        self.running = True
        signal.signal(signal.SIGINT, lambda *_: setattr(self, "running", False))
        fps_t = time.time()
        
        while self.running:
            ret, frame = self.cam.read()
            if not ret:
                continue
            
            name, bbox, unlock, door = self.rec.recognize(frame)
            
            if unlock and door and self.ser:
                self.ser.send(door)
                print(f"[开锁] {door} -> {name}")
            
            display = frame.copy()
            if bbox:
                t, r, b, l = bbox
                color = (0, 255, 0) if name != "Unknown" else (0, 0, 255)
                cv2.rectangle(display, (l, t), (r, b), color, 2)
                cv2.putText(display, name, (l, t-10),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.6, color, 2)
            
            if unlock:
                cv2.putText(display, f"UNLOCK: {door}", (10, 60),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
            
            fps = 1 / (time.time() - fps_t + 0.001)
            fps_t = time.time()
            cv2.putText(display, f"FPS: {fps:.1f}", (10, 30),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 2)
            
            cv2.imshow("Smart Locker", display)
            if cv2.waitKey(1) & 0xFF == ord('q'):
                break
        
        self.cam.release()
        cv2.destroyAllWindows()
        if self.ser:
            self.ser.close()

if __name__ == "__main__":
    SmartLocker().run()
