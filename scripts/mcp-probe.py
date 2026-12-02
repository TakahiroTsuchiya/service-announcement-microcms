#!/usr/bin/env python3 -I
"""Issue #3: record what the microCMS remote MCP server exposes for a given API key.

Read-only. Calls initialize / tools/list / microcms_get_api_list / microcms_get_api_info /
microcms_get_list(limit=3) over JSON-RPC and writes the raw responses to
docs/evidence/mcp/<date>-<label>/ with the service ID masked. Never prints the key.

Usage:
  MICROCMS_SERVICE_ID=... MICROCMS_MCP_API_KEY=... python3 -I scripts/mcp-probe.py <label>
  <label> names the key used, e.g. ai-readonly-key or app-get-only-key.
"""
import json, os, sys, time, urllib.request, urllib.error, datetime, pathlib

SID = os.environ.get("MICROCMS_SERVICE_ID") or sys.exit("MICROCMS_SERVICE_ID is not set")
KEY = os.environ.get("MICROCMS_MCP_API_KEY") or sys.exit("MICROCMS_MCP_API_KEY is not set")
LABEL = sys.argv[1] if len(sys.argv) > 1 else "unlabeled"
URL = f"https://mcp.microcms.io/mcp/{SID}"
OUT = pathlib.Path(f"docs/evidence/mcp/{datetime.date.today():%Y%m%d}-{LABEL}")
OUT.mkdir(parents=True, exist_ok=True)
WRITE_PREFIXES = ("microcms_create", "microcms_update", "microcms_delete", "microcms_patch", "microcms_upload")
session = {}
log = []

def mask(s: str) -> str:
    return s.replace(SID, "<SERVICE_ID>").replace(KEY, "<REDACTED>")

def rpc(method, params=None, _id=[0]):
    _id[0] += 1
    body = {"jsonrpc": "2.0", "id": _id[0], "method": method}
    if params is not None:
        body["params"] = params
    headers = {"Content-Type": "application/json", "Accept": "application/json, text/event-stream",
               "Authorization": f"Bearer {KEY}"}
    if "id" in session:
        headers["Mcp-Session-Id"] = session["id"]
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), headers=headers, method="POST")
    t0 = time.monotonic()
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            status, raw, hdrs = r.status, r.read().decode(), r.headers
    except urllib.error.HTTPError as e:
        status, raw, hdrs = e.code, e.read().decode(errors="replace"), e.headers
    ms = int((time.monotonic() - t0) * 1000)
    if hdrs.get("Mcp-Session-Id"):
        session["id"] = hdrs["Mcp-Session-Id"]
    # streamable HTTP may answer as SSE: take the last data: line
    if raw.lstrip().startswith(("event:", "data:")):
        datas = [l[5:].strip() for l in raw.splitlines() if l.startswith("data:")]
        raw = datas[-1] if datas else raw
    try:
        parsed = json.loads(raw) if raw.strip() else None
    except json.JSONDecodeError:
        parsed = {"_raw": raw}
    log.append({"method": method, "params": params, "http_status": status, "ms": ms})
    print(f"{method:<28} HTTP {status}  {ms:>5} ms", file=sys.stderr)
    return status, parsed

def save(name, obj):
    (OUT / name).write_text(mask(json.dumps(obj, ensure_ascii=False, indent=2)) + "\n")

def tool_result(parsed):
    """Unwrap a tools/call result into (is_error, payload)."""
    if not parsed or "result" not in parsed:
        return True, parsed
    res = parsed["result"]
    texts = [c.get("text", "") for c in res.get("content", []) if c.get("type") == "text"]
    payload = None
    if texts:
        try:
            payload = json.loads(texts[0])
        except json.JSONDecodeError:
            payload = texts[0]
    return bool(res.get("isError")), payload if payload is not None else res

# 1. handshake
st, init = rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                              "clientInfo": {"name": "mcp-probe", "version": "0.1"}})
save("01-initialize.json", init)
if st != 200:
    save("99-log.json", log); sys.exit(f"initialize failed with HTTP {st}; see {OUT}")
rpc("notifications/initialized")

# 2. tool list
st, tl = rpc("tools/list")
save("02-tools-list.json", tl)
tools = [t["name"] for t in (tl or {}).get("result", {}).get("tools", [])]
reads = [t for t in tools if not t.startswith(WRITE_PREFIXES)]
writes = [t for t in tools if t.startswith(WRITE_PREFIXES)]

# 3. read-only calls (write tools are never called)
st, r = rpc("tools/call", {"name": "microcms_get_api_list", "arguments": {}})
save("03-get_api_list.json", r)
err, api_list = tool_result(r)
endpoints = []
if not err and isinstance(api_list, dict):
    endpoints = [a.get("endpoint") for a in api_list.get("apis", []) if a.get("endpoint")]
for ep in endpoints:
    st, r = rpc("tools/call", {"name": "microcms_get_api_info", "arguments": {"endpoint": ep}})
    save(f"04-get_api_info-{ep}.json", r)
    st, r = rpc("tools/call", {"name": "microcms_get_list", "arguments": {"endpoint": ep, "limit": 3}})
    save(f"05-get_list-{ep}.json", r)
    # management API view: includes drafts and publish status (read-only)
    st, r = rpc("tools/call", {"name": "microcms_get_list_meta", "arguments": {"endpoint": ep, "limit": 3}})
    save(f"06-get_list_meta-{ep}.json", r)
if not endpoints:  # still exercise get_list against the known endpoints so permission errors are recorded
    for ep in ("categories", "announcements"):
        st, r = rpc("tools/call", {"name": "microcms_get_list", "arguments": {"endpoint": ep, "limit": 3}})
        save(f"05-get_list-{ep}.json", r)
save("99-log.json", log)

summary = [
    f"# microCMS MCP probe — {datetime.datetime.now():%Y-%m-%d %H:%M} JST, key: {LABEL}",
    "",
    f"- endpoint: `https://mcp.microcms.io/mcp/<SERVICE_ID>` (Bearer auth), client: `scripts/mcp-probe.py` (JSON-RPC, read-only)",
    f"- server: `{json.dumps((init or {}).get('result', {}).get('serverInfo'), ensure_ascii=False)}`, protocolVersion: `{(init or {}).get('result', {}).get('protocolVersion')}`",
    f"- tools exposed: {len(tools)} (read {len(reads)} / write {len(writes)})",
    f"  - read: {', '.join(reads) or '-'}",
    f"  - write: {', '.join(writes) or '-'} (not called)",
    f"- microcms_get_api_list: {'ERROR' if err else 'ok'}; endpoints seen: {', '.join(endpoints) or '-'}",
    "",
    "| call | HTTP | ms |", "|---|---|---|",
    *[f"| {l['method']} {json.dumps(l['params'], ensure_ascii=False) if l['params'] and l['method']=='tools/call' and 'name' in l['params'] and (l['params']['name']) else ''} | {l['http_status']} | {l['ms']} |" for l in log],
    "", f"Raw responses: `{OUT}/` (service ID masked).",
]
(OUT / "README.md").write_text(mask("\n".join(summary)) + "\n")
print(f"wrote {OUT}", file=sys.stderr)
