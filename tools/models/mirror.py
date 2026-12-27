"""Retourne un modèle de `assets/v3/models/` comme dans un miroir, pour une seconde disposition.

Le modèle rangé partage les images du premier : `python3 tools/models/mirror.py stone gold`.
Un simple miroir dans Godot retournerait aussi ses normales, et son sol serait dans l'ombre.
"""
import json
import struct
import sys

import numpy as np

FOLDER = 'assets/v3/models/'
EXTENSIONS = {'image/png': 'png', 'image/jpeg': 'jpg'}


def mirror(name):
    data = open(f'{FOLDER}{name}_built.glb', 'rb').read()
    length = struct.unpack('<I', data[12:16])[0]
    model = json.loads(data[20:20 + length])
    blob = data[20 + length + 8:]
    chunks = []

    def store(index, values):
        accessor = model['accessors'][index]
        raw = values.tobytes()
        raw += b'\0' * (-len(raw) % 4)
        accessor['bufferView'] = len(chunks)
        accessor.pop('byteOffset', None)
        chunks.append(raw)

    def load(index):
        accessor = model['accessors'][index]
        view = model['bufferViews'][accessor['bufferView']]
        kind = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[accessor['componentType']]
        width = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[accessor['type']]
        start = view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
        return np.frombuffer(blob, kind, accessor['count'] * width, start).reshape(-1, width).copy()

    views = []
    for mesh in model['meshes']:
        mesh['name'] = f'{name}_mirrored'
        for part in mesh['primitives']:
            for kind, index in part['attributes'].items():
                values = load(index)
                if kind != 'TEXCOORD_0':
                    values[:, 0] *= -1
                views.append((index, values))
                if kind == 'POSITION':
                    accessor = model['accessors'][index]
                    accessor['min'], accessor['max'] = values.min(0).tolist(), values.max(0).tolist()
            # Les faces changent de sens avec le miroir.
            corners = load(part['indices']).reshape(-1, 3)[:, ::-1]
            views.append((part['indices'], np.ascontiguousarray(corners)))
    for index, values in views:
        store(index, values)
    model['nodes'][0]['name'] = f'{name}_mirrored'
    model['images'] = [
        {'name': image['name'], 'uri': f"{name}_built_{image['name']}.{EXTENSIONS[image['mimeType']]}"}
        for image in model['images']
    ]
    model['bufferViews'], start = [], 0
    for raw in chunks:
        model['bufferViews'].append({'buffer': 0, 'byteOffset': start, 'byteLength': len(raw)})
        start += len(raw)
    model['buffers'] = [{'byteLength': start}]
    text = json.dumps(model, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    binary = b''.join(chunks)
    with open(f'{FOLDER}{name}_mirrored.glb', 'wb') as file:
        file.write(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(binary)))
        file.write(struct.pack('<I4s', len(text), b'JSON') + text)
        file.write(struct.pack('<I4s', len(binary), b'BIN\0') + binary)


for title in sys.argv[1:]:
    mirror(title)
