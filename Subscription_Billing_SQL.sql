/* 1. Write a query to list all customers with their active subscription plan and renewal date. Include customers with no active subscription. */

SELECT
    c.customer_id,
    c.full_name,
    p.plan_name,
    s.renewal_date
FROM customers c
LEFT JOIN subscriptions s
    ON c.customer_id = s.customer_id
    AND s.status = 'Active'
LEFT JOIN plans p
    ON s.plan_id = p.plan_id
ORDER BY c.customer_id;


/* 2. Find invoices that are overdue as of a supplied date (use a parameter or clearly state the date), unpaid or partially paid.
   Date used: 30-Nov-2026. Change the date if needed. */

SELECT
    i.invoice_id,
    i.invoice_no,
    i.customer_id,
    i.due_date,
    i.amount AS invoice_amount,
    NVL(SUM(CASE WHEN pay.status = 'Success' THEN pay.amount ELSE 0 END), 0) AS paid_amount
FROM invoices i
LEFT JOIN payments pay
    ON i.invoice_id = pay.invoice_id
WHERE i.due_date < DATE '2026-11-30'
  AND i.status IN ('Issued', 'Overdue')
GROUP BY
    i.invoice_id,
    i.invoice_no,
    i.customer_id,
    i.due_date,
    i.amount
HAVING NVL(SUM(CASE WHEN pay.status = 'Success' THEN pay.amount ELSE 0 END), 0) < i.amount
ORDER BY i.due_date;


/* 3. For each customer, calculate total successful payments, total refunds, and net collected amount. Avoid double-counting due to joins.
   Note: The supplied schema has no separate refunds table. This query treats payments with status 'Refunded' as refund amounts. */

SELECT
    c.customer_id,
    c.full_name,
    NVL(x.total_successful_payments, 0) AS total_successful_payments,
    NVL(x.total_refunds, 0) AS total_refunds,
    NVL(x.total_successful_payments, 0) - NVL(x.total_refunds, 0) AS net_collected_amount
FROM customers c
LEFT JOIN (
    SELECT
        i.customer_id,
        SUM(CASE WHEN p.status = 'Success' THEN p.amount ELSE 0 END) AS total_successful_payments,
        SUM(CASE WHEN p.status = 'Refunded' THEN p.amount ELSE 0 END) AS total_refunds
    FROM invoices i
    JOIN payments p
        ON i.invoice_id = p.invoice_id
    GROUP BY i.customer_id
) x
    ON c.customer_id = x.customer_id
ORDER BY c.customer_id;


/* 4. Find customers with more than 3 support tickets in the last 90 days; return count and most recent ticket date. */

SELECT
    c.customer_id,
    c.full_name,
    COUNT(t.ticket_id) AS ticket_count,
    MAX(t.created_at) AS most_recent_ticket_date
FROM customers c
JOIN tickets t
    ON c.customer_id = t.customer_id
WHERE t.created_at >= SYSDATE - 90
GROUP BY c.customer_id, c.full_name
HAVING COUNT(t.ticket_id) > 3
ORDER BY ticket_count DESC;


/* 5. Find invoices where successful payment total is greater than invoice amount, or where invoice status is Paid but successful payment total is less than invoice amount. */

SELECT
    i.invoice_id,
    i.invoice_no,
    i.amount AS invoice_amount,
    NVL(SUM(CASE WHEN p.status = 'Success' THEN p.amount ELSE 0 END), 0) AS successful_payment_total,
    i.status AS invoice_status
FROM invoices i
LEFT JOIN payments p
    ON i.invoice_id = p.invoice_id
GROUP BY
    i.invoice_id,
    i.invoice_no,
    i.amount,
    i.status
HAVING
       NVL(SUM(CASE WHEN p.status = 'Success' THEN p.amount ELSE 0 END), 0) > i.amount
    OR (
       i.status = 'Paid'
       AND NVL(SUM(CASE WHEN p.status = 'Success' THEN p.amount ELSE 0 END), 0) < i.amount
    )
ORDER BY i.invoice_id;


/* 6. Return the top 5 plans by number of active subscriptions and monthly recurring revenue (active count × plan price).
   Oracle 11g uses ROWNUM to return the first 5 rows. */

SELECT *
FROM (
    SELECT
        p.plan_id,
        p.plan_name,
        COUNT(s.subscription_id) AS active_subscription_count,
        COUNT(s.subscription_id) * p.monthly_price AS monthly_recurring_revenue
    FROM plans p
    LEFT JOIN subscriptions s
        ON p.plan_id = s.plan_id
        AND s.status = 'Active'
    GROUP BY p.plan_id, p.plan_name, p.monthly_price
    ORDER BY active_subscription_count DESC, monthly_recurring_revenue DESC
)
WHERE ROWNUM <= 5;


/* 7. Write a query to identify duplicate customer emails ignoring case and surrounding spaces. */

SELECT
    LOWER(TRIM(email)) AS email_address,
    COUNT(*) AS duplicate_count
FROM customers
WHERE email IS NOT NULL
GROUP BY LOWER(TRIM(email))
HAVING COUNT(*) > 1
ORDER BY email_address;


/* 8. Explain the difference between INNER JOIN and LEFT JOIN using one task above.

   INNER JOIN returns only customers who have a matching active subscription.
   LEFT JOIN returns all customers, including customers who do not have an active subscription.

   INNER JOIN example: */
SELECT
    c.customer_id,
    c.full_name,
    p.plan_name,
    s.renewal_date
FROM customers c
INNER JOIN subscriptions s
    ON c.customer_id = s.customer_id
    AND s.status = 'Active'
INNER JOIN plans p
    ON s.plan_id = p.plan_id
ORDER BY c.customer_id;

/* LEFT JOIN example: */
SELECT
    c.customer_id,
    c.full_name,
    p.plan_name,
    s.renewal_date
FROM customers c
LEFT JOIN subscriptions s
    ON c.customer_id = s.customer_id
    AND s.status = 'Active'
LEFT JOIN plans p
    ON s.plan_id = p.plan_id
ORDER BY c.customer_id;
