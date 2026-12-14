"""Free anonymous Space trial. Only send a specifically selected reference."""
import sys, json, struct
from pathlib import Path
from gradio_client import Client, handle_file

source, target = map(Path, sys.argv[1:3])
assert source.is_file() and not target.exists()
mode = sys.argv[3] if len(sys.argv)>3 else "trellis"
if mode == "trellis":
    client = Client("microsoft/TRELLIS.2", token=False)
    client.predict(api_name="/start_session")
    pic = client.predict(handle_file(str(source)), api_name="/preprocess_image")
    print("Reference processed", flush=True)
    result = client.predict(handle_file(pic), seed=9, resolution="512", decimation_target=100000, texture_size=2048, api_name="/generate_glb")
else:
    assert mode in ("shape", "texture")
    client = Client("tencent/Hunyuan3D-2.1", token=False)
    response = client.predict(handle_file(str(source)), None, None, None, None,
                              randomize_seed=False, api_name="/shape_generation" if mode=="shape" else "/generation_all")
    result = response[int(mode=="texture")]
while isinstance(result, (dict, list, tuple)):
    if isinstance(result, dict):
        result = result.get("value") or result.get("path")
    else:
        result = result[0]
path = Path(result)
data = path.read_bytes()
magic, version, length, size, kind = struct.unpack_from("<4sIII4s", data)
assert (magic, version, length, kind) == (b"glTF", 2, len(data), b"JSON")
scene = json.loads(data[20:20+size])
assert scene["meshes"] and (mode=="shape" or scene.get("materials"))
print("Meshes/materials", len(scene["meshes"]), len(scene.get("materials", [])))
with target.open("xb") as out:
    out.write(data)
