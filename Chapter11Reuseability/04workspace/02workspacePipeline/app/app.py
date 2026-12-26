import json
import os
from datetime import datetime, timezone
from uuid import uuid4

from flask import Flask, flash, redirect, render_template_string, request, url_for
from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient

app = Flask(__name__)
app.secret_key = os.environ.get("FLASK_SECRET_KEY", "replace-this-demo-secret")

ENVIRONMENT = os.environ.get("ENVIRONMENT_NAME", "local").upper()
ACCOUNT_URL = os.environ.get("AZURE_STORAGE_ACCOUNT_URL")
CONTAINER = os.environ.get("AZURE_STORAGE_CONTAINER", "appdata")

PAGE = """
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Panama Terraform | {{ env }}</title>
<style>
:root{color-scheme:dark}*{box-sizing:border-box}body{margin:0;font-family:Inter,Segoe UI,Arial,sans-serif;background:#0b1020;color:#eef2ff}
.wrap{max-width:1050px;margin:0 auto;padding:52px 22px}.top{display:flex;justify-content:space-between;align-items:center;gap:16px}
.logo{font-weight:800;letter-spacing:.08em;color:#a5b4fc}.pill{border:1px solid #334155;border-radius:999px;padding:9px 14px;color:#cbd5e1;font-size:13px}
h1{font-size:clamp(34px,6vw,58px);line-height:1.05;margin:58px 0 16px;letter-spacing:-.04em}
.grad{background:linear-gradient(90deg,#a5b4fc,#67e8f9);background-clip:text;color:transparent}
.sub{color:#aab6ce;font-size:18px;max-width:680px;line-height:1.7}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:16px;margin:34px 0}
.card{background:#141c31;border:1px solid #27344f;border-radius:18px;padding:22px}
.label{font-size:12px;color:#94a3b8;text-transform:uppercase;letter-spacing:.12em}.value{font-size:20px;font-weight:700;margin-top:10px;overflow-wrap:anywhere}
form{background:#141c31;border:1px solid #27344f;border-radius:18px;padding:24px;max-width:700px}
input,textarea{width:100%;margin:10px 0 16px;background:#0b1020;border:1px solid #334155;border-radius:10px;padding:13px;color:white;font:inherit}
textarea{min-height:110px;resize:vertical}button{background:#818cf8;color:#0b1020;border:0;border-radius:10px;padding:13px 20px;font-weight:800;cursor:pointer}
.flash{padding:12px;border-radius:10px;background:#123b36;color:#99f6e4;margin:16px 0}.foot{margin-top:38px;color:#64748b;font-size:13px}
</style></head>
<body><main class="wrap">
<div class="top"><div class="logo">PANAMA / TERRAFORM LAB</div><div class="pill">{{ env }} ENVIRONMENT</div></div>
<h1>Infrastructure that<br><span class="grad">ships with confidence.</span></h1>
<p class="sub">A GitHub Actions deployment demo. Each environment has its own Terraform state container and its own Azure resources.</p>
<div class="grid">
<div class="card"><div class="label">Environment</div><div class="value">{{ env }}</div></div>
<div class="card"><div class="label">Compute tier</div><div class="value">Basic B1 · Linux</div></div>
<div class="card"><div class="label">Blob container</div><div class="value">{{ container }}</div></div>
<div class="card"><div class="label">Storage</div><div class="value">Private · LRS</div></div>
</div>
{% with messages = get_flashed_messages() %}{% for message in messages %}<div class="flash">{{ message }}</div>{% endfor %}{% endwith %}
<form method="post" action="/submit"><h2>Save an environment note</h2>
<label>Your name</label><input name="name" required maxlength="80" placeholder="e.g. Terraform learner">
<label>Note</label><textarea name="note" required maxlength="2000" placeholder="What did you deploy or learn?"></textarea>
<button type="submit">Save note to Azure Blob</button></form>
<div class="foot">Saved as a JSON blob using the Web App's managed identity. No storage account key is stored in application settings.</div>
</main></body></html>
"""

def save_note(payload):
    if not ACCOUNT_URL:
        raise RuntimeError("Storage account URL is not configured.")
    credential = DefaultAzureCredential()
    service = BlobServiceClient(account_url=ACCOUNT_URL, credential=credential)
    blob_name = f"notes/{datetime.now(timezone.utc):%Y/%m/%d}/{uuid4()}.json"
    service.get_blob_client(container=CONTAINER, blob=blob_name).upload_blob(
        json.dumps(payload, indent=2), overwrite=False
    )

@app.get("/")
def home():
    return render_template_string(PAGE, env=ENVIRONMENT, container=CONTAINER)

@app.post("/submit")
def submit():
    payload = {
        "id": str(uuid4()),
        "environment": ENVIRONMENT,
        "name": request.form.get("name", "").strip(),
        "note": request.form.get("note", "").strip(),
        "created_utc": datetime.now(timezone.utc).isoformat(),
    }
    try:
        save_note(payload)
        flash("Your note was saved successfully to Azure Blob Storage.")
    except Exception as exc:
        app.logger.exception("Unable to save note")
        flash(f"Save failed. Check managed identity RBAC and app settings. Details: {exc}")
    return redirect(url_for("home"))

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
