# Analytical Methodology

## 1. Data Source

The analysis uses the public The Look E-commerce dataset available through BigQuery.

The primary source tables are:

- `users`
- `orders`
- `order_items`
- `products`

The analysis focuses primarily on completed/valid transaction activity by excluding order items with `Cancelled` and `Returned` status.

---

# 2. Analytical Grain

The primary customer analytics dataset uses:

```text
One row = One customer
````

This customer-level grain allows customer behavior to be analyzed consistently across:

* Purchase activity
* Revenue
* Recency
* Frequency
* LTV
* Demographics
* Product category
* Traffic source
* Customer segment

The retention analysis uses a separate cohort-level analytical dataset because retention requires customer activity across multiple months.

---

# 3. Revenue

Customer revenue is calculated as the sum of `sale_price` across valid order items.

```text
Customer Revenue
=
SUM(sale_price)
```

Cancelled and returned order items are excluded from the calculation.

---

# 4. Customer Orders

Customer order frequency is based on the number of distinct orders associated with the customer.

```text
Frequency
=
COUNT(DISTINCT order_id)
```

This prevents multiple products within the same order from being counted as separate orders.

---

# 5. Recency

Recency measures how recently a customer purchased.

```text
Recency
=
Current Date - Most Recent Purchase Date
```

The value is expressed in days.

A lower recency value means the customer purchased more recently.

A higher value indicates longer purchase inactivity.

---

# 6. Historical Customer LTV

The dashboard uses a historical definition of customer lifetime value.

```text
Historical LTV
=
Total Historical Customer Revenue
```

Therefore:

```text
LTV = SUM(sale_price)
```

This is a realized historical value metric rather than a predictive customer lifetime value model.

---

# 7. Primary Product Category

Customers may purchase products from multiple categories.

Rather than assigning a category arbitrarily, the customer-level dataset determines the customer's primary product category based on the category that generated the highest historical customer revenue.

The process is:

```text
Customer
   ↓
Revenue by Product Category
   ↓
Rank Categories by Revenue
   ↓
Highest Revenue Category
   ↓
Primary Product Category
```

This creates a single category field that can be used for customer-level filtering and segmentation.

---

# 8. RFM Scoring

Customer segmentation uses an RFM-style approach.

RFM represents:

```text
R = Recency
F = Frequency
M = Monetary Value
```

Each metric is divided into five groups using BigQuery's `NTILE(5)` window function.

---

## Recency Score

Recency is ordered in descending order:

```sql
NTILE(5) OVER (
    ORDER BY recency DESC
)
```

Because lower recency means more recent activity, the resulting score is interpreted in reverse business terms so that more recent customers receive higher RFM scores.

---

## Frequency Score

Frequency is ordered ascending:

```sql
NTILE(5) OVER (
    ORDER BY frequency ASC
)
```

Higher-frequency customers therefore receive higher scores.

---

## Monetary Score

Revenue is ordered ascending:

```sql
NTILE(5) OVER (
    ORDER BY total_revenue ASC
)
```

Higher-revenue customers receive higher monetary scores.

---

# 9. Customer Segmentation

The RFM scores are mapped into seven primary behavioral segments.

## Champions

```text
R >= 5
F >= 4
M >= 4
```

These customers are highly recent, frequent, and valuable.

---

## Loyal

```text
R >= 3
F >= 4
M >= 3
```

These customers demonstrate strong repeat-purchase behavior and meaningful customer value.

---

## Potential Loyalists

```text
R >= 4
F = 2–4
M >= 3
```

These customers have relatively recent activity and show potential for deeper engagement.

---

## New

```text
R >= 4
F <= 1
```

These customers are recent but have limited purchase frequency.

---

## At Risk

```text
R = 2
F >= 2
```

These customers have meaningful purchase history but show deteriorating recency.

---

## High Risk

```text
R = 1
F >= 3
```

These customers have historically strong purchasing behavior but are currently highly inactive.

---

## Churned

```text
R <= 1
F <= 2
```

These customers have both poor recency and relatively limited repeat purchasing behavior.

---

## General Customer Pool

Customers who do not meet the explicit conditions above are placed into:

```text
General Customer Pool
```

This acts as a fallback classification and is visible in the customer-level summary table.

---

# 10. Retention Analysis

Retention is analyzed using monthly customer cohorts.

Each customer is assigned to the month of their first valid purchase.

For example:

```text
Customer A
First Purchase → January 2025
Cohort → January 2025
```

Customer activity is then tracked in subsequent calendar months.

---

# 11. Cohort Retention

For each cohort month, the analysis calculates the number of customers who are active in each subsequent month.

The month offset is calculated as:

```text
Months Since First Order
=
Order Month - Cohort Month
```

The initial cohort month is:

```text
Month 0
```

The following month is:

```text
Month 1
```

and so on.

---

# 12. Retention Rate

Retention rate is calculated as:

```text
Retention Rate
=
Retained Customers
/
Original Cohort Size
× 100
```

The result allows customer retention to be compared across acquisition cohorts and across months since first purchase.

---

# 13. Churn and Risk Interpretation

This project uses behavioral RFM segmentation rather than a machine-learning churn prediction model.

The dashboard separates customers into:

* At Risk
* High Risk
* Churned

This distinction is important because not every inactive customer has the same business value or retention opportunity.

---

# 14. Value at Risk

The dashboard's value-at-risk concept focuses on customers classified as:

```text
At Risk
+
High Risk
```

The corresponding historical customer value is used to quantify the amount of revenue associated with these risk groups.

This metric should be interpreted as:

> Historical customer value associated with customers currently classified as retention risks.

It is not a prediction of future revenue loss.

---

# 15. Dashboard Design

The Looker Studio dashboard is organized into four analytical pages.

### Page 1

E-Commerce Retention Overview

### Page 2

Customer LTV Deep Dive

### Page 3

Churn & Retention Analysis

### Page 4

Customer Segmentation

The pages move from broad business context toward increasingly detailed customer analysis.

```text
Overview
   ↓
Customer Value
   ↓
Churn & Retention
   ↓
Customer Segmentation
```

---

# 16. Analytical Limitations

The analysis is based on historical transaction behavior.

The following should therefore not be interpreted as predictive models:

* Historical LTV
* Churn classification
* Value at Risk

The project does not currently estimate:

* Future customer revenue
* Individual churn probability
* Expected customer lifetime
* Marketing campaign response probability

These can be added as future extensions.