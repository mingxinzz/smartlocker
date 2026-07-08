import cv2, face_recognition, time

class FaceRecognizer:
    DOOR_MAP = {"userA":"OPEN_1","userB":"OPEN_2","userC":"OPEN_3","userD":"OPEN_4"}

    def __init__(self, db, cooldown=10.0):
        self.db = db
        self.cooldown = cooldown
        self.last_unlock = {}
        self.last_name = "Unknown"

    def recognize(self, frame):
        name, bbox, need_unlock, door = "Unknown", None, False, None
        # frame是BGR格式，转RGB做人脸识别
        rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        small = cv2.resize(rgb, (0, 0), fx=0.5, fy=0.5)
        locs = face_recognition.face_locations(small)
        
        if locs:
            loc = locs[0]
            scale = 2
            bbox = (loc[0]*scale, loc[1]*scale, loc[2]*scale, loc[3]*scale)
            enc = face_recognition.face_encodings(small, [loc])
            
            if enc and self.db.known_face_encodings:
                dists = face_recognition.face_distance(self.db.known_face_encodings, enc[0])
                matches = face_recognition.compare_faces(self.db.known_face_encodings, enc[0], 0.5)
                best = None
                for i, m in enumerate(matches):
                    if m and (best is None or dists[i] < dists[best]):
                        best = i
                if best is not None and dists[best] < 0.5:
                    name = self.db.known_face_names[best]
                    now = time.time()
                    if name not in self.last_unlock or (now - self.last_unlock[name]) > self.cooldown:
                        need_unlock = True
                        door = self.DOOR_MAP.get(name)
                        self.last_unlock[name] = now
        
        self.last_name = name
        return name, bbox, need_unlock, door
