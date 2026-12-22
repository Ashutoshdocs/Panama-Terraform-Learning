# Power BI + Google Drive / Google Sheets — Scheduled Refresh Lab

## 1. Objective

Connect Power BI to business data stored in Google Drive, build a report, publish it to Power BI Service / Microsoft Fabric, and configure scheduled refresh.

**Recommended supported path for this lab:**

```text
Excel demo workbook (.xlsx)
        |
        v
Upload to Google Drive
        |
        v
Open with Google Sheets and convert to a native Google spreadsheet
        |
        v
Power BI Desktop — Google Sheets connector (Google account OAuth)
        |
        v
Publish report and semantic model to Power BI Service / Fabric
        |
        v
Configure cloud data-source credentials and scheduled refresh
```

**No Azure VM, On-premises Data Gateway, or VNet Data Gateway is required for this Google Sheets cloud connector scenario.**

### Important distinction: Google Drive file vs Google Sheets

Power BI's native connector documented by Microsoft is the **Google Sheets** connector. It accepts a Google Sheets URL that begins with:

`https://docs.google.com/spreadsheets/d/`

It is not a general-purpose native connector for reading any arbitrary `.xlsx` file directly from Google Drive as a Drive file. For this lab, upload the provided Excel workbook and convert it to Google Sheets first.

If the requirement is specifically to read an unconverted `.xlsx` file directly from Google Drive, this native Google Sheets procedure is not the correct connector. Consider a supported third-party connector, a controlled copy/sync into OneDrive or SharePoint, or a data ingestion pipeline. Do not assume that a Google Drive sharing link or `drive.google.com/file/d/...` URL is a supported Power BI source URL.

---

## 2. Lab files and sample data

Download the accompanying workbook:

`PowerBI_GoogleDrive_Demo_Data.xlsx`

It contains:

- `Sales` worksheet — sample transaction data with a `SalesData` Excel table.
- `Targets` worksheet — monthly sales targets by region.
- `Instructions` worksheet — conversion and refresh-test notes.

The sample transaction data contains fields:

| Column | Description |
|---|---|
| SaleID | Unique transaction identifier |
| SaleDate | Transaction date |
| Product | Product name |
| Category | Product category |
| Region | Sales region |
| Salesperson | Person responsible for the sale |
| Quantity | Units sold |
| UnitPrice | Price per unit |
| DiscountPct | Discount percentage |
| Revenue | Revenue after discount |
| PaymentMethod | Payment method |

Use unique `SaleID` values when adding test rows.

---

## 3. Prerequisites

1. A Google account with access to Google Drive and Google Sheets.
2. Power BI Desktop.
3. Power BI Service / Microsoft Fabric account.
4. Permission to publish to a workspace.
5. A Power BI license/capacity that allows the intended semantic model and refresh features.

Microsoft's Google Sheets connector supports Import and Google Account authentication. Shared drives are supported. Review the connector documentation for current capabilities and limitations.

Official connector documentation:
https://learn.microsoft.com/en-us/power-query/connectors/google-sheets

---

## 4. Step 1 — Upload the Excel workbook to Google Drive

1. Open https://drive.google.com/.
2. Sign in to the Google account that will be used for the Power BI connection.
3. Select **New**.
4. Select **File upload**.
5. Choose `PowerBI_GoogleDrive_Demo_Data.xlsx`.
6. Wait for the upload to finish.
7. Confirm the workbook appears in My Drive or the intended Shared Drive folder.

At this point, the file is still an Excel `.xlsx` file in Google Drive. Do not copy the `drive.google.com/file/d/...` URL into the Power BI Google Sheets connector.

---

## 5. Step 2 — Convert the Excel workbook to Google Sheets

1. In Google Drive, right-click `PowerBI_GoogleDrive_Demo_Data.xlsx`.
2. Choose **Open with → Google Sheets**.
3. Google Sheets opens the Excel workbook.
4. Convert it to a native Google spreadsheet:
   - In the Google Sheets interface, use **File → Save as Google Sheets**, if shown; or
   - Use the available **Save as Google Sheets / Convert** option in the interface.
5. Google creates a new native Google spreadsheet. The original `.xlsx` file may remain in Drive.
6. Rename the new spreadsheet to `PowerBI-GoogleDrive-Sales-Demo`.
7. Confirm the workbook tabs are present:
   - `Sales`
   - `Targets`
   - `Instructions`
8. Open the `Sales` tab and verify that the Revenue values are calculated and visible.

**Important:** Conversion creates a Google spreadsheet. Power BI will connect to this new spreadsheet, not the original `.xlsx` object.

### Prepare a stable source

- Keep the Google spreadsheet in a stable Drive location.
- Do not rename or delete the connected spreadsheet after configuring Power BI.
- Give the Google account used for OAuth at least Viewer access; Editor access is needed if that account will modify the sheet.
- For a Shared Drive, ensure the connecting Google identity has access to the file and shared drive.

---

## 6. Step 3 — Copy the Google Sheets URL

1. Open the converted Google spreadsheet.
2. Copy the full URL from the browser address bar.

It should resemble:

`https://docs.google.com/spreadsheets/d/SPREADSHEET_ID/edit#gid=0`

The ID is the text between `/d/` and `/edit`.

Use the full Google Sheets URL in Power BI. Do not use:
- A Google Drive file preview URL.
- A `drive.google.com/file/d/...` URL.
- A locally synced Windows path.
- A public "Anyone with the link" URL as a substitute for OAuth.

Keep the spreadsheet private and use Google account authentication.

---

## 7. Step 4 — Connect from Power BI Desktop

1. Open Power BI Desktop.
2. Select **Home → Get data → More**.
3. Search for **Google Sheets**.
4. Select the **Google Sheets** connector.
5. Select **Connect**.
6. Paste the full Google Sheets URL copied in Step 3.
7. Select **OK / Next**.
8. When prompted, select **Sign in**.
9. Complete Google's sign-in flow in the browser.
10. Select the Google account that has access to the spreadsheet.
11. Review and approve the requested access.
12. Return to Power BI Desktop.
13. Select **Connect**.

### Navigator

1. Wait for Navigator to display available worksheets/tables.
2. Select `Sales`.
3. Optionally select `Targets`.
4. Select **Transform Data** to inspect and clean the data before loading.

If the connector asks for credentials again, use **Google Account** authentication for the Google Sheets data source.

---

## 8. Step 5 — Transform and load the data

In Power Query Editor:

1. Select the `Sales` query.
2. Verify the column headers.
3. Set data types:
   - `SaleID`: Whole Number
   - `SaleDate`: Date
   - `Product`: Text
   - `Category`: Text
   - `Region`: Text
   - `Salesperson`: Text
   - `Quantity`: Whole Number
   - `UnitPrice`: Decimal Number or Fixed Decimal Number
   - `DiscountPct`: Decimal Number / Percentage
   - `Revenue`: Decimal Number or Fixed Decimal Number
   - `PaymentMethod`: Text
4. Check that `SaleID` is unique.
5. Check that Revenue is numeric and contains no errors.
6. If loading `Targets`, set `MonthlyTarget` to a numeric/currency type.
7. Select **Close & Apply**.

If Google Sheets displays a blank or unexpected first row, inspect the query's header promotion and sheet range. Ensure the source sheet has one header row and no merged cells in the data range.

---

## 9. Step 6 — Build the report

Create a measure:

```DAX
Total Revenue = SUM(Sales[Revenue])
```

Additional measures:

```DAX
Total Units = SUM(Sales[Quantity])

Transaction Count = DISTINCTCOUNT(Sales[SaleID])

Average Order Value =
DIVIDE([Total Revenue], [Transaction Count])
```

Suggested visuals:

1. Card — Total Revenue.
2. Card — Total Units.
3. Card — Transaction Count.
4. Bar chart — Total Revenue by Region.
5. Column chart — Total Revenue by Product.
6. Donut chart — Revenue by Category.
7. Table — SaleID, SaleDate, Product, Region, Quantity, Revenue.
8. Slicer — SaleDate.
9. Slicer — Region.

Save the Power BI Desktop file as:

`PowerBI-GoogleDrive-Demo.pbix`

---

## 10. Step 7 — Publish to Power BI Service / Fabric

1. In Power BI Desktop, select **Home → Publish**.
2. Sign in with the organizational Power BI account.
3. Select the target workspace.
4. Wait for publishing to finish.
5. Open https://app.powerbi.com/ or https://app.fabric.microsoft.com/.
6. Open the workspace.
7. Confirm the report and semantic model were published.

The Google account used to access Google Sheets and the Microsoft account used for Power BI are separate identities. Sign in to each service with the correct account.

---

## 11. Step 8 — Configure cloud data-source credentials

1. In Power BI Service, open the workspace.
2. Locate the semantic model.
3. Open **Settings**.
4. Find **Data source credentials** or the relevant **Gateway and cloud connections** section. The exact UI placement can vary as the settings experience changes.
5. Locate the Google Sheets source.
6. Select **Edit credentials** or **Sign in** if required.
7. Select **OAuth2 / Google Account** authentication, where shown.
8. Sign in using the Google account that has access to the converted Google spreadsheet.
9. Set the appropriate privacy level, such as **Organizational**, if that matches your organization's data classification and policy.
10. Save the credentials.

For a cloud Google Sheets source, you should not need to select an On-premises or VNet gateway. Power BI connects to the supported cloud source using its cloud connector and stored OAuth credentials.

If the service indicates that the source is not configured, re-authenticate and verify that the semantic model is using the native Google Sheets connector rather than a local file path or a hand-built web URL.

---

## 12. Step 9 — Configure scheduled refresh

1. Open the semantic model's **Settings**.
2. Find **Refresh** / **Scheduled refresh**.
3. Turn **Configure a refresh schedule** on.
4. Choose **Daily**.
5. Select the time zone appropriate for the team. For India, choose `(UTC+05:30) Chennai, Kolkata, Mumbai, New Delhi`.
6. Add test refresh times, for example:
   - 09:00
   - 12:00
   - 18:00
7. Enable refresh failure notifications.
8. Select **Apply**.

The number of daily refresh slots depends on the workspace/semantic-model capacity and license. Check the current Power BI refresh limits for your capacity.

### Manual test

Before waiting for the scheduled time:

1. Open the semantic model.
2. Select **Refresh now**.
3. Open **Refresh history**.
4. Confirm that the refresh completed successfully.

Official scheduled refresh guide:
https://learn.microsoft.com/en-us/power-bi/connect-data/refresh-scheduled-refresh

---

## 13. Step 10 — Demonstrate that refresh works

### 13.1 Add a new row to Google Sheets

1. Open the converted Google spreadsheet.
2. Select the `Sales` tab.
3. Add a new row below the existing transactions.

Example:

| SaleID | SaleDate | Product | Category | Region | Salesperson | Quantity | UnitPrice | DiscountPct | Revenue | PaymentMethod |
|---:|---|---|---|---|---|---:|---:|---:|---:|---|
| 1016 | 2026-12-07 | Laptop | Electronics | Chennai | Meera | 1 | 75000 | 0.05 | 71250 | UPI |

Calculate Revenue as:

`Quantity * UnitPrice * (1 - DiscountPct)`

For the example:

`1 * 75000 * (1 - 0.05) = 71250`

If you enter the row manually, enter a numeric Revenue value or a Google Sheets formula such as:

`=G17*H17*(1-I17)`

Adjust the row number to match the actual sheet.

### 13.2 Trigger refresh

1. Go to Power BI Service.
2. Open the workspace.
3. Select the semantic model.
4. Select **Refresh now**.
5. Wait for completion.
6. Open the report.
7. Confirm Chennai appears in the Region chart and the new transaction appears in the table.

### Expected totals

The supplied sample data has an original revenue total of **₹654,960** (matching the Revenue values visible in the Google Sheets screenshot).

After adding the sample Chennai row with revenue ₹71,250, the expected total is:

**₹726,210**

If your totals differ, inspect the Revenue column, discounts, data types, and whether the new row was included in the Google Sheets source range.


---

## 14. Lessons from the actual Power BI setup — issues and fixes

This section records the issues encountered while following this lab and the exact fixes.

### Issue A — Power Query Editor did not show Publish

**What happened:** The user was still inside Power Query Editor. The Publish command is not available in this editor.

**Fix:**

1. In Power Query Editor, select **Home → Close & Apply** in the upper-left corner.
2. Wait for Power BI Desktop to return to the main report canvas and finish loading the model.
3. In the main Power BI Desktop window, select **Home → Publish**.
4. Sign in with the Microsoft work/school account used for Power BI Service.
5. Select the destination workspace, for example **My workspace** or a named Fabric workspace.
6. Wait for the publish-completed message.

**Teaching point:** `Close & Apply` returns from Power Query Editor to Power BI Desktop. `Publish` is performed from the main Power BI Desktop window.

### Issue B — Power Query showed only the `Instructions` query

**What happened:** In the screenshot, Power Query Editor showed one query named `Instructions`, with two columns (`Column1` and `Column2`). That means the Instructions worksheet was selected in Navigator, rather than the Sales worksheet needed for the report.

**Fix option 1 — Change the Navigation step:**

1. In Power Query Editor, select the `Instructions` query.
2. In the right-side **Applied steps** panel, locate **Navigation** / **Navigation 1**.
3. Select the gear icon next to that step, if available.
4. In the Navigator selection, choose `Sales` instead of `Instructions`.
5. Confirm the Sales preview contains fields such as `SaleID`, `SaleDate`, `Product`, `Region`, `Quantity`, `UnitPrice`, `DiscountPct`, and `Revenue`.
6. Rename the query to `Sales`.
7. Set the data types and select **Close & Apply**.

**Fix option 2 — Reconnect if the Navigation gear is unavailable:**

1. In Power BI Desktop, select **Home → Get data → More → Google Sheets**.
2. Paste the same Google Sheets URL.
3. Reuse/sign in with the Google account if prompted.
4. In Navigator, tick/select **Sales**.
5. Do not select `Instructions` as the fact table for the sales report.
6. Select **Transform Data** or **Load**.

The `Instructions` worksheet is documentation only. It is not the sales fact table.

### Issue C — Where to find Publish

1. Finish Power Query transformations.
2. Select **Close & Apply**.
3. Return to the Power BI Desktop report canvas.
4. Select **Home → Publish**.
5. Choose the destination workspace.

Do not look for Publish inside the Power Query Editor ribbon.

### Issue D — Where to find the semantic model settings in Power BI Service

After publishing:

1. Open https://app.powerbi.com/.
2. In the left navigation, select **My workspace** (or the workspace selected during publishing).
3. Locate the semantic model in the workspace item list.
4. In the semantic model row, select the **More options (...)** menu.
5. Select **Settings**.
6. In the settings pane, use the left navigation to open:
   - **Data source credentials**
   - **Gateway and cloud connections**
   - **Refresh**

In the observed session, the semantic model was named `test` and appeared in **My workspace**. Your model may have a different name. Use the semantic model created by your publish operation.

**Important:** A semantic model is the data model used by reports. The name shown in the workspace is not necessarily the original PBIX filename.

### Issue E — Scheduled refresh showed “Scheduled refresh has been disabled”

**What happened:** The Refresh settings screenshot showed:
- A banner saying the last refresh failed and scheduled refresh had been disabled.
- The **Configure a refresh schedule** toggle was Off.

This means the schedule is currently disabled. It does not, by itself, prove the exact underlying cause.

Power BI can disable a schedule after repeated consecutive failures or when it detects an unrecoverable configuration problem, such as invalid or expired credentials. Microsoft's current guidance says the schedule can be disabled after four consecutive failures or an unrecoverable error.

**Fix in the correct order:**

1. Open semantic model **Settings → Data source credentials**.
2. Find the Google Sheets source.
3. Select **Edit credentials** / **Sign in**.
4. Choose **Google Account** authentication.
5. Sign in with the same Google account that can open the spreadsheet.
6. Complete the consent flow and save the credentials.
7. Open **Gateway and cloud connections**.
8. Confirm the Google Sheets source is configured as a cloud source. Do not select an On-premises gateway or VNet gateway for this Google Sheets connector.
9. Return to **Refresh**.
10. Select **View Refresh History** and inspect the detailed error for the failed attempt.
11. If the credentials/configuration issue is resolved, turn **Configure a refresh schedule** On.
12. Select the required time zone and refresh times.
13. Select **Apply** / **Save** if shown.
14. Run **Refresh now** and confirm a successful entry in Refresh history.

**Do not simply switch the schedule On without fixing the underlying error.** If credentials or the source configuration are still invalid, the next refresh may fail and the schedule may be disabled again.

### Issue F — How to test the connection before waiting for the schedule

1. Open the semantic model in the workspace.
2. Select **Refresh now**.
3. Open **Refresh history**.
4. Check the status, duration, and error details.
5. If it fails, return to **Data source credentials** and **Gateway and cloud connections**.
6. After a successful manual refresh, confirm the report visuals show the latest data.

### Quick navigation map

```text
POWER BI DESKTOP
  Power Query Editor
      |
      | Home > Close & Apply
      v
  Main report canvas
      |
      | Home > Publish
      v
POWER BI SERVICE
  My workspace (or target workspace)
      |
      | Semantic model row > ... > Settings
      |
      +--> Data source credentials
      |      Google Account > Sign in > Save
      |
      +--> Gateway and cloud connections
      |      Cloud source; no gateway for Google Sheets
      |
      +--> Refresh
             View Refresh History
             Resolve error
             Configure a refresh schedule = On
             Set time zone and times
             Apply / Save
```

---

## 15. Optional alternative — use an Excel file stored in SharePoint Online

If the source workbook is stored in SharePoint Online instead of Google Drive, use the **SharePoint Folder** connector. This is a separate source setup; do not use the Google Sheets connector for SharePoint.

### SharePoint connection in Power BI Desktop

1. Open Power BI Desktop.
2. Select **Home → Get data → More**.
3. Search for **SharePoint Folder**.
4. Select **Connect**.
5. Enter the **SharePoint site URL**, not the direct Excel file URL.

Example site URL:

`https://contoso.sharepoint.com/sites/Sales`

6. Select **Organizational Account** authentication.
7. Sign in with the Microsoft 365 account that has access to the SharePoint site.
8. Select **Connect**.
9. Power Query lists files available in the site and its folders.
10. Filter the **Name** column to the required workbook, for example `Sales.xlsx`.
11. Check the **Folder Path** column to ensure you selected the correct document library/folder.
12. Select the Binary value in the **Content** column, or use **Combine** if you are combining multiple files with the same structure.
13. Select the required Excel worksheet/table.
14. Transform the data and select **Close & Apply**.
15. Publish from the main Power BI Desktop window.

### SharePoint Service credentials and scheduled refresh

1. In Power BI Service, open the target workspace.
2. Find the semantic model → **... → Settings**.
3. Open **Data source credentials**.
4. Edit/sign in to the SharePoint source using **OAuth2 / Organizational Account** as offered by the connector.
5. Save credentials.
6. Open **Gateway and cloud connections** and verify the SharePoint Online source is configured as a cloud connection.
7. Open **Refresh**.
8. Inspect Refresh history, resolve any error, and enable the schedule.
9. Select the time zone, refresh frequency, refresh times, and failure notifications.
10. Select Apply/Save.

**Gateway note:** SharePoint Online is a cloud source and normally does not require an On-premises or VNet data gateway. SharePoint Server hosted on-premises is a different scenario and may require an On-premises Data Gateway.

Microsoft connector guide:
https://learn.microsoft.com/power-query/connectors/sharepointfolder

---

## 16. Troubleshooting

| Problem | What to check |
|---|---|
| Google Sheets connector not visible | Update Power BI Desktop and search Get Data for Google Sheets. |
| Google sign-in fails | Check browser sign-in, account policy, third-party app access and organizational restrictions. |
| Access denied | Confirm the signed-in Google account has access to the spreadsheet. |
| Invalid URL | Use the full `https://docs.google.com/spreadsheets/d/...` URL. |
| Drive URL rejected | Convert the `.xlsx` file to native Google Sheets and use its spreadsheet URL. |
| Navigator shows no data | Check worksheet names, header row, sheet content and access. |
| Desktop works but Service refresh fails | Configure Google OAuth credentials in the semantic model settings. |
| Credential expired | Re-authenticate the Google account in Power BI Service. |
| New rows do not appear | Check whether the connector imports the full worksheet range and whether the row is inside the imported range. |
| Scheduled refresh disabled | Check semantic model ownership, credentials, license/capacity and refresh settings. |
| Refresh history shows failure | Read the detailed error, re-authenticate, and retry manually. |

---

## 17. Security and operational recommendations

- Keep the Google spreadsheet private.
- Use a managed Google account rather than a personal account for a business production workload.
- Grant only the minimum Google Drive/Sheets permissions needed.
- Do not put passwords or secrets into the workbook.
- Avoid publishing sensitive spreadsheets publicly.
- Keep the spreadsheet URL stable.
- Monitor refresh history.
- Re-authenticate if the Google OAuth connection is revoked or expires.
- For business-critical workloads, evaluate a managed ingestion pattern into a governed data platform such as OneLake, rather than treating a spreadsheet as a high-volume database.

---

## 18. Important architecture comparison

| Data location / connector | Gateway normally needed? | Refresh path |
|---|---|---|
| Google Sheets native connector | No | Power BI cloud connector + Google OAuth |
| Google Drive `.xlsx` directly as arbitrary Drive file | No native Google Sheets path | Convert to Google Sheets or use another supported ingestion method |
| SharePoint Online | No | Power BI cloud connector |
| OneDrive for Business | No | Power BI cloud connector |
| SQL Server on Azure VM, private network | Usually yes, or another supported private connectivity architecture | VNet gateway / other supported gateway |
| SQL Server on-premises | Yes | On-premises data gateway |

**Key teaching point:** A cloud data source does not automatically need a gateway. The native Google Sheets connector allows Power BI to authenticate to Google and retrieve the spreadsheet directly.

---

## 19. Official Microsoft documentation

1. Google Sheets connector (Power Query):
   https://learn.microsoft.com/en-us/power-query/connectors/google-sheets
2. Set up Google Sheets connection in Microsoft Fabric:
   https://learn.microsoft.com/en-us/fabric/data-factory/connector-google-sheets
3. Configure scheduled refresh:
   https://learn.microsoft.com/en-us/power-bi/connect-data/refresh-scheduled-refresh
4. Power BI data sources:
   https://learn.microsoft.com/en-us/power-bi/connect-data/service-get-data
5. Refresh data in Power BI:
   https://learn.microsoft.com/en-us/power-bi/connect-data/refresh-data
6. SharePoint Folder connector:
   https://learn.microsoft.com/power-query/connectors/sharepointfolder
7. Scheduled refresh troubleshooting and disabled schedules:
   https://learn.microsoft.com/en-us/power-bi/connect-data/refresh-scheduled-refresh

---

## 20. Instructor checklist

- [ ] Download the supplied Excel workbook.
- [ ] Upload it to Google Drive.
- [ ] Open with Google Sheets.
- [ ] Convert it to a native Google spreadsheet.
- [ ] Copy the Google Sheets URL.
- [ ] Connect from Power BI Desktop using Google Sheets connector.
- [ ] Sign in with Google OAuth.
- [ ] Select Sales and Targets.
- [ ] Transform and load the data.
- [ ] Create visuals and measures.
- [ ] Publish to Power BI Service / Fabric.
- [ ] Configure Google credentials in the semantic model.
- [ ] Confirm no gateway is selected for this cloud connector.
- [ ] Configure scheduled refresh.
- [ ] Add a new row in Google Sheets.
- [ ] Run Refresh now and inspect Refresh history.
- [ ] Verify the new row and updated revenue in the report.

**Lab completion criteria:** Power BI successfully imports the Google Sheets data using Google account authentication, refreshes the semantic model in the Power BI Service, and displays a newly added Google Sheets row without an Azure VM or data gateway.
