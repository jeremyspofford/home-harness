# Reads `op item get --format json` output on stdin and writes the secret files.
# Used by pull-from-1password.sh: python3 write_secret_files.py DEST PREFIX [name...]
import json, os, sys
dest, prefix, only = sys.argv[1], sys.argv[2], set(sys.argv[3:])
raw = sys.stdin.read().strip()
items = json.loads("[" + raw.replace("}\n{", "},\n{") + "]") if raw and not raw.startswith("[") else json.loads(raw or "[]")
done = 0

def env_values(t):
    out = {}
    for line in t.splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            out[k] = v.strip().strip('"').strip("'")
    return out

def same(old, new, name):
    # Comments, quotes and a final newline don't count as a change.
    if name.endswith(".env"):
        return env_values(old) == env_values(new)
    return old.rstrip("\n") == new.rstrip("\n")

for it in items:
    title = it.get("title", "")
    if not title.startswith(prefix):
        continue
    name = title[len(prefix):]
    if only and name not in only or "/" in name or name.startswith("."):
        continue
    fields = [f for f in it.get("fields", []) if f.get("purpose") != "NOTES" and f.get("label") != "notesPlain"]
    if name.endswith(".env"):
        text = "".join(f'{f["label"]}={f.get("value","")}\n' for f in fields)
    else:
        text = next((f.get("value", "") for f in fields if f["label"] == "file"), "") + "\n"
    path = os.path.join(dest, name)
    old = open(path).read() if os.path.exists(path) else None
    if old is not None and same(old, text, name):
        print(f"unchanged: {name}")
    else:
        tmp = path + ".tmp"
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as f: f.write(text)
        os.replace(tmp, path)
        print(f"{'updated' if old is not None else 'created'}: {name}")
    done += 1
print(f"{done} secret files from 1Password")
