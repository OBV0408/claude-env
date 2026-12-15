"""Save/restore one plugin's options (settings.json pluginConfigs) and secrets (.credentials.json pluginSecrets).
Never prints values. Usage: plugin-options.py save|restore CONFIG_DIR PLUGIN_ID SNAPSHOT_FILE"""
import json, os, sys
mode, cdir, pid, snap = sys.argv[1:5]
files = {"settings": (os.path.join(cdir, "settings.json"), "pluginConfigs"),
         ".credentials": (os.path.join(cdir, ".credentials.json"), "pluginSecrets")}
def load(path):
    try:
        with open(path) as f: return json.load(f)
    except (OSError, ValueError): return None
if mode == "save":
    out = {}
    for name, (path, key) in files.items():
        d = load(path)
        if d and pid in d.get(key, {}): out[name] = d[key][pid]
    with open(snap, "w") as f: json.dump(out, f)
elif mode == "restore":
    saved = load(snap) or {}
    for name, (path, key) in files.items():
        if name not in saved: continue
        d = load(path) or {}
        d.setdefault(key, {})[pid] = saved[name]
        mode_bits = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o600
        with open(path, "w") as f: json.dump(d, f, indent=2)
        os.chmod(path, mode_bits)
    restored = [n for n in files if n in saved]
    if restored: print(f"  restored {pid} options from: {', '.join(restored)}")
