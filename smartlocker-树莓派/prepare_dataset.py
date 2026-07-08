import cv2, argparse
from pathlib import Path
from database import FaceDatabase

def capture(name, count=3):
    Path('dataset').mkdir(exist_ok=True)
    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
    saved = 0
    while saved < count:
        r, f = cap.read()
        if not r: continue
        cv2.putText(f, f'{name}: {saved}/{count} SPACE=save Q=quit', (10,30), cv2.FONT_HERNEY_SIMPEX, 0.7, (0,255,0), 2)
        cv2.imshow("Capture", f)
        k = cv2.waitKey(1) & 0xFF
        if k == ord(' '):
            cv2.imwrite(f'dataset/{name}_{saved+1}.jpg', f)
            saved += 1
            print(f'  saved {saved}/{count}')
        elif k == ord('q'): break
    cap.release()
    cv2.destroyAllWindows()

if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('--name', required=True)
    p.add_argument('--count', type=int, default=3)
    args = p.parse_args()
    capture(args.name, args.count)
    db = FaceDatabase()
    for p in Path('dataset').glob(f'{args.name}_*'):
        db.add_face(str(p), args.name)
    print(f'User {args.name} added')
