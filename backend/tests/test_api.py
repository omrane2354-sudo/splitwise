import json, subprocess, sys, time, urllib.request, uuid

BASE = "http://127.0.0.1:8899"

def req(method, path, body=None, token=None):
    data = json.dumps(body).encode() if body is not None else None
    headers = {"Content-Type": "application/json", **({"Authorization": f"Bearer {token}"} if token else {})}
    with urllib.request.urlopen(urllib.request.Request(f"{BASE}{path}", data=data, headers=headers, method=method)) as r:
        return r.status, json.loads(r.read().decode())

proc = subprocess.Popen([sys.executable, "-m", "uvicorn", "app.main:app", "--host", "127.0.0.1", "--port", "8899"])
try:
    time.sleep(1.5)
    email = f"alice_{uuid.uuid4().hex[:6]}@example.com"
    _, auth = req("POST", "/api/auth/signup", {"name": "Alice", "email": email, "password": "password123"})
    token = auth["access_token"]
    _, grp = req("POST", "/api/groups", {"name": "Roommates", "description": "Apt 4B"}, token=token)
    gid, alice_id = grp["id"], grp["members"][0]["id"]
    _, bob = req("POST", f"/api/groups/{gid}/members", {"name": "Bob", "email": "bob@example.com"}, token=token)
    req("POST", f"/api/groups/{gid}/expenses", {"title": "Dinner", "amount": 60, "paid_by_member_id": alice_id, "split_type": "equal", "participant_member_ids": [alice_id, bob["id"]]}, token=token)
    _, bal = req("GET", f"/api/groups/{gid}/balances", token=token)
    print("Balances:", bal["balances"])
    print("Simplified:", bal["simplified_debts"])
finally:
    proc.terminate()