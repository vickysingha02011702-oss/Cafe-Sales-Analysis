# Cafe Sales Data Cleaning, Analysis, and Power BI Dashboard

## 1. Project Overview

This project turns a deliberately dirty cafe-sales file into a consistent analytical dataset and an interactive Power BI dashboard. The workflow uses pandas for inspection and cleaning, Matplotlib and Seaborn for exploratory analysis, and Power BI for interactive reporting.

The final dataset contains 10,000 unique transactions. No exact duplicate rows or duplicate transaction IDs were found, but the notebook retains explicit duplicate checks because uniqueness is a core data-quality rule.

The Power BI report intentionally omits the before-cleaning dirty-values graph. That graph is useful during data preparation, but it is not a business-performance visual.

## 2. Dataset Structure

| Field | Meaning | Analytical role |
|---|---|---|
| Transaction ID | Unique sale identifier | Transaction count and duplicate control |
| Item | Product sold | Product comparison |
| Quantity | Units in the transaction | Volume analysis |
| Price Per Unit | Menu price | Price validation and recovery |
| Total Spent | Transaction revenue | Revenue analysis |
| Payment Method | Cash, card, wallet, or unknown | Payment behavior |
| Location | In-store, takeaway, or unknown | Channel comparison |
| Transaction Date | Date of sale | Trend analysis |
| Month | Derived month | Monthly aggregation |

## 3. Initial Data-Quality Findings

The raw data used blank cells, `ERROR`, and `UNKNOWN` as invalid markers. These appeared in product, numeric, categorical, and date fields. The largest information gaps were in Payment Method and Location. Numeric fields could often be reconstructed because the relationship `Total Spent = Quantity x Price Per Unit` was internally consistent in complete rows.

The valid menu prices discovered in the dataset were:

| Item | Unit price |
|---|---:|
| Cookie | $1.00 |
| Tea | $1.50 |
| Coffee | $2.00 |
| Cake | $3.00 |
| Juice | $3.00 |
| Sandwich | $4.00 |
| Smoothie | $4.00 |
| Salad | $5.00 |

Price alone cannot distinguish Cake from Juice or Sandwich from Smoothie. The cleaning logic therefore infers an item only when its price maps to exactly one product. This avoids manufacturing false precision.

## 4. Notebook Code Explained Block by Block

The notebook is organized so each transformation can be reviewed before the next one runs.

### Block 1: Import libraries

```python
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from pathlib import Path
```

Pandas handles tabular data, Matplotlib supplies the plotting foundation, Seaborn provides statistical chart styling, and `Path` manages file locations without fragile string concatenation. `sns.set_theme(style="whitegrid")` applies a consistent chart theme.

### Block 2: Define file paths

The input, cleaned-output, and chart-folder paths are stored once. Centralizing paths makes the notebook portable and prevents repeated hard-coded filenames.

### Block 3: Load the dataset

```python
df_raw = pd.read_csv(input_file, dtype="string")
df = df_raw.copy()
```

All columns are initially read as strings so values such as `ERROR` do not force inconsistent data types. A working copy protects the original DataFrame for comparison.

### Block 4: Inspect shape, columns, and data types

`df.shape`, `df.columns`, and `df.info()` establish the row count, field names, and initial types. This is the structural audit before cleaning.

### Block 5: Count dirty markers

The code loops through every column and counts blanks, `ERROR`, and `UNKNOWN`. The resulting summary identifies where cleaning effort is concentrated. This diagnostic remains part of the notebook but is excluded from the final dashboard.

### Block 6: Standardize text and invalid markers

Whitespace is stripped from every field, then invalid markers are replaced with `pd.NA`. Converting several representations of missingness into one standard value makes later checks and formulas reliable.

### Block 7: Check missing values

`df.isna().sum()` measures the missing-data burden after standardization. Sorting descending surfaces the most affected columns first.

### Block 8: Check exact duplicate rows

`df.duplicated().sum()` tests whether two entire records are identical. This project found no exact duplicate rows.

### Block 9: Remove exact duplicates

`drop_duplicates()` removes exact repeats if they exist. Keeping this as a separate block makes the before-and-after row count auditable.

### Block 10: Check duplicate transaction IDs

The code finds all records sharing a Transaction ID. This is stricter than checking entire rows because a transaction identifier should be unique even when other values differ.

### Block 11: Resolve duplicate transaction IDs

`drop_duplicates(subset=["Transaction ID"], keep="first")` keeps the first record for a repeated ID. No duplicate IDs were found here, so this step does not reduce the dataset.

### Block 12: Convert numeric columns

```python
pd.to_numeric(df[column], errors="coerce")
```

Quantity, Price Per Unit, and Total Spent become numeric. Any remaining unparseable value becomes missing rather than causing the notebook to fail.

### Block 13: Convert transaction dates

`pd.to_datetime(..., errors="coerce")` converts valid dates and changes invalid dates to `NaT`. The dataset has 460 records without a trustworthy date, or 4.6% of transactions.

### Block 14: Define known menu prices

The menu-price dictionary records valid item-price relationships found in clean rows. A second dictionary contains only prices belonging to one product. It is the safety rule for product inference.

### Block 15: Recover price from item

When Item is known and Price Per Unit is missing, the code maps the product to its validated menu price. This is a deterministic recovery.

### Block 16: Infer item from unique price

Missing products are inferred only for prices $1.00, $1.50, $2.00, and $5.00. Prices $3.00 and $4.00 remain unresolved because each belongs to two products.

### Block 17: Recover Total Spent

```python
Total Spent = Quantity * Price Per Unit
```

This fills missing revenue only when both required inputs are known.

### Block 18: Recover Price Per Unit

```python
Price Per Unit = Total Spent / Quantity
```

The calculation requires a known, non-zero quantity. This prevents division errors and reconstructs a value already implied by the record.

### Block 19: Recover Quantity

```python
Quantity = Total Spent / Price Per Unit
```

Only whole-number results are accepted because partial cafe items are not meaningful in this dataset. A floating-point tolerance prevents harmless decimal representation differences from rejecting valid values.

### Block 20: Recalculate Total Spent

After quantity and price recovery, the total calculation runs again. This second pass captures records that became solvable only after an earlier field was reconstructed.

### Block 21: Validate Total Spent consistency

The code calculates an expected total and compares it with recorded Total Spent. Complete valid rows show no material mismatch, supporting use of the arithmetic recovery rules.

### Block 22: Fill unresolved categories

Remaining missing Item, Payment Method, and Location values become `Unknown`. This preserves transactions and makes data-quality gaps visible instead of silently dropping revenue.

### Block 23: Add Month

The date is converted to a monthly period for time aggregation. Transactions with no valid date must remain outside the monthly trend rather than being assigned to an artificial month.

### Block 24: Apply final data types

Quantity uses nullable integer type, while prices and totals are rounded to two decimal places. Correct types improve calculations, storage, and chart formatting.

### Block 25: Perform the final missing-value check

The final audit confirms which fields remain unknown. Missing dates are a genuine limitation, while categorical unknowns are retained as explicit labels.

### Block 26: Save the cleaned data

The save command is commented out in the review notebook. It should run only after the cleaning logic and quality checks are approved.

### Block 27: Prepare analysis rows

Item-level analysis uses rows with a known product and complete numeric values. This prevents unresolved products from distorting item rankings while retaining them in total business KPIs where appropriate.

### Block 28: Dirty values by column

This horizontal bar chart compares pre-cleaning error volume by field. It is a data-engineering diagnostic and is deliberately omitted from Power BI, as requested.

### Block 29: Revenue by item

Revenue is grouped and summed by product. A horizontal bar chart makes ranking easy to scan. Salad is the revenue leader at $19,075.

### Block 30: Quantity sold by item

Units are grouped by product. Coffee leads with 3,878 units, while Salad records 3,815 units. The chart separates demand volume from revenue value.

### Block 31: Monthly revenue trend

Revenue is grouped by Month and plotted as a line. The valid dated months are relatively stable; June is highest at $7,353 and February is lowest at $6,644. The spread is $709, about 10.7% of February revenue, so seasonality appears modest rather than dramatic.

### Block 32: Payment-method distribution

Transactions are counted by payment method. Unknown payment data is the largest category at 3,178 transactions, so conclusions about payment preference must focus on known records and acknowledge the 31.78% gap.

### Block 33: Location distribution

Transactions are counted by sales location. Unknown Location covers 3,961 records, or 39.61%, which is too large to ignore. Among known locations, Takeaway and In-store volumes are nearly equal.

### Block 34: Revenue by item and location

This grouped chart compares each product across location categories. It can reveal channel-product differences, but the large Unknown Location category means it should be treated as directional evidence.

### Block 35: Item revenue heatmap by month

The pivot table arranges products as rows and months as columns, with revenue encoded by color. It is useful for spotting concentrated product-month combinations faster than reading a numeric table.

### Block 36: Transaction-value distribution by item

The box plot compares the median, spread, and potential extreme transaction values for each product. Since menu prices are fixed, much of the difference is driven by item price and quantity.

### Block 37: Optional chart saving

The notebook leaves image export optional. `plt.savefig()` can be added after chart formatting when static images are required for reports or presentations.

## 5. Power BI Data Model

The report uses one imported fact table named `Cafe Sales`. A separate dashboard-ready CSV converts valid dates to ISO format and leaves invalid dates blank. It adds Month Start, Year, Month Number, Month Name, Year Month, and Date Status fields.

Invalid dates are not deleted. Their transactions remain in overall revenue, unit, and transaction KPIs, but they do not appear as a false month on trend charts.

### DAX measures

```DAX
Total Revenue = SUM('Cafe Sales'[Total Spent])
Total Units = SUM('Cafe Sales'[Quantity])
Transaction Count = DISTINCTCOUNT('Cafe Sales'[Transaction ID])
Average Transaction Value = DIVIDE([Total Revenue], [Transaction Count])
Average Units per Transaction = DIVIDE([Total Units], [Transaction Count])
Revenue per Unit = DIVIDE([Total Revenue], [Total Units])
```

Additional quality measures calculate the percentage of known dates, unknown payment methods, and unknown locations. Using measures rather than implicit sums keeps KPI definitions consistent across every visual and filter context.

## 6. Dashboard Design and Interaction

### Page 1: Sales Overview

The first page answers four executive questions: how much was sold, how many units moved, how many transactions occurred, and what was the average transaction value.

Visuals include:

- KPI cards for Total Revenue, Total Units, Transaction Count, and Average Transaction Value.
- Monthly Revenue Trend line chart.
- Revenue by Item and Units Sold by Item bar charts.
- Transactions by Payment Method and Revenue by Location donut charts.
- Slicers for Month, Item, Location, and Payment Method.

### Page 2: Product and Channel Detail

The second page explains why the overview looks the way it does.

Visuals include:

- KPI cards for Revenue per Unit, Average Units per Transaction, Unknown Payment Share, and Unknown Location Share.
- Average Transaction Value by Item.
- Order Frequency by Item.
- Revenue by Location.
- Transactions by Payment Method.
- Monthly Unit Volume.

All slicers and charts use native Power BI cross-filtering. Selecting an item, channel, payment method, or month updates the connected KPIs and visuals.

## 7. Key Results

| KPI | Result |
|---|---:|
| Transactions | 10,000 |
| Total revenue | $89,096.00 |
| Units sold | 30,180 |
| Average transaction value | $8.91 |
| Average units per transaction | 3.02 |
| Revenue per unit | $2.95 |

### Product performance

| Item | Transactions | Units | Revenue | Average transaction value |
|---|---:|---:|---:|---:|
| Salad | 1,270 | 3,815 | $19,075 | $15.02 |
| Sandwich | 1,131 | 3,429 | $13,716 | $12.13 |
| Smoothie | 1,096 | 3,336 | $13,344 | $12.18 |
| Juice | 1,171 | 3,505 | $10,515 | $8.98 |
| Cake | 1,139 | 3,468 | $10,404 | $9.13 |
| Coffee | 1,284 | 3,878 | $7,756 | $6.04 |
| Tea | 1,199 | 3,622 | $5,433 | $4.53 |
| Cookie | 1,209 | 3,585 | $3,585 | $2.97 |

## 8. Interpretation of the Insights

### Salad leads revenue, not order volume

Salad produces the highest revenue because its $5 unit price is the highest on the menu and its volume is also strong. It does not have the most transactions or units. Its revenue is approximately 2.46 times Coffee revenue even though its unit volume is slightly lower.

### Coffee leads demand volume

Coffee has the most transactions at 1,284 and the most units at 3,878. Its $2 price keeps revenue below higher-priced items. This makes Coffee a traffic product: frequently selected, but with lower revenue per unit.

### Sandwich and Smoothie are strong mid-price products

Both cost $4 and generate more than $13,000 in revenue despite lower order frequency than Coffee. They combine meaningful demand with a higher price point.

### Cookie has healthy volume but low revenue

Cookie sells 3,585 units, yet its $1 price limits revenue to $3,585. This product may be valuable as an add-on even though it is not a revenue leader on its own.

### Monthly performance is stable

Dated monthly revenue ranges from $6,644 to $7,353. No month is an extreme outlier, so the dataset does not show strong seasonality. Because 460 transactions lack valid dates, this conclusion applies to the 95.4% of records with trustworthy dates.

### Known payment methods are balanced

Digital Wallet, Credit Card, and Cash each account for roughly 2,258 to 2,291 transactions. There is no clear winner among known methods. The 3,178 Unknown records prevent a definitive claim about the true overall leader.

### Known sales channels are balanced

Takeaway has 3,022 known transactions and In-store has 3,017. In-store revenue is slightly higher at $27,174 versus $26,552.50 for Takeaway, suggesting a modest difference in product mix or transaction value. The 39.61% unknown-location share makes this result directional.

## 9. Business Recommendations

1. Use Coffee as a cross-sell anchor. Its high frequency creates opportunities to attach Cookie, Cake, or Sandwich purchases.
2. Protect Salad availability and quality. It is the strongest revenue contributor because it combines premium price with high volume.
3. Test bundles rather than relying only on discounting. Coffee plus Cookie or Tea plus Cake could increase average transaction value while preserving product roles.
4. Investigate why Payment Method and Location are often missing. Improving point-of-sale capture would make channel and payment decisions substantially more reliable.
5. Monitor monthly performance with a known-date quality KPI. A trend is only as trustworthy as its date coverage.

## 10. Limitations

- Unknown values are retained, not guessed, when evidence is ambiguous.
- Item recovery from price works only for unique price-product mappings.
- The data contains one year, which is insufficient for year-over-year seasonality analysis.
- Missing date, payment, and location information limits trend and channel conclusions.
- The dataset contains product-level transaction rows but no customer, cost, margin, promotion, or time-of-day fields, so profitability and customer behavior cannot be measured.

## 11. Deliverables

- `cafe_sales_cleaning_review.ipynb`: review-oriented pandas and visualization notebook.
- `cafe_sales_powerbi.csv`: Power BI-ready cleaned dataset with safe date fields.
- `CafeSalesDashboard/CafeSalesDashboard.pbip`: Power BI Project entry point.
- `CafeSalesDashboard/CafeSalesMeasures.dax`: reusable DAX measure definitions.
- `CafeSalesDashboard/CafeSalesTheme.json`: dashboard color theme.
- `Cafe_Sales_Project_Documentation.md`: complete project documentation.

