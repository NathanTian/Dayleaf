"""Generate offline calendar tables. Run with lunar-python==1.5.0 and a local holiday-cn checkout."""
import json, sys
from pathlib import Path
from lunar_python import Solar

assets = Path(__file__).resolve().parents[1] / "Assets"
holidays, terms, sources = {}, {}, {}
for path in sorted(Path(sys.argv[1]).glob("[0-9][0-9][0-9][0-9].json")):
    obj = json.loads(path.read_text())
    sources[path.stem] = obj.get("papers", [])
    for item in obj["days"]:
        holidays[item["date"]] = ("休" if item["isOffDay"] else "班") + item["name"]
assert "2026-01-01" in holidays
for year in range(1901, 2101):
    for name, day in Solar.fromYmd(year, 6, 1).getLunar().getJieQiTable().items():
        if day.getYear() == year and (not name.isascii() or name == "DONG_ZHI"):
            terms[day.toYmd()] = "冬至" if name == "DONG_ZHI" else name
assert len(terms) == 4800
for key, value in [('terms', terms), ('holidays', holidays), ('sources', sources)]:
    (assets / (key + '.json')).write_text(json.dumps(value, ensure_ascii=False, sort_keys=True, indent=2) + '\n')
