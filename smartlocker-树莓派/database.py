import os, pickle, face_recognition
from pathlib import Path

class FaceDatabase:
    def __init__(self, db_path="database/face_db.pkl"):
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self.known_face_encodings = []
        self.known_face_names = []
        self.load_database()

    def load_database(self):
        if self.db_path.exists():
            with open(self.db_path, "rb") as f:
                data = pickle.load(f)
                self.known_face_encodings = data.get("encodings", [])
                self.known_face_names = data.get("names", [])
            print(f"[DB] loaded {len(self.known_face_names)} faces")

    def save_database(self):
        data = {"encodings": self.known_face_encodings, "names": self.known_face_names}
        with open(self.db_path, "wb") as f:
            pickle.dump(data, f)
        print(f"[DB] saved {len(self.known_face_names)} records")

    def add_face(self, image_path, user_name):
        image = face_recognition.load_image_file(image_path)
        encodings = face_recognition.face_encodings(image)
        if not encodings:
            print(f"[DB] no face in {image_path}")
            return False
        if user_name in self.known_face_names:
            idx = self.known_face_names.index(user_name)
            self.known_face_encodings[idx] = encodings[0]
        else:
            self.known_face_encodings.append(encodings[0])
            self.known_face_names.append(user_name)
        self.save_database()
        return True

    def batch_add_from_dir(self, dataset_dir="dataset"):
        for img_path in sorted(Path(dataset_dir).glob("*.*")):
            name = img_path.stem.split("_")[0]
            print(f"[DB] {img_path.name} -> {name}")
            self.add_face(str(img_path), name)

if __name__ == "__main__":
    db = FaceDatabase()
    db.batch_add_from_dir("dataset")
    print(f"Users: {set(db.known_face_names)}")
