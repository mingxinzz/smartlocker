
import face_recognition, numpy as np, os
ua = []
for f in os.listdir('dataset/test_userA'):
    img = face_recognition.load_image_file(os.path.join('dataset/test_userA', f))
    enc = face_recognition.face_encodings(img)
    if enc:
        ua.append(enc[0])
uk = []
for f in os.listdir('dataset/test_unknown'):
    img = face_recognition.load_image_file(os.path.join('dataset/test_unknown', f))
    enc = face_recognition.face_encodings(img)
    if enc:
        uk.append(enc[0])
if ua and uk:
    d = min([face_recognition.face_distance([e1], e2)[0] for e1 in ua for e2 in uk])
    print('最小距离:', round(d, 4))
    for th in [0.3, 0.35, 0.4, 0.45, 0.5]:
        ok = '可区分' if d > th else '无法区分'
        print(f'  阈值 {th}: {ok}')
