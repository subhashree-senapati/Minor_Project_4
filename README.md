# 🚨 RedFlag — Fraud Detection Using SQL

### The Unlox Academy · DA/DS Track · Week 3 Minor Project

RedFlag is a SQL-based fraud detection project designed to identify suspicious transaction patterns in a synthetic payment dataset.

The project analyzes **200,000 synthetic transactions** from **PayFast**, a fictional Indian payment aggregator, covering the period from **January 1, 2024 to June 30, 2024**.

The main goal is to use **MySQL and SQL queries** to detect different fraud signatures such as unusual transaction velocity, card testing, refund abuse, merchant collusion, structuring, and geographically impossible transactions.

---

## 📌 Project Overview

Fraud detection often involves identifying unusual patterns in large transaction datasets.

In this project, SQL is used to analyze transaction behavior and flag potentially suspicious users, merchants, and transaction patterns.

### Dataset

- **Dataset:** RedFlag Transactions
- **Transactions:** 200,000 synthetic transactions
- **Users:** Approximately 14,700
- **Period:** January 1, 2024 – June 30, 2024
- **Payment Platform:** PayFast (fictional)
- **Database:** MySQL
- **Table:** `transactions`

---

## 🛠️ Technologies Used

- MySQL
- SQL
- MySQL Workbench
- Git & GitHub

### SQL Concepts Used

- `SELECT`
- `WHERE`
- `GROUP BY`
- `HAVING`
- `ORDER BY`
- Aggregate functions
- `CASE`
- `JOIN`
- Common Table Expressions (CTEs)
- Window functions
- `LAG()`
- `ROW_NUMBER()`
- `TIMESTAMPDIFF()`
- Date and time functions

---

# 🔍 Fraud Detection Patterns

The project identifies **12 different fraud patterns**.

| No. | Fraud Pattern | Actual Result |
|-----|---------------|---------------|
| P1 | Velocity Fraud | 52 suspect user-days |
| P2 | Round-Amount Clustering | 25 suspect users |
| P3 | Card Testing | 20 suspect user-days |
| P4 | Failed-Then-Succeeded | 25 suspect users |
| P5 | Odd-Hour Concentration | 20 suspect users |
| P6 | Mule Accounts | 30 suspect users |
| P7 | Refund Abuse | 24 suspect users |
| P8 | Merchant Collusion | 15 suspect merchants |
| P9 | Just-Under-Threshold / Structuring | 20 suspect users |
| P10 | Dormant-Then-Active | 26 suspect users |
| P11 | Velocity Spike | 3 suspect users |
| P12 | Geographic Impossibility | 15 suspect users |

---

## 🚩 P1 — Velocity Fraud

Identifies users who make **30 or more transactions on the same calendar day**.

### Finding

**52 suspect user-days were flagged.**

This pattern can indicate automated activity, account takeover, or unusually high transaction activity.

---

## 💰 P2 — Round-Amount Clustering

Identifies users making repeated transactions using specified round amounts such as:

- ₹100
- ₹200
- ₹500
- ₹1,000
- ₹2,000
- ₹5,000
- ₹10,000

### Finding

**25 suspect users were flagged.**

---

## 💳 P3 — Card Testing

Identifies users making a large number of very small transactions.

The project looks for users making **30 or more transactions below ₹10 on a single day**.

### Finding

**20 suspect user-days were flagged.**

This can indicate possible card-testing activity.

---

## ❌ P4 — Failed-Then-Succeeded

The simplified pattern identifies users with **20 or more failed transactions**.

### Finding

**25 suspect users were flagged.**

Repeated failed transactions can indicate suspicious payment attempts or automated activity.

---

## 🌙 P5 — Odd-Hour Concentration

Identifies users with:

- At least 30 transactions
- 80% or more of their transactions occurring between **2 AM and 4 AM**

### Finding

**20 suspect users were flagged.**

---

## 🔄 P6 — Mule Accounts

Identifies suspicious movement of money by looking for:

- A CREDIT transaction
- Followed by a DEBIT within 30 minutes
- DEBIT amount is at least 70% of the credited amount

### Finding

**30 suspect users were flagged.**

This pattern can indicate possible mule-account behavior.

---

## 💸 P7 — Refund Abuse

Identifies users with:

- At least 20 transactions
- More than 40% of transactions being refunds

### Finding

**24 suspect users were flagged.**

This can indicate possible refund abuse or suspicious refund behavior.

---

## 🏪 P8 — Merchant Collusion

Identifies merchants where the **top 5 users account for more than 60% of the merchant's total transaction value**.

### Finding

**15 suspect merchants were flagged.**

The high concentration of transaction value among a small number of users may indicate potential collusion.

---

## 💵 P9 — Just-Under-Threshold / Structuring

Identifies users making **10 or more transactions of exactly ₹9,999**.

### Finding

**20 suspect users were flagged.**

Repeated transactions at the same just-under-threshold amount may indicate possible structuring.

---

## 💤 P10 — Dormant-Then-Active

Identifies users who:

1. Had a **90+ day gap** between transactions
2. Became active again
3. Made **15 or more transactions** after reactivation

### Finding

**26 suspect users were flagged.**

This pattern can help identify potentially suspicious dormant-account reactivation.

---

## 📈 P11 — Velocity Spike

Identifies users whose:

- Peak monthly transaction count is at least **5× their average monthly transaction count**
- Peak month contains at least **20 transactions**

### Finding

**3 suspect users were flagged.**

The flagged users were:

| User ID | Average Monthly Transactions | Peak Monthly Transactions | Spike Ratio |
|---------|------------------------------|----------------------------|-------------|
| 14517 | 8.00 | 41 | 5.13× |
| 14504 | 8.83 | 45 | 5.09× |
| 14528 | 7.67 | 39 | 5.09× |

---

## 🌍 P12 — Geographic Impossibility

Identifies users making transactions in **different cities within 60 minutes**.

### Finding

**15 suspect users were flagged.**

This can indicate potentially impossible geographic movement or suspicious account usage.

---

# 📊 Project Results

All 12 fraud detection patterns were successfully implemented and executed in MySQL.

### Final Detection Summary

```text
P1  → 52
P2  → 25
P3  → 20
P4  → 25
P5  → 20
P6  → 30
P7  → 24
P8  → 15
P9  → 20
P10 → 26
P11 → 3
P12 → 15


