# Write a microCMS list API as an importable CSV (works on the Hobby plan, which has no CSV export).
# usage: python3 scripts/export-csv.py <endpoint> <input-format.csv> > out.csv
#   <input-format.csv>: the sample downloaded from the import screen; its header row is reused as-is.
# env: MICROCMS_SERVICE_DOMAIN, MICROCMS_API_KEY (コンテンツ API の GET 権限のみ)
import csv, json, os, sys, urllib.request

endpoint, fmt = sys.argv[1], sys.argv[2]
header = next(csv.reader(open(fmt, encoding="utf-8")))  # 1 列目はコンテンツ ID、2 列目以降は fieldId

def fetch(offset):
    url = (f"https://{os.environ['MICROCMS_SERVICE_DOMAIN']}.microcms.io/api/v1/{endpoint}"
           f"?limit=100&offset={offset}&depth=0")
    req = urllib.request.Request(url, headers={"X-MICROCMS-API-KEY": os.environ["MICROCMS_API_KEY"]})
    return json.load(urllib.request.urlopen(req))

def cell(v):
    if v is None: return ""
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, dict): return v["id"]  # コンテンツ参照は参照先の ID
    return str(v)

rows, offset = [], 0
while True:
    page = fetch(offset)
    rows += page["contents"]
    offset += len(page["contents"])
    if not page["contents"] or offset >= page["totalCount"]: break

w = csv.writer(sys.stdout, lineterminator="\n")
w.writerow(header)
for c in rows:
    w.writerow([c["id"]] + [cell(c.get(f)) for f in header[1:]])
