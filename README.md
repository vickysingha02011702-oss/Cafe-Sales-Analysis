# ☕ Cafe Sales Analytics | Data Cleaning, Exploratory Data Analysis & Power BI Dashboard

## 📖 Overview

This project demonstrates a complete data analytics workflow, transforming a deliberately dirty cafe sales dataset into a clean, analysis-ready dataset and an interactive Power BI dashboard.

The project covers the entire analytics pipeline—from data quality assessment and cleaning to exploratory data analysis (EDA), business intelligence reporting, and prescriptive recommendations. Python was used for preprocessing and analysis, while Power BI was used to build an interactive dashboard that communicates business performance through meaningful KPIs and visualizations.

---

# 📂 Dataset Description

The dataset contains **10,000 cafe sales transactions**, with each row representing an individual customer purchase.

### Dataset Features

| Column | Description |
|----------|-------------|
| Transaction ID | Unique identifier for each transaction |
| Item | Product sold |
| Quantity | Number of units purchased |
| Price Per Unit | Price of one unit |
| Total Spent | Revenue generated from the transaction |
| Payment Method | Cash, Credit Card, Digital Wallet or Unknown |
| Location | In-store, Takeaway or Unknown |
| Transaction Date | Date of purchase |
| Month | Derived month for trend analysis |

### Data Quality Issues

The raw dataset intentionally contained several common real-world data quality problems:

- Missing values
- Blank cells
- `ERROR` values
- `UNKNOWN` values
- Invalid dates
- Missing categorical information
- Missing numerical values

Instead of removing incomplete records, deterministic recovery rules were applied whenever reliable reconstruction was possible. Records that could not be confidently recovered were preserved as **Unknown** to maintain analytical transparency.

---

# ❗ Problem Statement

Business decisions depend on accurate and reliable data. However, the raw cafe sales dataset contained inconsistent formatting, missing values, invalid records, and incomplete transaction information that prevented meaningful analysis and reliable reporting.

The challenge was to clean, standardize, validate, and recover the dataset without introducing unsupported assumptions while preserving as much information as possible.

---

# 🎯 Project Objectives

- Assess overall data quality.
- Standardize inconsistent data.
- Recover missing values using deterministic business rules.
- Preserve data integrity throughout the cleaning process.
- Perform exploratory data analysis (EDA).
- Develop an interactive Power BI dashboard.
- Generate actionable business insights and recommendations.

---

# ⚙️ Solution

The project followed a structured analytics workflow.

### Data Inspection

- Examined dataset structure and data types.
- Identified missing values and invalid entries.
- Checked duplicate rows.
- Verified Transaction ID uniqueness.

### Data Cleaning

- Standardized text formatting.
- Converted invalid markers into missing values.
- Applied correct data types.
- Removed duplicate records where applicable.
- Validated transactional consistency.

### Data Recovery

Missing information was reconstructed using deterministic business rules.

Examples include:

- Recovering product prices from known menu prices.
- Recovering products only when a price uniquely identified an item.
- Calculating Total Spent using:

```
Total Spent = Quantity × Price Per Unit
```

- Recovering missing quantities where mathematically valid.
- Leaving ambiguous values as **Unknown** instead of making unsupported assumptions.

### Exploratory Data Analysis

The cleaned dataset was analyzed to identify:

- Revenue by product
- Units sold
- Monthly revenue trends
- Payment method distribution
- Sales location distribution
- Product performance
- Transaction value distribution

### Business Intelligence

The cleaned dataset was imported into Power BI where DAX measures and interactive dashboards were created to monitor business performance through KPIs and dynamic visualizations.

---

# 📊 Key Findings

## Business Performance

| KPI | Result |
|------|---------|
| Total Transactions | **10,000** |
| Total Revenue | **$89,096.00** |
| Total Units Sold | **30,180** |
| Average Transaction Value | **$8.91** |
| Average Units per Transaction | **3.02** |
| Revenue per Unit | **$2.95** |

## Product Insights

- 🥗 Salad generated the highest revenue (**$19,075**) due to its premium price and strong sales volume.
- ☕ Coffee recorded the highest demand with **1,284 transactions** and **3,878 units sold**.
- 🥪 Sandwich and 🥤 Smoothie generated strong revenue despite lower order frequency than Coffee.
- 🍪 Cookie maintained healthy sales volume but generated the lowest revenue because of its low selling price.

## Sales Trends

- Monthly revenue remained relatively stable.
- Revenue ranged between **$6,644** and **$7,353**, indicating modest seasonality.

## Data Quality Summary

- ✅ No duplicate Transaction IDs
- ✅ No exact duplicate rows
- 📅 4.6% of transactions contained invalid dates
- 💳 31.78% Unknown Payment Method
- 📍 39.61% Unknown Location

Unknown values were intentionally preserved where reliable recovery was not possible.

---

# 📈 Prescriptive Analysis

The analysis suggests several opportunities to improve business performance.

### 1. Increase Average Transaction Value

Coffee is the most frequently purchased product but generates comparatively lower revenue.

Recommended bundles:

- Coffee + Cookie
- Coffee + Cake
- Tea + Cake

These combinations can encourage upselling while maintaining healthy margins.

---

### 2. Prioritize High-Revenue Products

Salad generated the highest revenue in the dataset.

Recommendations:

- Ensure consistent stock availability.
- Promote it as a signature product.
- Feature it in marketing campaigns.

---

### 3. Improve Data Collection

A significant percentage of records contained missing information.

- 31.78% Unknown Payment Method
- 39.61% Unknown Location

Recommendations:

- Make payment method mandatory during checkout.
- Automatically capture sales location.
- Validate input before completing transactions.

Improving data quality will increase the reliability of future business analysis.

---

### 4. Promote Complementary Products

Rather than relying on discounts, promote complementary products.

Examples:

- Coffee + Cookie
- Sandwich + Juice
- Smoothie + Cake

This strategy can improve average transaction value while preserving profitability.

---

### 5. Continue Monitoring Monthly Performance

Monthly revenue remained relatively stable with no significant seasonal fluctuations.

Regular monitoring can help identify future trends and evaluate promotional campaigns.

---

### 6. Expand Future Analytics

Future datasets should include:

- Customer information
- Product cost
- Time of purchase
- Promotions
- Loyalty information

These additions would enable customer segmentation, profitability analysis, demand forecasting, and customer lifetime value analysis.

---

# 🛠️ Tools Used

| Tool | Purpose |
|------|---------|
| Python | Data cleaning and preprocessing |
| Pandas | Data manipulation and transformation |
| Matplotlib | Data visualization |
| Seaborn | Exploratory Data Analysis |
| Power BI | Dashboard development |
| DAX | KPI calculations and business metrics |
| Jupyter Notebook | Analytics workflow |
| OpenAI Codex | AI-assisted development for data cleaning logic, analysis workflow, DAX measures, and documentation |

