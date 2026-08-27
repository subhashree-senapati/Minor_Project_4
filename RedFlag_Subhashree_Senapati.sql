-- =====================================================================
-- RedFlag — Fraud Detection Submission
-- Student: Subhashree Senapati
-- Batch: DA-DS-1
-- =====================================================================

USE redflag;


-- =====================================================================
-- PATTERN 1 · VELOCITY FRAUD
-- Users making 30+ transactions on a single day.

-- =====================================================================

SELECT
    user_id,
    DATE(txn_time) AS attack_date,
    COUNT(*) AS daily_txn_count
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY daily_txn_count DESC;


-- Findings: 52 suspect user-days were flagged.
-- These users recorded 30 or more transactions on a single day,
-- matching the velocity-fraud signature.




-- =====================================================================
-- PATTERN 2 · ROUND-AMOUNT CLUSTERING
-- Users making 15+ transactions using specified round amounts.

-- =====================================================================

SELECT
    user_id,
    COUNT(*) AS round_amount_txns
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_amount_txns DESC;


-- Findings: 25 suspect users were flagged.
-- Each user recorded at least 15 transactions using the specified
-- round amounts, indicating possible suspicious transaction clustering.



-- =====================================================================
-- PATTERN 3 · CARD TESTING
-- Users making 30+ transactions below ₹10 on a single day.

-- =====================================================================

SELECT
    user_id,
    DATE(txn_time) AS attack_date,
    COUNT(*) AS tiny_txn_count
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY tiny_txn_count DESC;

-- Findings: 20 suspect user-days were flagged.
-- These users recorded 30 or more transactions below ₹10 on a
-- single day, matching the card-testing signature.


-- =====================================================================
-- PATTERN 4 · FAILED-THEN-SUCCEEDED
-- Users with 20+ failed transactions.
-- Simplified Week 3 version.

-- =====================================================================

SELECT
    user_id,
    COUNT(*) AS failed_txn_count
FROM transactions
WHERE status = 'FAILED'
GROUP BY user_id
HAVING COUNT(*) >= 20
ORDER BY failed_txn_count DESC;


-- Findings: 25 suspect users were flagged.
-- Each user recorded at least 20 failed transactions, indicating
-- repeated failed-payment activity.


-- =====================================================================
-- PATTERN 5 · ODD-HOUR CONCENTRATION
-- Users with at least 30 transactions and 80%+ occurring
-- between 2 AM and 4 AM.

-- =====================================================================

SELECT
    user_id,
    COUNT(*) AS total_txns,
    SUM(
        CASE
            WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
            ELSE 0
        END
    ) AS odd_hour_txns,
    ROUND(
        SUM(
            CASE
                WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
                ELSE 0
            END
        ) / COUNT(*) * 100,
        2
    ) AS odd_hour_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30
   AND SUM(
        CASE
            WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
            ELSE 0
        END
   ) / COUNT(*) >= 0.80
ORDER BY odd_hour_percentage DESC;


-- Findings: 20 suspect users were flagged.
-- All flagged users had at least 30 transactions and 80% or more
-- of their activity occurred between 2 AM and 4 AM.




-- =====================================================================
-- PATTERN 6 · MULE ACCOUNTS
-- CREDIT followed within 30 minutes by DEBIT of at least 70%
-- of the credited amount.
-- =====================================================================

WITH credit_debit_pairs AS (
    SELECT
        c.user_id,
        c.txn_id AS credit_txn_id,
        c.txn_time AS credit_time,
        c.amount AS credit_amount,
        d.txn_id AS debit_txn_id,
        d.txn_time AS debit_time,
        d.amount AS debit_amount
    FROM transactions c
    JOIN transactions d
        ON c.user_id = d.user_id
       AND c.txn_type = 'CREDIT'
       AND d.txn_type = 'DEBIT'
       AND d.txn_time > c.txn_time
       AND TIMESTAMPDIFF(MINUTE, c.txn_time, d.txn_time) <= 30
       AND d.amount >= c.amount * 0.70
)

SELECT
    user_id,
    credit_txn_id,
    credit_time,
    credit_amount,
    debit_txn_id,
    debit_time,
    debit_amount,
    ROUND(debit_amount / credit_amount * 100, 2) AS debit_percentage
FROM credit_debit_pairs
ORDER BY credit_time;



SELECT COUNT(DISTINCT user_id) AS suspect_users
FROM (
    SELECT
        c.user_id
    FROM transactions c
    JOIN transactions d
        ON c.user_id = d.user_id
       AND c.txn_type = 'CREDIT'
       AND d.txn_type = 'DEBIT'
       AND d.txn_time > c.txn_time
       AND TIMESTAMPDIFF(MINUTE, c.txn_time, d.txn_time) <= 30
       AND d.amount >= c.amount * 0.70
) x;


-- Findings: 30 suspect users were flagged.
-- These users showed CREDIT transactions followed by DEBIT
-- transactions within 30 minutes, with the DEBIT amount being
-- at least 70% of the CREDIT amount.


-- =====================================================================
-- PATTERN 7 · REFUND ABUSE
-- Users with 20+ transactions and more than 40% refunds.
-- =====================================================================

SELECT
    user_id,
    COUNT(*) AS total_txns,
    SUM(
        CASE
            WHEN txn_type = 'REFUND' THEN 1
            ELSE 0
        END
    ) AS refund_txns,
    ROUND(
        SUM(
            CASE
                WHEN txn_type = 'REFUND' THEN 1
                ELSE 0
            END
        ) / COUNT(*) * 100,
        2
    ) AS refund_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20
   AND SUM(
        CASE
            WHEN txn_type = 'REFUND' THEN 1
            ELSE 0
        END
   ) / COUNT(*) > 0.40
ORDER BY refund_percentage DESC;

-- Findings: 24 suspect users were flagged.
-- Each user has at least 20 transactions and a refund ratio above 40%,
-- indicating potential refund abuse or chargeback-related activity.



-- PATTERN 8 · MERCHANT COLLUSION
-- Top 5 users account for more than 60% of merchant transaction value.

-- =====================================================================

WITH user_merchant_totals AS (
    SELECT
        merchant_id,
        user_id,
        SUM(amount) AS user_total
    FROM transactions
    GROUP BY merchant_id, user_id
),

ranked_users AS (
    SELECT
        merchant_id,
        user_id,
        user_total,
        ROW_NUMBER() OVER (
            PARTITION BY merchant_id
            ORDER BY user_total DESC
        ) AS user_rank
    FROM user_merchant_totals
),

merchant_totals AS (
    SELECT
        merchant_id,
        SUM(amount) AS merchant_total
    FROM transactions
    GROUP BY merchant_id
),

top_five AS (
    SELECT
        merchant_id,
        SUM(user_total) AS top_five_total
    FROM ranked_users
    WHERE user_rank <= 5
    GROUP BY merchant_id
)

SELECT
    t.merchant_id,
    t.top_five_total,
    m.merchant_total,
    ROUND(
        t.top_five_total / m.merchant_total * 100,
        2
    ) AS top_five_percentage
FROM top_five t
JOIN merchant_totals m
    ON t.merchant_id = m.merchant_id
WHERE t.top_five_total / m.merchant_total > 0.60
ORDER BY top_five_percentage DESC;


-- Findings: 15 merchants were flagged.
-- The top 5 users accounted for more than 60% of each merchant's
-- total transaction value, indicating potential merchant collusion.





-- =====================================================================
-- PATTERN 9 · JUST-UNDER-THRESHOLD / STRUCTURING
-- What I'm looking for:
-- Users making 10 or more transactions of exactly ₹9,999.

-- =====================================================================

SELECT
    user_id,
    COUNT(*) AS threshold_txn_count
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY threshold_txn_count DESC;

SELECT COUNT(*) AS suspect_users
FROM (
    SELECT
        user_id
    FROM transactions
    WHERE amount = 9999.00
    GROUP BY user_id
    HAVING COUNT(*) >= 10
) AS flagged;

-- Findings: 20 suspect users were flagged.
-- Each user made at least 10 transactions of exactly ₹9,999,
-- indicating possible structuring to remain just below a threshold.



-- =====================================================================
-- PATTERN 10 · DORMANT-THEN-ACTIVE
-- What I'm looking for:
-- Users with a 90+ day transaction gap followed by 15+ transactions.
-- =====================================================================

WITH transaction_gaps AS (
    SELECT
        user_id,
        txn_time,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS previous_txn_time
    FROM transactions
),

dormant_periods AS (
    SELECT
        user_id,
        txn_time AS activity_start,
        previous_txn_time
    FROM transaction_gaps
    WHERE previous_txn_time IS NOT NULL
      AND TIMESTAMPDIFF(
          DAY,
          previous_txn_time,
          txn_time
      ) >= 90
),

post_dormant_activity AS (
    SELECT
        d.user_id,
        d.activity_start,
        COUNT(t.txn_id) AS post_dormant_txns
    FROM dormant_periods d
    JOIN transactions t
        ON t.user_id = d.user_id
       AND t.txn_time >= d.activity_start
    GROUP BY
        d.user_id,
        d.activity_start
)

SELECT
    user_id,
    activity_start,
    post_dormant_txns
FROM post_dormant_activity
WHERE post_dormant_txns >= 15
ORDER BY post_dormant_txns DESC;


SELECT COUNT(*) AS suspect_users
FROM (
    WITH transaction_gaps AS (
        SELECT
            user_id,
            txn_time,
            LAG(txn_time) OVER (
                PARTITION BY user_id
                ORDER BY txn_time
            ) AS previous_txn_time
        FROM transactions
    ),
    dormant_periods AS (
        SELECT
            user_id,
            txn_time AS activity_start
        FROM transaction_gaps
        WHERE previous_txn_time IS NOT NULL
          AND TIMESTAMPDIFF(
              DAY,
              previous_txn_time,
              txn_time
          ) >= 90
    )
    SELECT
        d.user_id,
        d.activity_start
    FROM dormant_periods d
    JOIN transactions t
        ON t.user_id = d.user_id
       AND t.txn_time >= d.activity_start
    GROUP BY d.user_id, d.activity_start
    HAVING COUNT(t.txn_id) >= 15
) AS flagged;


-- Findings: 26 suspect users were flagged.
-- These users had a 90+ day transaction gap followed by at least
-- 15 transactions after becoming active again.




-- =====================================================================
-- PATTERN 11 · VELOCITY SPIKE
-- Peak monthly transaction count >= 5x average monthly count
-- AND peak month contains at least 20 transactions.
-- =====================================================================

WITH monthly_counts AS (
    SELECT
        user_id,
        DATE_FORMAT(txn_time, '%Y-%m') AS txn_month,
        COUNT(*) AS monthly_txns
    FROM transactions
    GROUP BY user_id, DATE_FORMAT(txn_time, '%Y-%m')
),

user_stats AS (
    SELECT
        user_id,
        AVG(monthly_txns) AS avg_monthly_txns,
        MAX(monthly_txns) AS peak_monthly_txns
    FROM monthly_counts
    GROUP BY user_id
)

SELECT
    user_id,
    ROUND(avg_monthly_txns, 2) AS avg_monthly_txns,
    peak_monthly_txns,
    ROUND(
        peak_monthly_txns / avg_monthly_txns,
        2
    ) AS spike_ratio
FROM user_stats
WHERE peak_monthly_txns >= 20
  AND peak_monthly_txns / avg_monthly_txns >= 5
ORDER BY spike_ratio DESC;


-- Findings: 3 suspect users were flagged.
-- Their peak monthly transaction volume was at least 5 times
-- their average monthly transaction volume, with at least
-- 20 transactions in the peak month.


-- =====================================================================
-- PATTERN 12 · GEOGRAPHIC IMPOSSIBILITY
-- Users making transactions in different cities within 60 minutes.

-- =====================================================================

WITH transaction_history AS (
    SELECT
        user_id,
        txn_time,
        city,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS previous_txn_time,
        LAG(city) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS previous_city
    FROM transactions
)

SELECT
    user_id,
    previous_city,
    city AS current_city,
    previous_txn_time,
    txn_time AS current_txn_time,
    TIMESTAMPDIFF(
        MINUTE,
        previous_txn_time,
        txn_time
    ) AS minutes_between
FROM transaction_history
WHERE previous_city IS NOT NULL
  AND city <> previous_city
  AND TIMESTAMPDIFF(
      MINUTE,
      previous_txn_time,
      txn_time
  ) <= 60
ORDER BY minutes_between ASC;


SELECT COUNT(DISTINCT user_id) AS suspect_users
FROM (
    WITH transaction_history AS (
        SELECT
            user_id,
            txn_time,
            city,
            LAG(txn_time) OVER (
                PARTITION BY user_id
                ORDER BY txn_time
            ) AS previous_txn_time,
            LAG(city) OVER (
                PARTITION BY user_id
                ORDER BY txn_time
            ) AS previous_city
        FROM transactions
    )
    SELECT user_id
    FROM transaction_history
    WHERE previous_city IS NOT NULL
      AND city <> previous_city
      AND TIMESTAMPDIFF(
          MINUTE,
          previous_txn_time,
          txn_time
      ) <= 60
) AS flagged;


-- Findings: 15 suspect users were flagged.
-- These users made transactions in different cities within 60 minutes,
-- indicating geographically impossible transaction activity.
