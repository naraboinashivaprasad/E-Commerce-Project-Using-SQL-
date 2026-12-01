
create database sqlProject;



use sqlproject;
-- Topic 1: Sales & Revenue Analysis
-- 1.Calculate the total number of orders placed on the platform.

select count(order_id) as total_no_of_orders from sqlproject.olist_orders_dataset;

-- 2.Calculate the total revenue generated from delivered orders, excluding freight charges.

SELECT * FROM sqlproject.olist_order_items_dataset;

select round(sum(oi.price),2) as total_revenue_of_delivered_orders 
from sqlproject.olist_order_items_dataset oi 
join sqlproject.olist_orders_dataset o on o.order_id=oi.order_id 
where o.order_status='delivered';

-- 3.Find the average order value (AOV) for each month.

with order_wise_total as (select o.order_id,
extract(year from o.order_purchase_timestamp) as order_year,
extract(month from o.order_purchase_timestamp) as order_month,
sum(oi.price) as total_order_value
from sqlproject.olist_orders_dataset o 
join sqlproject.olist_order_items_dataset oi 
on o.order_id = oi.order_id 
group by o.order_id,EXTRACT(year from o.order_purchase_timestamp),
extract(month from o.order_purchase_timestamp))
select order_year,order_month,ROUND(avg(total_order_value), 2) as average_order_value
from order_wise_total group by order_year, order_month order by order_year, order_month;

-- 4.Identify the top 5 product categories based on total revenue generated from delivered orders.

select p.product_category_name,
ROUND(sum(oi.price),2) as total_revenue from sqlproject.olist_orders_dataset o
join sqlproject.olist_order_items_dataset oi on oi.order_id=o.order_id
join sqlproject.olist_products_dataset p on p.product_id=oi.product_id
where o.order_status='delivered'
group by p.product_category_name
order by total_revenue desc
limit 5;

with top_5_revenue as (select p.product_category_name,
ROUND(sum(oi.price),2) as total_revenue from sqlproject.olist_orders_dataset o
join sqlproject.olist_order_items_dataset oi on oi.order_id=o.order_id
join sqlproject.olist_products_dataset p on p.product_id=oi.product_id
where o.order_status='delivered'
group by p.product_category_name),
ranking as (select *,dense_rank() over(order by total_revenue desc) as rn from top_5_revenue)
select * from ranking where rn<=5;


-- 5.Calculate monthly revenue and identify the month-over-month revenue growth percentage.

with monthly_revenue as (select extract(year from o.order_purchase_timestamp) as Year,
extract(month from  o.order_purchase_timestamp) as Month,
ROUND(sum(oi.price),2) as Current_Monthly_Revenue,
lag(ROUND(sum(oi.price),2)) over(order by extract(year from o.order_purchase_timestamp) asc,
 extract(month from o.order_purchase_timestamp)) as previous_monthly_revenue
from sqlproject.olist_orders_dataset o 
join sqlproject.olist_order_items_dataset oi on oi.order_id=o.order_id
group by extract(year from o.order_purchase_timestamp),
extract(month from  o.order_purchase_timestamp)),
month_over_month as (select *,
((Current_Monthly_Revenue)-(previous_monthly_revenue))/(previous_monthly_revenue)*100  as mom_growth_percentage
from monthly_revenue)
select * from month_over_month;


-- Topic 2: Customer Analytics
-- 1.Find the total number of unique customers registered on the platform

select count(distinct(customer_id)) as unique_customers from sqlproject.olist_customers_dataset;

-- 2.Find the number of customers in each state and arrange them in descending order

select customer_state,count(*) as no_of_customers from sqlproject.olist_customers_dataset 
group by customer_state order by no_of_customers desc;

-- 3.Calculate the total number of orders placed by each customer.

select o.customer_id,count(distinct(o.order_id)) as total_no_of_orders
from sqlproject.olist_order_items_dataset oi
join  sqlproject.olist_orders_dataset o on o.order_id=oi.order_id
group by o.customer_id
order by  total_no_of_orders desc;

-- 4.Identify the top 5 customers based on their total purchase value from delivered orders.
select o.customer_id,ROUND(sum(oi.price),2) as total_revenue from sqlproject.olist_orders_dataset o
join sqlproject.olist_order_items_dataset oi on oi.order_id=o.order_id
where o.order_status='delivered'
group by o.customer_id
order by total_revenue desc
limit 5;

with total_purchase as (select o.customer_id,ROUND(sum(oi.price),2) as total_revenue 
from sqlproject.olist_orders_dataset o
join sqlproject.olist_order_items_dataset oi on oi.order_id=o.order_id
where o.order_status='delivered'
group by o.customer_id),
rankings as (select customer_id,total_revenue,
dense_rank() over(order by total_revenue desc) as rn
from total_purchase)
select * from rankings where rn<=5;

-- 5.Find customers who placed more than one delivered order and calculate their 
--          total spending and average order value.

with customers_count as (select
o.customer_id,
o.order_id,
sum(oi.price) as order_value
from sqlproject.olist_orders_dataset o
join sqlproject.olist_order_items_dataset oi on o.order_id = oi.order_id where o.order_status = 'delivered'
group by o.customer_id, o.order_id),
cal_average as (select customer_id,
COUNT(order_id) AS total_no_of_orders,
sum(order_value),avg(order_value) from customers_count
 group by customer_id) 
 select * from cal_average where total_no_of_orders>1;

-- Topic 3: Product & Seller Performance
-- 1.Find the total number of products available in each product category
select product_category_name,count(product_id) as total_no_of_products from sqlproject.olist_products_dataset 
group by product_category_name;

-- 2.Calculate the total number of orders handled by each seller.
select seller_id,count(distinct(order_id)) as no_of_orders from sqlproject.olist_order_items_dataset 
group by seller_id;

-- 3.Identify the top 10 products based on total sales revenue.

select p.product_id,
ROUND(sum(oi.price)) as total_revenue from sqlproject.olist_order_items_dataset oi 
join sqlproject.olist_products_dataset p on p.product_id=oi.product_id 
group by p.product_id
order by total_revenue desc
limit 10;

with total_revenue as (select p.product_id,
ROUND(sum(oi.price)) as total_revenue from sqlproject.olist_order_items_dataset oi 
join sqlproject.olist_products_dataset p on p.product_id=oi.product_id 
group by p.product_id),
ranking as (select product_id,
total_revenue,
dense_rank() over(order by total_revenue desc) as rn from total_revenue)
select * from ranking where rn<=10;

-- 4.Find the top 5 sellers based on total revenue generated from delivered orders.

select s.seller_id,
ROUND(sum(oi.price),2) as total_revenue from sqlproject.olist_order_items_dataset as oi
join sqlproject.olist_sellers_dataset s on s.seller_id=oi.seller_id
join sqlproject.olist_orders_dataset o on o.order_id=oi.order_id
where o.order_status='delivered'
group by s.seller_id 
order by total_revenue desc
limit 5;

with total_revenue as (select s.seller_id,
ROUND(sum(oi.price),2) as total_revenue from sqlproject.olist_order_items_dataset as oi
join sqlproject.olist_sellers_dataset s on s.seller_id=oi.seller_id
join sqlproject.olist_orders_dataset o on o.order_id=oi.order_id
where o.order_status='delivered'
group by s.seller_id ),
ranking as (select seller_id,
total_revenue,
dense_rank() over(order by total_revenue desc) as rn from total_revenue)
select * from ranking where rn<=5;

-- 5.Rank product categories by revenue within each month using a window function.

with revenue as (select p.product_category_name,
extract(year from order_purchase_timestamp) as year,
extract(month from order_purchase_timestamp) as month,
ROUND(sum(oi.price),2) as total_revenue from sqlproject.olist_order_items_dataset oi 
join sqlproject.olist_orders_dataset o on o.order_id=oi.order_id
join sqlproject.olist_products_dataset p on p.product_id=oi.product_id
group by extract(year from order_purchase_timestamp),
extract(month from order_purchase_timestamp),p.product_category_name),
ranking as (select product_category_name,
year,month,total_revenue,
dense_rank() over(partition by year,month order by total_revenue desc) as rn from revenue)
select * from ranking;


-- Topic 4: Payment Analytics
-- 1.Calculate the total payment amount received through each payment method.

select payment_type,
ROUND(sum(payment_value),2) as total_amount from sqlproject.olist_order_payments_dataset
group by payment_type;

-- 2.Find the number of orders associated with each payment method

select payment_type,count(distinct(order_id)) as no_of_orders from sqlproject.olist_order_payments_dataset
group by payment_type;

-- 3.Calculate the average payment value for each payment method.

select payment_type,Round(avg(payment_value),2) from sqlproject.olist_order_payments_dataset
group by payment_type;

-- 4.Calculate the percentage contribution of each payment method to total payment value.

with total_revenue as (select payment_type,Round(sum(payment_value),2) as total_revenue
from sqlproject.olist_order_payments_dataset
group by payment_type),
percentages as (select payment_type,total_revenue,
(total_revenue)/(select sum(payment_value) from sqlproject.olist_order_payments_dataset)*100 as percentage_contribution_of_each_payment
from total_revenue) select payment_type,
total_revenue,
ROUND(percentage_contribution_of_each_payment,2) as percentage_contribution_of_each_payment from percentages;


-- 5.Identify orders that used multiple payment methods and calculate their total payment amount.



-- Topic 5: Delivery & Customer Satisfaction
-- 1.Find the total number of orders for each order status.

select order_status,count(order_id) as total_no_of_orders from
 sqlproject.olist_orders_dataset group by order_status;

-- 2.Calculate the average delivery time in days for delivered orders.
select ROUND(AVG(datediff(order_delivered_customer_date,order_purchase_timestamp)),2) as avg_delivery_time 
from sqlproject.olist_orders_dataset
where order_status='delivered';

-- 3.Categorize delivered orders as early, on-time or late based on the 
-- estimated delivery date and calculate the number of orders in each category.


select 
case 
when order_delivered_customer_date < order_estimated_delivery_date then 'early'
when order_delivered_customer_date = order_estimated_delivery_date then 'on-time'
else 'late'
end as delivery_category,
count(order_id) as total_orders
from olist_orders_dataset
where order_status = 'delivered' and order_delivered_customer_date is not null 
and order_estimated_delivery_date is not null
group by delivery_category
order by total_orders desc;


-- 4.Identify the product categories with the lowest average customer review scores.

select 
p.product_category_name,
round(avg(r.review_score), 2) as avg_review_score
from olist_order_items_dataset oi
join olist_products_dataset p on oi.product_id = p.product_id
join olist_order_reviews_dataset r on oi.order_id = r.order_id
group by p.product_category_name
order by avg_review_score asc
;


-- 5.Analyze the relationship between delivery performance and customer review scores by comparing 
-- average review scores for early,on-time and late deliveries.

select 
case 
when o.order_delivered_customer_date < o.order_estimated_delivery_date then 'early'
when o.order_delivered_customer_date = o.order_estimated_delivery_date then 'on-time'
else 'late'
end as delivery_category,
round(avg(r.review_score), 2) as avg_review_score,
count(r.review_score) as total_reviews
from olist_orders_dataset o
join olist_order_reviews_dataset r on o.order_id = r.order_id
where o.order_status = 'delivered' and o.order_delivered_customer_date is not null
and o.order_estimated_delivery_date is not null
group by delivery_category
order by avg_review_score desc;









-- SELECT * FROM sqlproject.olist_sellers_dataset;
-- SELECT * FROM sqlproject.olist_orders_dataset;
-- select * from sqlproject.olist_customers_dataset;
-- SELECT * FROM sqlproject.olist_products_dataset;
-- SELECT * FROM sqlproject.olist_order_items_dataset;
-- SELECT * FROM sqlproject.olist_geolocation_dataset;
-- SELECT * FROM sqlproject.olist_order_payments_dataset;