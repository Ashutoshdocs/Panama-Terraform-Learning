import json
import os
import uuid
from datetime import datetime, timezone

from flask import Flask, flash, redirect, render_template_string, request, url_for

app = Flask(__name__)
app.secret_key = os.environ.get("FLASK_SECRET_KEY", "workspace-demo-change-this")

ENVIRONMENT = os.environ.get("APP_ENVIRONMENT", "not-configured").upper()
LOCATION = os.environ.get("APP_LOCATION", "Azure")
PLAN = os.environ.get("APP_SERVICE_TIER", "B1")
STORAGE_ACCOUNT = os.environ.get("STORAGE_ACCOUNT_NAME", "not-configured")
STORAGE_URL = os.environ.get("STORAGE_ACCOUNT_URL", "")
CONTAINER = os.environ.get("STORAGE_CONTAINER_NAME", "appdata")

PAGE = r"""
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Azure Workspace App · {{ env }}</title>
<style>
:root{--bg:#0b1220;--panel:#111c30;--panel2:#17253d;--text:#edf4ff;--muted:#9fb0c9;--accent:#69d3ff;--line:#2b3c58}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(circle at 12% 0%,#18365a 0,#0b1220 42%);color:var(--text);font:16px/1.55 Inter,Segoe UI,Arial,sans-serif;min-height:100vh}
.wrap{max-width:1080px;margin:auto;padding:34px 22px 60px}.top{display:flex;align-items:center;justify-content:space-between;gap:20px;margin-bottom:40px}
.brand{display:flex;align-items:center;gap:12px;font-weight:750;letter-spacing:.2px}.logo{width:42px;height:42px;border-radius:13px;background:linear-gradient(135deg,#55d6ff,#7976ff);display:grid;place-items:center;color:#071426;font-weight:900;font-size:21px}
.pill{border:1px solid var(--line);background:#14233a;color:#b9cce5;border-radius:999px;padding:7px 13px;font-size:12px;letter-spacing:1px;font-weight:750}
.hero{display:grid;grid-template-columns:1.2fr .8fr;gap:24px;align-items:stretch}.intro,.status,.formcard,.records{background:linear-gradient(145deg,rgba(23,37,61,.96),rgba(15,27,46,.96));border:1px solid var(--line);border-radius:22px;box-shadow:0 20px 55px #0003}
.intro{padding:34px}.eyebrow{color:var(--accent);text-transform:uppercase;font-size:12px;letter-spacing:2px;font-weight:800}.intro h1{font-size:clamp(34px,5vw,54px);line-height:1.06;margin:14px 0}.intro p{color:var(--muted);max-width:600px}.env{display:inline-flex;align-items:center;gap:9px;margin-top:18px;padding:10px 15px;border-radius:12px;background:#12334a;border:1px solid #286181;color:#dff7ff;font-weight:800}.dot{width:9px;height:9px;border-radius:50%;background:#55e0a3;box-shadow:0 0 12px #55e0a3}
.status{padding:25px}.status h2,.formcard h2,.records h2{font-size:17px;margin:0 0 17px}.stat{padding:13px 0;border-bottom:1px solid var(--line)}.stat:last-child{border:0}.label{color:var(--muted);font-size:12px;text-transform:uppercase;letter-spacing:1px}.value{font-weight:700;margin-top:3px;overflow-wrap:anywhere}
.content{display:grid;grid-template-columns:1fr 1fr;gap:24px;margin-top:24px}.formcard,.records{padding:27px}label{display:block;color:#c5d4e8;font-size:13px;font-weight:700;margin:14px 0 7px}input,textarea{width:100%;border:1px solid #344967;border-radius:11px;background:#0d192b;color:var(--text);padding:13px 14px;font:inherit;outline:none}input:focus,textarea:focus{border-color:var(--accent);box-shadow:0 0 0 3px #69d3ff20}textarea{min-height:115px;resize:vertical}.btn{margin-top:17px;border:0;border-radius:11px;padding:13px 18px;background:linear-gradient(100deg,#58d5ff,#8d8aff);color:#071426;font-weight:850;cursor:pointer}.hint{color:var(--muted);font-size:13px;margin-top:14px}.notice{padding:12px 14px;border-radius:10px;background:#123b36;border:1px solid #267a67;color:#bdf8e7;margin-bottom:17px}.recorditem{padding:14px 0;border-bottom:1px solid var(--line);color:#c7d5e8}.recorditem:last-child{border:0}.foot{color:#7589a6;font-size:12px;margin-top:28px;text-align:center}
@media(max-width:760px){.hero,.content{grid-template-columns:1fr}.top{align-items:flex-start;flex-direction:column}.intro{padding:26px}}
</style>
</head>
<body><div class="wrap">
<header class="top"><div class="brand"><div class="logo">A</div><div>AZURE WORKSPACE LAB<br><span style="font-size:11px;color:#91a6c3;font-weight:500">Terraform · App Service · Blob Storage</span></div></div><div class="pill">LIVE ENVIRONMENT DASHBOARD</div></header>
<section class="hero">
<div class="intro"><div class="eyebrow">One codebase · Separate Terraform states</div><h1>Your Azure app.<br>Every environment.</h1><p>This small web application is deployed from one Terraform configuration into independent workspaces. Submit a note and the app saves it in the private Blob container for this environment.</p><div class="env"><span class="dot"></span>{{ env }} ENVIRONMENT</div></div>
<aside class="status"><h2>Environment details</h2><div class="stat"><div class="label">Active workspace</div><div class="value">{{ env }}</div></div><div class="stat"><div class="label">Azure region</div><div class="value">{{ location }}</div></div><div class="stat"><div class="label">App Service tier</div><div class="value">{{ plan }} · Linux</div></div><div class="stat"><div class="label">Storage account</div><div class="value">{{ storage }}</div></div><div class="stat"><div class="label">Blob container</div><div class="value">{{ container }}</div></div></aside>
</section>
<section class="content">
<div class="formcard"><h2>Save an environment note</h2>
{% with messages = get_flashed_messages() %}{% if messages %}<div class="notice">{{ messages[0] }}</div>{% endif %}{% endwith %}
<form method="post" action="/save"><label for="name">Your name</label><input id="name" name="name" placeholder="e.g. Cloud Engineer" maxlength="80" required><label for="message">Message / deployment note</label><textarea id="message" name="message" placeholder="Write a note to store in this environment's Blob Storage..." maxlength="2000" required></textarea><button class="btn" type="submit">Save to Azure Blob Storage →</button></form><div class="hint">Data is stored as a JSON blob using the Web App's managed identity. No storage key is used.</div>
</div>
<div class="records"><h2>How the data flow works</h2><div class="recorditem"><strong>01 · Browser</strong><br><span class="hint">User submits the form over HTTPS.</span></div><div class="recorditem"><strong>02 · Azure App Service</strong><br><span class="hint">Python Flask app receives and validates the input.</span></div><div class="recorditem"><strong>03 · Managed Identity</strong><br><span class="hint">DefaultAzureCredential obtains an app identity token.</span></div><div class="recorditem"><strong>04 · Azure Blob Storage</strong><br><span class="hint">JSON record is written to the private appdata container.</span></div></div>
</section><div class="foot">Terraform workspace: {{ env|lower }} · App Service B1 · Storage Standard LRS</div>
</div></body></html>
"""

def get_blob_container():
    if not STORAGE_URL:
        raise RuntimeError("Storage account URL is not configured.")
    from azure.identity import DefaultAzureCredential
    from azure.storage.blob import BlobServiceClient
    credential = DefaultAzureCredential()
    service = BlobServiceClient(account_url=STORAGE_URL, credential=credential)
    return service.get_container_client(CONTAINER)

@app.get("/")
def home():
    return render_template_string(
        PAGE, env=ENVIRONMENT, location=LOCATION, plan=PLAN,
        storage=STORAGE_ACCOUNT, container=CONTAINER
    )

@app.post("/save")
def save():
    name = request.form.get("name", "").strip()
    message = request.form.get("message", "").strip()
    if not name or not message:
        flash("Please provide both your name and a message.")
        return redirect(url_for("home"))

    record = {
        "id": str(uuid.uuid4()),
        "environment": ENVIRONMENT.lower(),
        "name": name[:80],
        "message": message[:2000],
        "created_utc": datetime.now(timezone.utc).isoformat()
    }

    try:
        container = get_blob_container()
        blob_name = f"submissions/{record['id']}.json"
        blob = container.get_blob_client(blob_name)
        blob.upload_blob(json.dumps(record, ensure_ascii=False, indent=2), overwrite=False)
        flash(f"Saved successfully to Azure Blob Storage ({blob_name}).")
    except Exception as exc:
        app.logger.exception("Blob upload failed")
        flash(f"Storage write failed: {type(exc).__name__}. Check managed identity RBAC and retry after role propagation.")
    return redirect(url_for("home"))

@app.get("/health")
def health():
    return {"status": "ok", "environment": ENVIRONMENT.lower()}
