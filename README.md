# Olist E-Commerce Analytics Dashboard (MySQL + Power BI)

An end-to-end data analytics project analyzing the **Brazilian E-Commerce Public Dataset by Olist**, moving from raw relational ingestion and cleaning in **MySQL** to an interactive dark-mode dashboard in **Power BI**.

![Olist E-Commerce Analytics Dashboard](powerbi/Dashboard_Image.png)

## Project Overview
* **Dataset:** [Brazilian E-Commerce Public Dataset by Olist (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
* **Tools:** MySQL (MySQL Workbench), Power BI Desktop, DAX
* **Workflow:** Raw CSV ingestion → Data cleaning & category translation → Star schema modeling → Business analysis SQL queries → Interactive Power BI reporting

## Key Metrics
| Metric | Value |
| :--- | :--- |
| **Total Revenue** | 15.42M |
| **Total Delivered Orders** | 96K |
| **Average Review Score** | 4.09 / 5.0 |
| **Repeat Customer Rate** | 3.00% |

## Data Model (Star Schema)
The Power BI model connects dimension and fact tables built from the Olist database:
* `dim_customers` — Customer locations and unique customer identifiers
* `dim_orders` — Order lifecycle statuses and purchase timestamps
* `dim_products` — Product metadata with English category translations
* `fact_order_payments` — Payment types and transaction values
* `vw_geolocation_unique` — Deduplicated geolocation view used for geographic mapping

## Dashboard Features
* **KPI Cards:** Total Revenue, Total Delivered Orders, Average Review Score, and Repeat Customer Rate (%)
* **Revenue Trends:** Revenue trajectory over time (2016–2018)
* **Top 10 Product Categories:** Ranked revenue breakdown using translated English category names
* **Review Score by Order Status:** Customer satisfaction compared across delivery and order statuses
* **Payment Method Share:** Donut chart detailing credit card, boleto, voucher, and debit card share
* **Geographic Revenue Map:** Revenue distribution across Brazilian states using a custom `State_Brazil` geographic column
* **Interactive Slicers:** Filter by **Customer State** and **Date Range**

## Repository Structure
```text
├── SQL/
│   ├── 01_schema_setup.sql          # Database schema & table definitions
│   ├── 02_datacleaning_setup.sql    # Data cleaning & category translation
│   ├── 03_dataloading.sql
