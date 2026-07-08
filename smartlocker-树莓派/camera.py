import cv2

class Camera:
    def __init__(self, width=640, height=480):
        self.width, self.height = width, height
        self.cam = None

    def open(self):
        try:
            from picamera2 import Picamera2
            self.cam = Picamera2()
            config = self.cam.create_video_configuration(
                main={"size": (self.width, self.height), "format": "RGB888"})
            self.cam.configure(config)
            self.cam.start()
            print(f"[Camera] Picamera2 ({self.width}x{self.height})")
            return True
        except:
            self.cam = cv2.VideoCapture(0)
            self.cam.set(cv2.CAP_PROP_FRAME_WIDTH, self.width)
            self.cam.set(cv2.CAP_PROP_FRAME_HEIGHT, self.height)
            if self.cam.isOpened():
                print(f"[Camera] OpenCV ({self.width}x{self.height})")
                return True
        return False

    def read(self):
        # Picamera2返回BGR格式，OpenCV也返回BGR，不再需要转换
        if hasattr(self.cam, "capture_array"):
            return True, self.cam.capture_array()
        ret, frame = self.cam.read()
        return ret, frame

    def release(self):
        if self.cam:
            try: self.cam.stop()
            except: pass
            try: self.cam.release()
            except: pass
