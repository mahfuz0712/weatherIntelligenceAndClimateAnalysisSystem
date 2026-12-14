#!/usr/bin/env python3
"""
Weather Intelligence & Climate Analytics System
-----------------------------------------------
Generates, from ONE schema specification (the SCHEMA section below):
(ER_Diagram.drawio is Chen notation and is drawn separately; this script no longer rewrites it.)

  diagrams/Database_Schema.drawio
  diagrams/Database_Relationships.drawio
  documentation/schema_specification.md

The .drawio files are plain, uncompressed, native draw.io XML: they can be opened
and edited with the draw.io VS Code extension. This script is only a convenience;
you never need to run it to present the diagrams.

Usage (from anywhere):   python diagrams/generate_diagrams.py [--preview]
"""
import itertools
import os
import sys
from xml.sax.saxutils import escape, quoteattr

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

# =====================================================================================
# SCHEMA  (single source of truth for diagrams + specification document)
# =====================================================================================
DOMAINS = {
    "reference":   ("Reference data",        "#1565C0"),
    "observation": ("Observations",          "#2E7D32"),
    "climate":     ("Climate & forecasts",   "#E65100"),
    "alerting":    ("Alerting & users",      "#6A1B9A"),
}

SEVERITIES = "'Advisory','Watch','Warning','Emergency'"


def C(name, typ, null=False, key="", default="", check="", identity=False):
    return dict(name=name, type=typ, null=null, key=key, default=default,
                check=check, identity=identity)


TABLES = [
    dict(name="DataSources", domain="reference",
         purpose="Organisations or systems that supply weather data (agencies, satellites, APIs).",
         cols=[
             C("SourceID", "INT", key="PK", identity=True),
             C("SourceName", "NVARCHAR(100)", key="UQ"),
             C("SourceType", "NVARCHAR(30)",
               check="IN ('Government Agency','Satellite','Research Institute','Commercial API','Crowdsourced')"),
             C("WebsiteUrl", "NVARCHAR(255)", null=True),
             C("ReliabilityRating", "TINYINT", default="3", check="BETWEEN 1 AND 5"),
             C("IsActive", "BIT", default="1"),
             C("CreatedAt", "DATETIME2(0)", default="SYSDATETIME()"),
         ], uq=[], tchecks=[]),
    dict(name="Locations", domain="reference",
         purpose="Geographic places (city level) that stations, forecasts, normals and alerts refer to.",
         cols=[
             C("LocationID", "INT", key="PK", identity=True),
             C("City", "NVARCHAR(100)"),
             C("Region", "NVARCHAR(100)"),
             C("Country", "NVARCHAR(100)"),
             C("Latitude", "DECIMAL(9,6)", check="BETWEEN -90 AND 90"),
             C("Longitude", "DECIMAL(9,6)", check="BETWEEN -180 AND 180"),
             C("ElevationM", "DECIMAL(7,2)", default="0", check="BETWEEN -450 AND 9000"),
             C("TimeZone", "NVARCHAR(50)"),
         ], uq=[("UQ_Locations_City_Region_Country", ["City", "Region", "Country"])], tchecks=[]),
    dict(name="Users", domain="alerting",
         purpose="People who use the system (administrators, analysts, alert subscribers).",
         cols=[
             C("UserID", "INT", key="PK", identity=True),
             C("FullName", "NVARCHAR(100)"),
             C("Email", "NVARCHAR(150)", key="UQ", check="LIKE '%_@_%._%'"),
             C("PasswordHash", "VARCHAR(255)"),
             C("UserRole", "NVARCHAR(20)", default="'Subscriber'",
               check="IN ('Admin','Analyst','Subscriber')"),
             C("PhoneNumber", "NVARCHAR(20)", null=True),
             C("IsActive", "BIT", default="1"),
             C("CreatedAt", "DATETIME2(0)", default="SYSDATETIME()"),
         ], uq=[], tchecks=[]),
    dict(name="WeatherStations", domain="observation",
         purpose="Physical or virtual observation stations installed at a location and run by a data source.",
         cols=[
             C("StationID", "INT", key="PK", identity=True),
             C("LocationID", "INT", key="FK"),
             C("SourceID", "INT", key="FK"),
             C("StationCode", "NVARCHAR(20)", key="UQ"),
             C("StationName", "NVARCHAR(150)"),
             C("StationType", "NVARCHAR(20)",
               check="IN ('Surface','Automatic','Airport','Marine','Mountain')"),
             C("InstalledDate", "DATE"),
             C("StationStatus", "NVARCHAR(20)", default="'Active'",
               check="IN ('Active','Inactive','Maintenance','Decommissioned')"),
         ], uq=[], tchecks=[]),
    dict(name="WeatherMeasurements", domain="observation",
         purpose="Raw time-stamped observations recorded by a station (the fact table).",
         cols=[
             C("MeasurementID", "BIGINT", key="PK", identity=True),
             C("StationID", "INT", key="FK"),
             C("MeasuredAt", "DATETIME2(0)"),
             C("TemperatureC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("HumidityPct", "DECIMAL(5,2)", check="BETWEEN 0 AND 100"),
             C("PressureHPa", "DECIMAL(6,2)", check="BETWEEN 850 AND 1090"),
             C("WindSpeedKmh", "DECIMAL(5,2)", check="BETWEEN 0 AND 400"),
             C("WindDirectionDeg", "SMALLINT", null=True, check="BETWEEN 0 AND 360"),
             C("RainfallMm", "DECIMAL(6,2)", default="0", check=">= 0"),
             C("VisibilityKm", "DECIMAL(5,2)", null=True, check=">= 0"),
             C("UVIndex", "DECIMAL(3,1)", null=True, check="BETWEEN 0 AND 16"),
         ], uq=[("UQ_WeatherMeasurements_Station_Time", ["StationID", "MeasuredAt"])], tchecks=[]),
    dict(name="DailyWeatherSummary", domain="observation",
         purpose="Per-station, per-day aggregates of measurements (controlled, documented derived data).",
         cols=[
             C("SummaryID", "INT", key="PK", identity=True),
             C("StationID", "INT", key="FK"),
             C("SummaryDate", "DATE"),
             C("MinTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("MaxTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("AvgTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("TotalRainfallMm", "DECIMAL(7,2)", default="0", check=">= 0"),
             C("AvgHumidityPct", "DECIMAL(5,2)", check="BETWEEN 0 AND 100"),
             C("MaxWindSpeedKmh", "DECIMAL(5,2)", check="BETWEEN 0 AND 400"),
             C("MeasurementCount", "SMALLINT", check="BETWEEN 1 AND 1440"),
         ], uq=[("UQ_DailyWeatherSummary_Station_Date", ["StationID", "SummaryDate"])],
         tchecks=["MinTempC <= AvgTempC AND AvgTempC <= MaxTempC"]),
    dict(name="ClimateNormals", domain="climate",
         purpose="Long-term monthly climate averages per location (baseline for anomaly analysis).",
         cols=[
             C("NormalID", "INT", key="PK", identity=True),
             C("LocationID", "INT", key="FK"),
             C("SourceID", "INT", key="FK"),
             C("MonthNumber", "TINYINT", check="BETWEEN 1 AND 12"),
             C("PeriodStartYear", "SMALLINT", check=">= 1850"),
             C("PeriodEndYear", "SMALLINT", check="<= 2100"),
             C("AvgTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("AvgMaxTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("AvgMinTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("AvgRainfallMm", "DECIMAL(7,2)", check=">= 0"),
             C("AvgHumidityPct", "DECIMAL(5,2)", check="BETWEEN 0 AND 100"),
         ], uq=[("UQ_ClimateNormals_Loc_Month_Period",
                 ["LocationID", "MonthNumber", "PeriodStartYear", "PeriodEndYear"])],
         tchecks=["PeriodEndYear >= PeriodStartYear",
                  "AvgMinTempC <= AvgTempC AND AvgTempC <= AvgMaxTempC"]),
    dict(name="WeatherForecasts", domain="climate",
         purpose="Daily forecasts issued by a data source for a location.",
         cols=[
             C("ForecastID", "INT", key="PK", identity=True),
             C("LocationID", "INT", key="FK"),
             C("SourceID", "INT", key="FK"),
             C("IssuedAt", "DATETIME2(0)"),
             C("ForecastDate", "DATE"),
             C("PredictedMinTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("PredictedMaxTempC", "DECIMAL(5,2)", check="BETWEEN -90 AND 60"),
             C("PrecipProbabilityPct", "TINYINT", check="BETWEEN 0 AND 100"),
             C("PredictedRainfallMm", "DECIMAL(6,2)", default="0", check=">= 0"),
             C("WeatherCondition", "NVARCHAR(30)",
               check="IN ('Clear','Partly Cloudy','Cloudy','Rain','Heavy Rain','Thunderstorm','Fog','Haze','Windy')"),
         ], uq=[("UQ_WeatherForecasts_Loc_Src_Issued_Date",
                 ["LocationID", "SourceID", "IssuedAt", "ForecastDate"])],
         tchecks=["PredictedMinTempC <= PredictedMaxTempC",
                  "ForecastDate >= CONVERT(DATE, IssuedAt)"]),
    dict(name="WeatherAlerts", domain="alerting",
         purpose="Severe-weather alerts issued for a location, with severity and validity window.",
         cols=[
             C("AlertID", "INT", key="PK", identity=True),
             C("LocationID", "INT", key="FK"),
             C("AlertType", "NVARCHAR(30)",
               check="IN ('Heatwave','Cold Wave','Heavy Rainfall','Flood','Cyclone','Thunderstorm','Drought','High Wind')"),
             C("Severity", "NVARCHAR(15)", check="IN (" + SEVERITIES + ")"),
             C("Title", "NVARCHAR(150)"),
             C("Description", "NVARCHAR(500)", null=True),
             C("IssuedAt", "DATETIME2(0)", default="SYSDATETIME()"),
             C("ExpiresAt", "DATETIME2(0)"),
             C("AlertStatus", "NVARCHAR(15)", default="'Active'",
               check="IN ('Active','Expired','Cancelled')"),
         ], uq=[], tchecks=["ExpiresAt > IssuedAt"]),
    dict(name="AlertSubscriptions", domain="alerting",
         purpose="Associative table: which user follows which location, at what minimum severity, via which channel.",
         cols=[
             C("SubscriptionID", "INT", key="PK", identity=True),
             C("UserID", "INT", key="FK"),
             C("LocationID", "INT", key="FK"),
             C("MinimumSeverity", "NVARCHAR(15)", default="'Warning'", check="IN (" + SEVERITIES + ")"),
             C("NotificationChannel", "NVARCHAR(10)", check="IN ('Email','SMS','Push')"),
             C("SubscribedAt", "DATETIME2(0)", default="SYSDATETIME()"),
             C("IsActive", "BIT", default="1"),
         ], uq=[("UQ_AlertSubscriptions_User_Loc_Channel", ["UserID", "LocationID", "NotificationChannel"])],
         tchecks=[]),
]

# child, fk column, parent, verb (parent -> child), ON DELETE action
FKS = [
    ("WeatherStations",     "LocationID", "Locations",       "hosts",        "NO ACTION"),
    ("WeatherStations",     "SourceID",   "DataSources",     "operates",     "NO ACTION"),
    ("WeatherMeasurements", "StationID",  "WeatherStations", "records",      "NO ACTION"),
    ("DailyWeatherSummary", "StationID",  "WeatherStations", "summarised",   "NO ACTION"),
    ("ClimateNormals",      "LocationID", "Locations",       "normals",  "NO ACTION"),
    ("ClimateNormals",      "SourceID",   "DataSources",     "publishes",    "NO ACTION"),
    ("WeatherForecasts",    "LocationID", "Locations",       "receives",     "NO ACTION"),
    ("WeatherForecasts",    "SourceID",   "DataSources",     "issues",       "NO ACTION"),
    ("WeatherAlerts",       "LocationID", "Locations",       "alerts",   "NO ACTION"),
    ("AlertSubscriptions",  "UserID",     "Users",           "makes",        "CASCADE"),
    ("AlertSubscriptions",  "LocationID", "Locations",       "monitored via", "NO ACTION"),
]
FK = [dict(child=a, col=b, parent=c, verb=d, ondelete=e,
           name="FK_%s_%s" % (a, c)) for a, b, c, d, e in FKS]
TBY = {t["name"]: t for t in TABLES}

# layout grid: column -> vertical stack
STACKS = {
    0: ["WeatherMeasurements", "DailyWeatherSummary", "DataSources"],
    1: ["WeatherStations", "ClimateNormals", "WeatherForecasts"],
    2: ["Locations"],
    3: ["WeatherAlerts", "AlertSubscriptions", "Users"],
}
COLOR = {t["name"]: DOMAINS[t["domain"]][1] for t in TABLES}

# =====================================================================================
# Geometry helpers
# =====================================================================================
HDR = 32


def fmt(v):
    return ("%.2f" % v).rstrip("0").rstrip(".")


class Box:
    def __init__(self, t, mode, W, RH):
        self.t, self.name, self.W, self.RH = t, t["name"], W, RH
        cols = t["cols"]
        if mode == "er":
            self.rows = [("col", c) for c in cols]
        elif mode == "schema":
            self.rows = [("col", c) for c in cols]
            for u in t["uq"]:
                self.rows.append(("foot", "UQ (" + ", ".join(u[1]) + ")"))
        else:
            keyc = [c for c in cols if c["key"] in ("PK", "FK")]
            self.rows = [("col", c) for c in keyc]
            other = len(cols) - len(keyc)
            if other:
                self.rows.append(("more", "+ %d more columns" % other))
        self.rowidx = {d["name"]: i for i, (k, d) in enumerate(self.rows) if k == "col"}
        self.h = HDR + RH * len(self.rows)
        self.x = self.y = 0
        self.col = 0

    def rect(self):
        return (self.x, self.y, self.x + self.W, self.y + self.h)


def layout(mode, W, RH, gap, vg, left=50, top=110):
    boxes = {t["name"]: Box(t, mode, W, RH) for t in TABLES}
    gaps = gap if isinstance(gap, (list, tuple)) else [gap] * 3
    colx = [left]
    for gi in gaps:
        colx.append(colx[-1] + W + gi)
    for ci, names in STACKS.items():
        y = top
        for n in names:
            b = boxes[n]
            b.col, b.x, b.y = ci, colx[ci], y
            y += b.h + vg
    L, N = boxes["Locations"], boxes["ClimateNormals"]
    L.y = N.y + N.h / 2 - L.h / 2
    stack = [boxes[n] for n in STACKS[3]]
    total = sum(b.h for b in stack) + vg * (len(stack) - 1)
    y = L.y + L.h / 2 - total / 2
    for b in stack:
        b.y = y
        y += b.h + vg
    return boxes, colx


def clean(path):
    out = []
    for p in path:
        if out and abs(out[-1][0] - p[0]) < 0.01 and abs(out[-1][1] - p[1]) < 0.01:
            continue
        out.append(p)
    i = 1
    while i < len(out) - 1:
        a, b, c = out[i - 1], out[i], out[i + 1]
        if (abs(a[0] - b[0]) < 0.01 and abs(b[0] - c[0]) < 0.01) or \
           (abs(a[1] - b[1]) < 0.01 and abs(b[1] - c[1]) < 0.01):
            out.pop(i)
        else:
            i += 1
    return out


def segs(path):
    return list(zip(path[:-1], path[1:]))


def sbox(s):
    (x1, y1), (x2, y2) = s
    return (min(x1, x2), min(y1, y2), max(x1, x2), max(y1, y2))


def hit(a, b, eps=0.5):
    A, B = sbox(a), sbox(b)
    return not (A[2] < B[0] - eps or B[2] < A[0] - eps or A[3] < B[1] - eps or B[3] < A[1] - eps)


def count_cross(paths):
    n = 0
    for i in range(len(paths)):
        for j in range(i + 1, len(paths)):
            for a in segs(paths[i]):
                for b in segs(paths[j]):
                    if hit(a, b):
                        n += 1
    return n


def plen(path):
    return sum(abs(a[0] - b[0]) + abs(a[1] - b[1]) for a, b in segs(path))


def route(boxes, colx, W, RH, gap, slot=30):
    edges = []
    for f in FK:
        c, p = boxes[f["child"]], boxes[f["parent"]]
        idx = c.rowidx[f["col"]]
        sy = c.y + HDR + RH * (idx + 0.5)
        if c.col < p.col:
            cs, ps = "R", "L"
        elif c.col > p.col:
            cs, ps = "L", "R"
        else:
            cs = ps = "R"
        e = dict(fk=f, c=c, p=p, sy=sy, cs=cs, ps=ps,
                 sx=c.x + (W if cs == "R" else 0))
        edges.append(e)
    groups = {}
    for e in edges:
        groups.setdefault((e["p"].name, e["ps"]), []).append(e)
    for (pn, side), lst in groups.items():
        lst.sort(key=lambda e: e["sy"])
        offs = {1: [0], 2: [-RH / 4, RH / 4], 3: [-RH / 2, 0, RH / 2]}[len(lst)]
        for e, o in zip(lst, offs):
            p = e["p"]
            e["ey"] = p.y + HDR + RH * 0.5 + o
            e["ex"] = p.x + (W if side == "R" else 0)
    gaps = {}
    for e in edges:
        if e["c"].col != e["p"].col:
            gaps.setdefault(min(e["c"].col, e["p"].col), []).append(e)
        else:
            cx = e["sx"] + 50
            e["path"] = clean([(e["sx"], e["sy"]), (cx, e["sy"]), (cx, e["ey"]), (e["ex"], e["ey"])])
    for g, lst in gaps.items():
        n = len(lst)
        gg = gap[g] if isinstance(gap, (list, tuple)) else gap
        center = colx[g] + W + gg / 2.0
        xs = [center + (k - (n - 1) / 2.0) * slot for k in range(n)]
        best = None
        for perm in itertools.permutations(range(n)):
            paths = []
            for i, e in enumerate(lst):
                cx = xs[perm[i]]
                paths.append(clean([(e["sx"], e["sy"]), (cx, e["sy"]), (cx, e["ey"]), (e["ex"], e["ey"])]))
            cost = count_cross(paths) * 100000 + sum(plen(p) for p in paths)
            if best is None or cost < best[0]:
                best = (cost, paths)
        for e, p in zip(lst, best[1]):
            e["path"] = p
    return edges


def text_w(s, size=11):
    return len(s) * size * 0.56 + 14


def place_labels(edges, boxes, labels):
    """labels: list of (text, w, h) aligned with edges. Returns x-parameter per edge or None."""
    placed = []
    result = []
    allsegs = [(i, s) for i, e in enumerate(edges) for s in segs(e["path"])]
    rects = [b.rect() for b in boxes.values()]
    for i, e in enumerate(edges):
        txt, w, h = labels[i]
        path = e["path"]
        total = plen(path)
        cands = []
        acc = 0
        for (a, b) in segs(path):
            L = abs(a[0] - b[0]) + abs(a[1] - b[1])
            horiz = abs(a[1] - b[1]) < 0.01
            for fr in (0.5, 0.4, 0.6, 0.3, 0.7, 0.25, 0.75, 0.2, 0.8, 0.15, 0.85):
                cands.append((0 if horiz else 1, -L, abs(fr - 0.5), a, b, fr, acc + L * fr, L))
            acc += L
        cands.sort(key=lambda c: (c[0], c[1], c[2]))
        chosen = None
        for hz, nl, _, a, b, fr, d, L in cands:
            cx = a[0] + (b[0] - a[0]) * fr
            cy = a[1] + (b[1] - a[1]) * fr
            r = (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)
            ok = True
            if hz == 0 and (r[0] < min(a[0], b[0]) + 16 or r[2] > max(a[0], b[0]) - 16):
                ok = False
            for (bx0, by0, bx1, by1) in rects:
                if not (r[2] < bx0 - 4 or r[0] > bx1 + 4 or r[3] < by0 - 4 or r[1] > by1 + 4):
                    ok = False
            for j, s in allsegs:
                if j == i:
                    continue
                sb = sbox(s)
                if not (r[2] < sb[0] - 3 or r[0] > sb[2] + 3 or r[3] < sb[1] - 3 or r[1] > sb[3] + 3):
                    ok = False
            for pr in placed:
                if not (r[2] < pr[0] - 3 or r[0] > pr[2] + 3 or r[3] < pr[1] - 3 or r[1] > pr[3] + 3):
                    ok = False
            if ok:
                chosen = (r, d)
                break
        if chosen is None:
            print("  WARNING: no collision-free label spot for", e["fk"]["name"])
            c = cands[0]
            fr = c[5]
            cx = c[3][0] + (c[4][0] - c[3][0]) * fr
            cy = c[3][1] + (c[4][1] - c[3][1]) * fr
            chosen = ((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), c[6])
        placed.append(chosen[0])
        result.append(2.0 * chosen[1] / total - 1.0)
    return result


def check_geometry(edges, boxes, name):
    paths = [e["path"] for e in edges]
    cr = count_cross(paths)
    bad = 0
    for e in edges:
        for s in segs(e["path"]):
            sb = sbox(s)
            for b in boxes.values():
                r = b.rect()
                if sb[2] > r[0] + 1 and sb[0] < r[2] - 1 and sb[3] > r[1] + 1 and sb[1] < r[3] - 1:
                    bad += 1
    bl = list(boxes.values())
    ov = 0
    for i in range(len(bl)):
        for j in range(i + 1, len(bl)):
            a, b = bl[i].rect(), bl[j].rect()
            if not (a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1]):
                ov += 1
    print("  [%s] edge crossings/overlaps: %d | edges through boxes: %d | overlapping boxes: %d"
          % (name, cr, bad, ov))
    return cr + bad + ov


# =====================================================================================
# draw.io XML emitters
# =====================================================================================
def vertex(i, value, style, x, y, w, h, parent="1"):
    return ('<mxCell id="%s" value=%s style="%s" vertex="1" parent="%s">'
            '<mxGeometry x="%s" y="%s" width="%s" height="%s" as="geometry"/></mxCell>'
            % (i, quoteattr(value), style, parent, fmt(x), fmt(y), fmt(w), fmt(h)))


KEYCOL = {"PK": "#B26A00", "FK": "#1565C0", "UQ": "#2E7D32"}
KEYFILL = {"PK": "#FFF8E1", "FK": "#E3F2FD"}


def entity_xml(b, mode):
    eid = "ent_" + b.name
    color = COLOR[b.name]
    out = [vertex(eid, b.name,
                  "swimlane;fontStyle=1;align=center;startSize=%d;horizontal=1;collapsible=0;html=1;"
                  "whiteSpace=wrap;fontSize=14;fillColor=%s;strokeColor=%s;fontColor=#FFFFFF;"
                  "swimlaneFillColor=#FFFFFF;strokeWidth=1.5;rounded=0;container=1;" % (HDR, color, color),
                  b.x, b.y, b.W, b.h)]
    if mode == "schema":
        widths = (44, 158, b.W - 44 - 158)
    else:
        widths = (44, b.W - 44)
    for i, (kind, d) in enumerate(b.rows):
        y = HDR + i * b.RH
        base = ("rounded=0;html=1;whiteSpace=nowrap;strokeColor=#D0D0D0;strokeWidth=0.75;align=left;"
                "verticalAlign=middle;spacingLeft=6;fontSize=12;connectable=0;")
        if kind == "col":
            key = d["key"]
            fill = KEYFILL.get(key, "#FFFFFF")
            nm_style = base + "fillColor=%s;fontColor=#212121;%s" % (fill, "fontStyle=1;" if key == "PK" else "")
            k_style = base + "fillColor=%s;fontColor=%s;fontStyle=1;fontSize=11;align=center;spacingLeft=0;" % (
                fill, KEYCOL.get(key, "#212121"))
            out.append(vertex("%s_r%d_k" % (eid, i), key, k_style, 0, y, widths[0], b.RH, eid))
            out.append(vertex("%s_r%d_n" % (eid, i), d["name"], nm_style, widths[0], y, widths[1], b.RH, eid))
            if mode == "schema":
                t = d["type"] + (" IDENTITY" if d["identity"] else "") + (" NULL" if d["null"] else "")
                t_style = base + "fillColor=%s;fontColor=#455A64;fontSize=11;" % fill
                out.append(vertex("%s_r%d_t" % (eid, i), t, t_style, widths[0] + widths[1], y, widths[2], b.RH, eid))
        else:
            st = base + "fillColor=#F2F2F2;fontColor=#616161;fontStyle=2;fontSize=10;"
            out.append(vertex("%s_r%d_f" % (eid, i), d, st, 0, y, b.W, b.RH, eid))
    return out


def edge_xml(e, label, lx, html):
    f = e["fk"]
    c, p = e["c"], e["p"]
    exy = (1 if e["cs"] == "R" else 0, (e["sy"] - c.y) / c.h)
    nxy = (1 if e["ps"] == "R" else 0, (e["ey"] - p.y) / p.h)
    style = ("edgeStyle=none;rounded=0;html=1;startArrow=ERzeroToMany;endArrow=ERmandOne;startFill=0;endFill=0;"
             "startSize=8;endSize=8;strokeColor=#455A64;strokeWidth=1.5;fontSize=11;fontColor=#263238;"
             "labelBackgroundColor=#FFFFFF;exitX=%s;exitY=%.4f;exitDx=0;exitDy=0;exitPerimeter=0;"
             "entryX=%s;entryY=%.4f;entryDx=0;entryDy=0;entryPerimeter=0;" % (exy[0], exy[1], nxy[0], nxy[1]))
    pts = e["path"][1:-1]
    arr = ""
    if pts:
        arr = '<Array as="points">' + "".join('<mxPoint x="%s" y="%s"/>' % (fmt(x), fmt(y)) for x, y in pts) + "</Array>"
    geo = '<mxGeometry x="%.4f" relative="1" as="geometry">%s</mxGeometry>' % (lx, arr) if label else \
          '<mxGeometry relative="1" as="geometry">%s</mxGeometry>' % arr
    return ('<mxCell id="edge_%s" value=%s style="%s" edge="1" parent="1" source="ent_%s" target="ent_%s">%s</mxCell>'
            % (f["name"], quoteattr(label), style, f["child"], f["parent"], geo))


def title_cells(title, subtitle):
    return [
        vertex("title", title, "text;html=1;fontSize=24;fontStyle=1;align=left;verticalAlign=middle;fontColor=#1F2937;",
               50, 20, 1100, 36),
        vertex("subtitle", subtitle, "text;html=1;fontSize=13;align=left;verticalAlign=middle;fontColor=#546E7A;",
               50, 58, 1500, 24),
    ]


def legend_cells(x, y, show_types):
    cells = []
    w = 1000
    cells.append(vertex("legend_box", "", "rounded=0;html=1;fillColor=#FAFAFA;strokeColor=#B0BEC5;dashed=1;", x, y, w, 118))
    cells.append(vertex("legend_title", "Legend", "text;html=1;fontStyle=1;fontSize=13;align=left;verticalAlign=middle;",
                        x + 12, y + 6, 100, 22))
    keytxt = "PK = primary key    FK = foreign key    UQ = unique column"
    if show_types:
        keytxt += "    NULL = nullable (all other columns are NOT NULL)    IDENTITY = auto-increment"
    cells.append(vertex("legend_keys", keytxt, "text;html=1;fontSize=12;align=left;verticalAlign=middle;fontColor=#37474F;",
                        x + 12, y + 30, w - 24, 22))
    # crow's foot sample
    cells.append('<mxCell id="legend_sample" value="" style="edgeStyle=none;html=1;startArrow=ERzeroToMany;endArrow=ERmandOne;'
                 'startFill=0;endFill=0;startSize=8;endSize=8;strokeColor=#455A64;strokeWidth=1.5;" edge="1" parent="1">'
                 '<mxGeometry relative="1" as="geometry"><mxPoint x="%s" y="%s" as="sourcePoint"/>'
                 '<mxPoint x="%s" y="%s" as="targetPoint"/></mxGeometry></mxCell>'
                 % (fmt(x + 24), fmt(y + 70), fmt(x + 124), fmt(y + 70)))
    cells.append(vertex("legend_sample_txt",
                        "Crow's foot:  child end = zero or many (FK side)   |   parent end = exactly one (PK side).  "
                        "Every FK column is NOT NULL, so each child row has exactly one parent.",
                        "text;html=1;fontSize=12;align=left;verticalAlign=middle;fontColor=#37474F;",
                        x + 140, y + 58, w - 152, 24))
    px = x + 12
    for k, (nm, col) in DOMAINS.items():
        cells.append(vertex("legend_sw_" + k, "", "rounded=0;html=1;fillColor=%s;strokeColor=%s;" % (col, col), px, y + 92, 16, 16))
        cells.append(vertex("legend_dom_" + k, nm, "text;html=1;fontSize=12;align=left;verticalAlign=middle;fontColor=#37474F;",
                            px + 22, y + 89, 150, 22))
        px += 200
    return cells


def wrap_file(name, diag_id, cells, pw, ph):
    return ('<mxfile host="app.diagrams.net" agent="Weather-Intelligence-System generator" version="24.0.0">\n'
            '  <diagram id="%s" name="%s">\n'
            '    <mxGraphModel dx="1600" dy="900" grid="1" gridSize="10" guides="1" tooltips="1" connect="1" '
            'arrows="1" fold="1" page="1" pageScale="1" pageWidth="%d" pageHeight="%d" math="0" shadow="0">\n'
            '      <root>\n        <mxCell id="0"/>\n        <mxCell id="1" parent="0"/>\n'
            '%s\n      </root>\n    </mxGraphModel>\n  </diagram>\n</mxfile>\n'
            % (diag_id, escape(name), pw, ph, "\n".join("        " + c for c in cells)))


def build(mode, title, subtitle, W, RH, gap, vg, with_labels, label_mode, extra=None):
    boxes, colx = layout(mode, W, RH, gap, vg)
    edges = route(boxes, colx, W, RH, gap)
    probs = check_geometry(edges, boxes, mode)
    labels = []
    for e in edges:
        f = e["fk"]
        if label_mode == "er":
            t = "%s (1:N)" % f["verb"]
            labels.append((t, text_w(t), 20))
        elif label_mode == "rel":
            t = "%s \u00b7 1:N" % f["col"]
            labels.append((t, text_w(t), 20))
        else:
            labels.append(("", 0, 0))
    lx = place_labels(edges, boxes, labels) if with_labels else [0] * len(edges)
    cells = title_cells(title, subtitle)
    for b in boxes.values():
        cells += entity_xml(b, mode)
    for e, lab, x in zip(edges, labels, lx):
        txt = lab[0]
        cells.append(edge_xml(e, txt if with_labels else "", x, True))
    bottom = max(b.y + b.h for b in boxes.values())
    right = max(b.x + b.W for b in boxes.values()) + 90
    ly = bottom + 50
    cells += legend_cells(50, ly, mode == "schema")
    cy = ly + 135
    if extra:
        more, cy = extra(boxes, 50, cy, right)
        cells += more
    return cells, boxes, edges, lx, labels, right + 40, cy + 40, probs


# ---- extra blocks ---------------------------------------------------------------
def er_extra(boxes, x, y, right):
    note = ("<b>Many-to-many relationship (resolved):</b> Users \u2194 Locations is M:N. It is implemented by the associative "
            "entity <b>AlertSubscriptions</b>, which holds one row per (user, location, channel) and carries the relationship "
            "attributes MinimumSeverity, NotificationChannel, SubscribedAt and IsActive.<br>"
            "<b>Optionality:</b> every foreign key is NOT NULL, so participation of the child entity is mandatory; "
            "parents may have zero children (e.g. a new Location with no station yet).")
    return [vertex("er_note", note, "rounded=1;html=1;whiteSpace=wrap;align=left;verticalAlign=top;spacing=10;fontSize=12;"
                   "fillColor=#FFFDE7;strokeColor=#F9A825;fontColor=#37474F;", x, y, 1000, 92)], y + 92


def rel_extra(boxes, x, y, right):
    rows = ""
    for n, f in enumerate(FK, 1):
        rows += ("<tr><td>R%d</td><td><b>%s</b></td><td>%s</td><td>%s.%s</td><td>1 : N</td><td>%s</td><td>%s</td></tr>"
                 % (n, f["parent"], f["child"], f["child"], f["col"], f["verb"], f["ondelete"]))
    html = ("<table border='1' cellpadding='5' cellspacing='0' style='border-collapse:collapse;width:100%;font-size:12px;'>"
            "<tr style='background:#ECEFF1;font-weight:bold;'><td>#</td><td>Parent (one)</td><td>Child (many)</td>"
            "<td>Foreign key column</td><td>Cardinality</td><td>Relationship</td><td>ON DELETE</td></tr>" + rows +
            "<tr><td colspan='7'><i>Users \u2194 Locations is M:N, resolved by AlertSubscriptions (R10 + R11). "
            "All FKs are NOT NULL; ON UPDATE is NO ACTION for every FK.</i></td></tr></table>")
    h = 30 + 22 * (len(FK) + 2)
    return [vertex("rel_table", html, "rounded=0;html=1;whiteSpace=wrap;align=left;verticalAlign=top;overflow=fill;"
                   "fillColor=#FFFFFF;strokeColor=#B0BEC5;", x, y, 1000, h + 20)], y + h + 20


# =====================================================================================
# Preview renderer (QA only; not draw.io)
# =====================================================================================
def preview(path, boxes, edges, lx, labels, w, h, mode, scale=0.55):
    from PIL import Image, ImageDraw
    im = Image.new("RGB", (int(w * scale), int(h * scale)), "white")
    d = ImageDraw.Draw(im)
    S = lambda v: v * scale
    for b in boxes.values():
        d.rectangle([S(b.x), S(b.y), S(b.x + b.W), S(b.y + b.h)], outline=COLOR[b.name], fill="white", width=2)
        d.rectangle([S(b.x), S(b.y), S(b.x + b.W), S(b.y + HDR)], fill=COLOR[b.name])
        d.text((S(b.x + 6), S(b.y + 8)), b.name, fill="white")
        for i, (k, dd) in enumerate(b.rows):
            yy = b.y + HDR + i * b.RH
            d.line([S(b.x), S(yy), S(b.x + b.W), S(yy)], fill="#ccc")
            if k == "col":
                d.text((S(b.x + 4), S(yy + 6)), "%s %s" % (dd["key"], dd["name"]), fill="black")
            else:
                d.text((S(b.x + 4), S(yy + 6)), dd, fill="#555")
    for e, x, lab in zip(edges, lx, labels):
        pts = [(S(px), S(py)) for px, py in e["path"]]
        d.line(pts, fill="#d32f2f", width=2)
        d.ellipse([pts[0][0] - 3, pts[0][1] - 3, pts[0][0] + 3, pts[0][1] + 3], fill="black")
        d.rectangle([pts[-1][0] - 3, pts[-1][1] - 3, pts[-1][0] + 3, pts[-1][1] + 3], fill="blue")
        if lab[0]:
            tot = plen(e["path"])
            dist = (x + 1) / 2 * tot
            acc = 0
            for a, b in segs(e["path"]):
                L = abs(a[0] - b[0]) + abs(a[1] - b[1])
                if acc + L >= dist:
                    fr = (dist - acc) / L if L else 0
                    cx, cy = a[0] + (b[0] - a[0]) * fr, a[1] + (b[1] - a[1]) * fr
                    d.rectangle([S(cx - lab[1] / 2), S(cy - lab[2] / 2), S(cx + lab[1] / 2), S(cy + lab[2] / 2)],
                                fill="#fff59d", outline="#999")
                    d.text((S(cx - lab[1] / 2 + 3), S(cy - 6)), lab[0].replace("|", " / ")[:26], fill="black")
                    break
                acc += L
    im.save(path)


# =====================================================================================
# Specification document (auto-generated from the same spec)
# =====================================================================================
def spec_markdown():
    L = []
    L.append("# Schema Specification (auto-generated)\n")
    L.append("> Generated by `diagrams/generate_diagrams.py` from the same specification that produces the three "
             "`.drawio` files, so the diagrams and this document cannot drift apart. "
             "The T-SQL scripts (Phase 4) must be written to match this file.\n")
    L.append("Database: `WeatherIntelligenceDB` (Microsoft SQL Server, T-SQL). "
             "Tables: **%d**, foreign keys: **%d**.\n" % (len(TABLES), len(FK)))
    L.append("Creation order (FK dependency order): " + " \u2192 ".join("`%s`" % t["name"] for t in TABLES) + "\n")
    for t in TABLES:
        L.append("## %s\n" % t["name"])
        L.append("*%s*  Domain: %s.\n" % (t["purpose"], DOMAINS[t["domain"]][0]))
        L.append("| # | Column | SQL Server type | NULL | Key | Default | CHECK |")
        L.append("|---|--------|-----------------|------|-----|---------|-------|")
        for i, c in enumerate(t["cols"], 1):
            typ = c["type"] + (" IDENTITY(1,1)" if c["identity"] else "")
            L.append("| %d | `%s` | %s | %s | %s | %s | %s |" % (
                i, c["name"], typ, "NULL" if c["null"] else "NOT NULL", c["key"] or "",
                ("`%s`" % c["default"]) if c["default"] else "", ("`%s`" % c["check"]) if c["check"] else ""))
        extra = []
        for u in t["uq"]:
            extra.append("- UNIQUE `%s` (%s)" % (u[0], ", ".join(u[1])))
        for c in t["cols"]:
            if c["key"] == "UQ":
                extra.append("- UNIQUE `UQ_%s_%s` (%s)" % (t["name"], c["name"], c["name"]))
        for k in t["tchecks"]:
            extra.append("- Table CHECK: `%s`" % k)
        fks = [f for f in FK if f["child"] == t["name"]]
        for f in fks:
            extra.append("- FOREIGN KEY `%s` (%s) REFERENCES `%s`(%s) ON DELETE %s ON UPDATE NO ACTION" % (
                f["name"], f["col"], f["parent"], TBY[f["parent"]]["cols"][0]["name"], f["ondelete"]))
        if extra:
            L.append("")
            L += extra
        L.append("")
    L.append("## Relationship summary\n")
    L.append("| # | Parent (1) | Child (N) | FK column | Verb | ON DELETE | Constraint name |")
    L.append("|---|-----------|-----------|-----------|------|-----------|-----------------|")
    for n, f in enumerate(FK, 1):
        L.append("| R%d | %s | %s | %s | %s | %s | `%s` |" % (n, f["parent"], f["child"], f["col"], f["verb"], f["ondelete"], f["name"]))
    L.append("")
    L.append("## Mermaid ER overview (supplementary)\n")
    L.append("```mermaid\nerDiagram")
    for f in FK:
        L.append('    %s ||--o{ %s : "%s"' % (f["parent"], f["child"], f["verb"]))
    for t in TABLES:
        L.append("    %s {" % t["name"])
        for c in t["cols"]:
            if c["key"] in ("PK", "FK"):
                L.append("        %s %s %s" % (c["type"].split("(")[0].lower(), c["name"], c["key"]))
        L.append("    }")
    L.append("```\n")
    return "\n".join(L)


# =====================================================================================
# Validation: diagrams must match the spec
# =====================================================================================
def validate(path, mode):
    import xml.etree.ElementTree as ET
    tree = ET.parse(path)
    cells = {c.get("id"): c for c in tree.getroot().iter("mxCell")}
    ok = True
    ents = [i for i in cells if i.startswith("ent_") and i.count("_") == 1]
    if sorted(ents) != sorted("ent_" + t["name"] for t in TABLES):
        print("  MISMATCH: entity set"); ok = False
    for t in TABLES:
        eid = "ent_" + t["name"]
        names = [c.get("value") for i, c in cells.items() if i.startswith(eid + "_r") and i.endswith("_n")]
        want = [c["name"] for c in t["cols"]] if mode != "rel" else [c["name"] for c in t["cols"] if c["key"] in ("PK", "FK")]
        if names != want:
            print("  MISMATCH columns of", t["name"], names, want); ok = False
        if mode == "schema":
            types = [c.get("value") for i, c in cells.items() if i.startswith(eid + "_r") and i.endswith("_t")]
            want_t = [c["type"] + (" IDENTITY" if c["identity"] else "") + (" NULL" if c["null"] else "") for c in t["cols"]]
            if types != want_t:
                print("  MISMATCH types of", t["name"]); ok = False
    edges = [c for i, c in cells.items() if i.startswith("edge_")]
    if len(edges) != len(FK):
        print("  MISMATCH edge count"); ok = False
    for f in FK:
        e = cells.get("edge_" + f["name"])
        if e is None or e.get("source") != "ent_" + f["child"] or e.get("target") != "ent_" + f["parent"]:
            print("  MISMATCH edge", f["name"]); ok = False
        if f["col"] not in [c["name"] for c in TBY[f["child"]]["cols"]]:
            print("  MISMATCH fk column", f["name"]); ok = False
    print("  [%s] diagram \u2194 spec validation: %s" % (os.path.basename(path), "OK" if ok else "FAILED"))
    return ok


def main():
    want_preview = "--preview" in sys.argv
    out = os.path.join(ROOT, "diagrams")
    jobs = [
        ("schema", "Database_Schema.drawio", "Database Schema", "database_schema",
         "Database Schema Diagram (SQL Server physical design)",
         "WeatherIntelligenceDB  \u00b7  Microsoft SQL Server (T-SQL)  \u00b7  10 tables, 11 foreign keys  \u00b7  3NF",
         324, 26, [180, 170, 170], 60, False, "none", None),
        ("rel", "Database_Relationships.drawio", "Database Relationships", "database_relationships",
         "Database Relationships Overview",
         "Key columns only (PK and FK). Each line = one foreign key, labelled with relationship, FK column and cardinality. "
         "Full column lists: Database_Schema.drawio",
         230, 26, [420, 360, 280], 80, True, "rel", rel_extra),
    ]
    total_bad = 0
    for mode, fname, dname, did, title, sub, W, RH, gap, vg, lab, lmode, extra in jobs:
        print(fname)
        cells, boxes, edges, lx, labels, pw, ph, probs = build(mode, title, sub, W, RH, gap, vg, lab, lmode, extra)
        total_bad += probs
        p = os.path.join(out, fname)
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(wrap_file(dname, did, cells, int(pw), int(ph)))
        if not validate(p, mode):
            total_bad += 1
        if want_preview:
            preview("/tmp/preview_%s.png" % mode, boxes, edges, lx, labels, pw, ph, mode)
    with open(os.path.join(ROOT, "documentation", "schema_specification.md"), "w", encoding="utf-8") as fh:
        fh.write(spec_markdown())
    print("done; problems:", total_bad)
    return 1 if total_bad else 0


if __name__ == "__main__":
    sys.exit(main())
