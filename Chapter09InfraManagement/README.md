# Power BI + SharePoint Online (Excel) — Scheduled Refresh Lab

## 1. Objective

Connect Power BI to an Excel workbook stored in **SharePoint Online**, build a
report, publish it to Power BI Service / Microsoft Fabric, and configure
scheduled refresh.

```text
Excel demo workbook (.xlsx)
        |
        v
Upload to a SharePoint Online document library
        |
        v
Power BI Desktop — SharePoint Folder connector (Organizational account)
        |
        v
Publish report and semantic model to Power BI Service / Fabric
        |
        v
Configure cloud data-source credentials and scheduled refresh
```

**No Azure VM, On-premises Data Gateway, or VNet Data Gateway is required.**
SharePoint Online is a cloud source.

### What is different from the Google Sheets lab

| | Google Sheets lab | SharePoint lab (this one) |
|---|---|---|
| File format | Must be **converted** to a native Google spreadsheet | Stays an **Excel .xlsx**, with no conversion |
| Connector | Google Sheets | **SharePoint Folder** (or Web, see Option B) |
| URL to paste | `https://docs.google.com/spreadsheets/d/...` | **Site URL**: `https://<tenant>.sharepoint.com/sites/<site>` |
| Authentication | Google Account (OAuth) | **Organizational account** (Microsoft 365 / Entra ID) |
| Identities | Google account + Microsoft account (two) | One Microsoft 365 account for both |
| Gateway | Not needed | Not needed |

---

## 2. Lab files and sample data

Use the same workbook: `PowerBI_GoogleDrive_Demo_Data.xlsx`. You can
rename it to `PowerBI_SharePoint_Demo_Data.xlsx` before uploading.

| Worksheet / table | Contents |
|---|---|
| `Sales` sheet → `SalesData` Excel table | Transaction data (fact table) |
| `Targets` sheet | Monthly sales targets by region |
| `Instructions` sheet | Notes only, **not** a data table |

Columns in `SalesData`: SaleID, SaleDate, Product, Category, Region,
Salesperson, Quantity, UnitPrice, DiscountPct, Revenue, PaymentMethod.

**Tip:** in Navigator, prefer the **`SalesData` table** over the `Sales`
sheet. A named Excel table grows automatically when you add rows inside it,
and it keeps a clean header row.

---

## 3. Prerequisites

1. A Microsoft 365 work/school account.
2. Access to a SharePoint Online site with permission to upload files (Member or Edit).
3. Power BI Desktop (latest version).
4. Power BI Service / Microsoft Fabric with permission to publish to a workspace.
5. A license/capacity that allows the intended refresh schedule.

The account that refreshes the data in Power BI Service must be able to
**open the file in SharePoint**.

Connector documentation:
https://learn.microsoft.com/power-query/connectors/sharepointfolder

---

## 4. Step 1 — Upload the workbook to SharePoint

1. Open your SharePoint site, e.g. `https://contoso.sharepoint.com/sites/Sales`.
2. Open the document library, usually **Documents** (`Shared Documents`).
3. Optionally create a folder, e.g. `PowerBI-Lab`.
4. Select **Upload → Files** and choose the workbook.
5. Confirm the file opens in Excel for the web and shows `Sales`, `Targets` and `Instructions`.

### Prepare a stable source

- **Do not rename or move** the file after Power BI is connected. The query filters on the file name and folder path.
- Keep **one** copy of the file with that name in the site, to avoid picking the wrong one.
- Don't put passwords or secrets in the workbook.

---

## 5. Step 2 — Get the correct URL

The SharePoint Folder connector needs the **site root URL**, not the
library, folder or file URL.

| URL | Use it? |
|---|---|
| `https://contoso.sharepoint.com/sites/Sales` | ✅ **Correct** (site root) |
| `https://contoso.sharepoint.com/sites/Sales/Shared Documents` | ❌ Library |
| `https://contoso.sharepoint.com/sites/Sales/Shared Documents/PowerBI-Lab/file.xlsx` | ❌ File (use only with Option B) |
| `https://contoso.sharepoint.com/:x:/s/Sales/Ab12...` (sharing link) | ❌ Never |
| `C:\Users\...\OneDrive - Contoso\...` (synced path) | ❌ Never, because the service cannot refresh it |

**How to find it:** open the site home page, copy the address bar, and keep
everything up to and including `/sites/<site-name>`.

A synced local path is the most common cause of failed refreshes. It works in
Desktop, but Power BI Service can't reach your PC without a gateway.

---

## 6. Step 3 — Connect from Power BI Desktop

### Option A (recommended for this lab): SharePoint Folder connector

1. Open Power BI Desktop.
2. Select **Home → Get data → More**.
3. Search for **SharePoint folder** and select **Connect**.
4. Paste the **site URL** from Step 2 and select **OK**.
5. If prompted for credentials, choose **Microsoft account** (organizational account), then **Sign in**, then **Connect**.
6. A list of **all files in the site** appears. Select **Transform Data**, not Combine.

In Power Query Editor:

7. Filter the **Name** column to your workbook, e.g. `PowerBI_SharePoint_Demo_Data.xlsx`.
8. Check the **Folder Path** column to confirm it is the right library and folder.
9. In the **Content** column, select **Binary** on that row.
10. Power Query shows the workbook objects. Select the **`SalesData`** table (or the `Sales` sheet).
11. Rename the query to `Sales`.
12. Optional: repeat from step 1 for **`Targets`**, or duplicate the query and pick `Targets` in the navigation step.

**Do not select `Instructions`.** It is documentation, not data.

### Option B (alternative): Web connector with the file URL

Use this for a single file in a very large site, where Option A is slow
because it lists every file.

1. Open the workbook in the **Excel desktop app** from SharePoint, using **Open in Desktop App**.
2. **File → Info → Copy path**.
3. Paste the path into Notepad and **remove `?web=1`** from the end:
   `https://contoso.sharepoint.com/sites/Sales/Shared Documents/PowerBI-Lab/PowerBI_SharePoint_Demo_Data.xlsx`
4. In Power BI Desktop, select **Get data → Web**, paste the URL, then **OK**.
5. Choose **Organizational account**, then **Sign in**, then **Connect**.
6. In Navigator, select `SalesData` (and optionally `Targets`), then **Transform Data**.

Both options refresh in the Service without a gateway. Use **one** option
consistently for a given workbook.

---

## 7. Step 4 — Transform and load the data

In Power Query Editor, set data types for `Sales`:

| Column | Type |
|---|---|
| SaleID | Whole Number |
| SaleDate | Date |
| Product, Category, Region, Salesperson, PaymentMethod | Text |
| Quantity | Whole Number |
| UnitPrice, Revenue | Fixed Decimal Number |
| DiscountPct | Decimal Number / Percentage |

Then:

1. Check that `SaleID` is unique (Column quality / Column distribution).
2. Check that Revenue has no errors.
3. If `Targets` is loaded, set `MonthlyTarget` to a numeric type.
4. If you used the sheet instead of the table, confirm **Promoted Headers** is applied and that there are no blank rows at the top.
5. Select **Home → Close & Apply**.

---

## 8. Step 5 — Build the report

Measures:

```DAX
Total Revenue = SUM(Sales[Revenue])

Total Units = SUM(Sales[Quantity])

Transaction Count = DISTINCTCOUNT(Sales[SaleID])

Average Order Value = DIVIDE([Total Revenue], [Transaction Count])
```

Suggested visuals:

1. Cards: Total Revenue, Total Units, Transaction Count.
2. Bar chart: Total Revenue by Region.
3. Column chart: Total Revenue by Product.
4. Donut chart: Revenue by Category.
5. Table: SaleID, SaleDate, Product, Region, Quantity, Revenue.
6. Slicers: SaleDate, Region.

Save as `PowerBI-SharePoint-Demo.pbix`.

---

## 9. Step 6 — Publish to Power BI Service / Fabric

1. Make sure you are on the **main report canvas**. Publish is not available inside Power Query Editor, so select **Close & Apply** first.
2. Select **Home → Publish**.
3. Sign in with your Microsoft 365 account and choose the workspace.
4. Wait for the success message, then open https://app.powerbi.com/.
5. Open the workspace and confirm the **report** and **semantic model** are both there.

---

## 10. Step 7 — Configure data-source credentials

1. In the workspace, find the **semantic model** and select **More options (...) → Settings**.
2. Open **Data source credentials**.
3. Find the SharePoint source (shown as SharePoint, or Web for Option B).
4. Select **Edit credentials**.
5. Authentication method: **OAuth2**.
6. Privacy level: **Organizational**, if that matches your data policy.
7. Select **Sign in** and use an account that can open the file in SharePoint.
8. Open **Gateway and cloud connections** and confirm the source is a **cloud** connection. **Do not** map it to an On-premises or VNet gateway.

If you see "Your data source can't be refreshed because the credentials are
invalid", repeat steps 4–7.

---

## 11. Step 8 — Configure scheduled refresh

1. In semantic model **Settings**, open **Refresh**.
2. Turn **Configure a refresh schedule** **On**.
3. Frequency: **Daily**.
4. Time zone: `(UTC+05:30) Chennai, Kolkata, Mumbai, New Delhi`.
5. Add times, e.g. **09:00, 12:00, 18:00**.
6. Turn on **failure notifications**.
7. Select **Apply**.

The number of refreshes per day depends on your license or capacity
(for example, 8 per day on Pro and up to 48 on Premium/Fabric capacity).
Check the current limits for your tenant.

Test it now: semantic model, then **Refresh now**, then **Refresh history**, and confirm **Completed**.

Guide: https://learn.microsoft.com/power-bi/connect-data/refresh-scheduled-refresh

---

## 12. Step 9 — Prove that refresh works

### 12.1 Add a row in Excel (web or desktop)

1. Open the workbook from SharePoint in **Excel for the web**.
2. On the `Sales` sheet, type in the **first empty row directly under the table**.
   The `SalesData` table expands automatically.

| SaleID | SaleDate | Product | Category | Region | Salesperson | Quantity | UnitPrice | DiscountPct | Revenue | PaymentMethod |
|---:|---|---|---|---|---|---:|---:|---:|---:|---|
| 1016 | 2026-12-07 | Laptop | Electronics | Chennai | Meera | 1 | 75000 | 0.05 | 71250 | UPI |

Revenue = `Quantity * UnitPrice * (1 - DiscountPct)` = `1 * 75000 * 0.95` = **71250**

3. Excel for the web **saves automatically**. If you used Excel desktop, **save and close** the file so SharePoint has the latest version.

### 12.2 Refresh and check

1. Power BI Service: semantic model, then **Refresh now**.
2. When it completes, open the report.
3. **Chennai** appears in the Region chart, and SaleID **1016** appears in the table.

### Expected totals

| | Total Revenue |
|---|---|
| Original data | **₹654,960** |
| After adding the Chennai row | **₹726,210** |

If the total did not change:
- the row was typed **outside** the `SalesData` table (it doesn't have table formatting), or
- the query uses a **different copy** of the file (check Folder Path), or
- the file was not saved yet (Excel desktop).

---

## 13. Common issues and fixes

| Problem | Cause | Fix |
|---|---|---|
| SharePoint Folder connector errors on the URL | Library, folder or file URL used | Use the **site root** URL `https://<tenant>.sharepoint.com/sites/<site>` |
| Navigator lists hundreds of files / slow | Folder connector lists the whole site | Filter **Name** and **Folder Path** early, or use **Option B (Web)** |
| Query picked the wrong file | Same file name in two folders | Filter on **Folder Path** too |
| Only `Instructions` loaded | Wrong object selected in Navigator | Change the Navigation step to `SalesData` / `Sales` |
| No **Publish** button | You are in Power Query Editor | **Close & Apply** → main canvas → **Home → Publish** |
| Works in Desktop, fails in Service | Credentials not set, or a **local synced path** was used | Set **OAuth2** credentials; reconnect using the SharePoint URL, not `C:\...` |
| Service asks for a **gateway** | Source is a local or OneDrive-synced path, or SharePoint **Server** (on-premises) | Reconnect with the SharePoint Online URL. A gateway is only for on-premises sources |
| "Scheduled refresh has been disabled" | Repeated failures or invalid credentials | Fix credentials first, check **Refresh history**, then turn the schedule back **On** |
| Access denied / 403 | Refresh account lacks SharePoint access | Give the account at least **Read** on the site/library, then re-enter credentials |
| Query breaks after rename/move | Filter is on the old Name/Folder Path | Update the filter step, or restore the original name/location |
| New row not in report | Row outside the Excel table, or file not saved | Add the row inside `SalesData`; save; **Refresh now** |
| Credentials expire after a password change / MFA policy | OAuth token revoked | **Edit credentials → Sign in** again |

### Quick navigation map

```text
POWER BI DESKTOP
  Get data > SharePoint folder > site URL > Organizational account
      |
  Power Query: filter Name + Folder Path > Binary > SalesData
      |
      | Home > Close & Apply
      v
  Main report canvas  ── Home > Publish
                                 |
POWER BI SERVICE                 v
  Workspace > Semantic model > ... > Settings
      +--> Data source credentials   OAuth2 > Sign in (account with SharePoint access)
      +--> Gateway and cloud connections   Cloud; NO gateway
      +--> Refresh   Schedule On > time zone > times > Apply
                     Refresh now > Refresh history = Completed
```

---

## 14. Architecture comparison

| Data location / connector | Gateway needed? | Refresh path |
|---|---|---|
| **SharePoint Online** (Folder or Web connector) | **No** | Power BI cloud connector + Organizational OAuth |
| OneDrive for Business (same SharePoint URLs) | No | Power BI cloud connector |
| Google Sheets native connector | No | Google OAuth |
| Excel on a **local / synced** path (`C:\...`) | **Yes** (On-premises gateway) | Gateway reads the file from the PC/server |
| **SharePoint Server** (on-premises) | **Yes** | On-premises data gateway |
| SQL Server on an Azure VM (private network) | Usually yes | VNet gateway or another private connectivity option |

**Key teaching point:** the file being in "the cloud" is not enough. Power BI
must connect through the **SharePoint URL**, not a synced local copy, for
gateway-free scheduled refresh.

---

## 15. Security recommendations

- Keep the site and library **private**; give the refresh account only the **Read** access it needs.
- Use a **service/shared account or a workspace owner** that won't leave the organization, so refresh doesn't break when a person leaves.
- Use **Organizational** privacy level for internal data.
- Don't use **"Anyone with the link"** sharing URLs as a data source.
- Monitor **Refresh history** and failure emails.
- For large or business-critical data, move from Excel to a governed platform (OneLake, Lakehouse, SQL).

---

## 16. Official Microsoft documentation

1. SharePoint folder connector: https://learn.microsoft.com/power-query/connectors/sharepointfolder
2. Configure scheduled refresh: https://learn.microsoft.com/power-bi/connect-data/refresh-scheduled-refresh
3. Refresh data in Power BI: https://learn.microsoft.com/power-bi/connect-data/refresh-data
4. Power BI data sources: https://learn.microsoft.com/power-bi/connect-data/service-get-data

---

## 17. Instructor checklist

- [ ] Upload the workbook to a SharePoint Online document library.
- [ ] Copy the **site root** URL.
- [ ] Get data → **SharePoint folder** → Organizational account.
- [ ] Filter Name + Folder Path → Binary → **SalesData** (and Targets).
- [ ] Set data types → Close & Apply.
- [ ] Create measures and visuals; save the PBIX.
- [ ] Publish to the workspace.
- [ ] Semantic model Settings → Data source credentials → **OAuth2** sign in.
- [ ] Gateway and cloud connections → confirm **cloud**, no gateway.
- [ ] Configure the scheduled refresh (IST time zone).
- [ ] Refresh now → Refresh history = Completed.
- [ ] Add row 1016 (Chennai) inside the Excel table in Excel for the web.
- [ ] Refresh now → verify Chennai appears and the total = **₹726,210**.

**Lab completion criteria:** Power BI imports the Excel data from SharePoint
Online using an organizational account, refreshes in Power BI Service without
a gateway, and shows a newly added row after refresh.
