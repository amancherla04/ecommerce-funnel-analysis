"""
Runs every query in funnel_analysis.sql with DuckDB, saves each result as a CSV
in results/, and draws the charts in charts/.

Run:  pip install duckdb pandas matplotlib
      python run_analysis.py
Expects the 5 CSV files in a folder called data/.
"""

import os
import re
import duckdb
import matplotlib.pyplot as plt

os.makedirs("results", exist_ok=True)
os.makedirs("charts", exist_ok=True)
BLUE, AMBER, GRAY = "#4C7BD9", "#E8A33D", "#9AA3B5"

con = duckdb.connect()
for t in ["user_table", "home_page_table", "search_page_table",
          "payment_page_table", "payment_confirmation_table"]:
    con.execute(f"CREATE TABLE {t} AS SELECT * FROM read_csv_auto('data/{t}.csv')")

# Split the .sql file into named queries ("-- name: xyz")
sql = open("funnel_analysis.sql").read()
blocks = re.split(r"^-- name: (\w+)\s*$", sql, flags=re.M)[1:]
results = {}
for name, body in zip(blocks[0::2], blocks[1::2]):
    body = body.strip().rstrip(";")
    code = "\n".join(l for l in body.splitlines() if not l.strip().startswith("--")).strip()
    if code.upper().startswith("CREATE"):
        con.execute(body)
        continue
    df = con.execute(body).df()
    df.to_csv(f"results/{name}.csv", index=False)
    results[name] = df
    print(f"\n=== {name} ===\n{df.to_string(index=False)}")


def save(fig, name):
    fig.tight_layout()
    fig.savefig(f"charts/{name}", dpi=160)
    plt.close(fig)


# Chart 1: overall funnel
f = results["funnel"]
fig, ax = plt.subplots(figsize=(8, 4.2))
bars = ax.barh(f["step"][::-1], f["users"][::-1], color=BLUE)
for bar, pct in zip(bars, f["pct_of_visitors"][::-1]):
    ax.text(bar.get_width(), bar.get_y() + bar.get_height() / 2,
            f"  {int(bar.get_width()):,} ({pct:g}%)", va="center", fontsize=9)
ax.set_xlim(0, f["users"].max() * 1.35)
ax.set_xlabel("Users")
ax.set_title("Purchase funnel: 90,400 visitors, Jan–Apr 2015")
save(fig, "1_funnel.png")

# Chart 2: home -> search by month and device (where the mobile break shows up)
m = results["by_month_device"]
fig, ax = plt.subplots(figsize=(8, 4.2))
for dev, color in [("Desktop", BLUE), ("Mobile", AMBER)]:
    s_ = m[m["device"] == dev]
    ax.plot(s_["month"], s_["home_to_search_pct"], marker="o", color=color, label=dev)
    for x, v in zip(s_["month"], s_["home_to_search_pct"]):
        ax.annotate(f"{v:g}%", (x, v), textcoords="offset points", xytext=(0, 7), ha="center", fontsize=8)
ax.set_ylabel("Home → Search (%)")
ax.set_ylim(0, 100)
ax.set_title("Mobile visitors stopped searching in March")
ax.legend()
save(fig, "2_home_to_search_monthly.png")

# Chart 3: monthly conversion by device
m = results["by_month_device"]
fig, ax = plt.subplots(figsize=(8, 4.2))
for dev, color in [("Desktop", BLUE), ("Mobile", AMBER)]:
    s = m[m["device"] == dev]
    ax.plot(s["month"], s["overall_conversion_pct"], marker="o", color=color, label=dev)
ax.set_ylabel("Overall conversion (%)")
ax.set_title("Conversion by month and device")
ax.legend()
save(fig, "3_monthly_device.png")

# Chart 4: search -> payment by month and device
fig, ax = plt.subplots(figsize=(8, 4.2))
for dev, color in [("Desktop", BLUE), ("Mobile", AMBER)]:
    s = m[m["device"] == dev]
    ax.plot(s["month"], s["search_to_payment_pct"], marker="o", color=color, label=dev)
ax.set_ylabel("Search → Payment (%)")
ax.set_title("Desktop search-to-payment collapsed in March")
ax.legend()
save(fig, "4_search_to_payment_monthly.png")

print("\nSaved results/*.csv and charts/*.png")
