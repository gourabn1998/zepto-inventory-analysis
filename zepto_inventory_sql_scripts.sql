create database zepto_sql;
use zepto_sql;
show tables;
drop table if exists zepto;
create table zepto (
id int auto_increment primary key,
category varchar (100),
name varchar (100) not null,
mrp decimal (8,2),
discount_percentage decimal (5,2),
available_quantity int,
discounted_selling decimal (8,2),
weight_in_grams decimal (8,2),
out_of_stock varchar(10),
quantity int
);
-- table details
describe zepto;
-- data exploration

-- count of rows
select count(*) from zepto;

-- sample data
select * from zepto limit 10;

-- null values
select * from zepto where name is null or
category is null or
mrp is null or
discount_percentage is null or
available_quantity is null or
discounted_selling is null or
weight_in_grams is null or
out_of_stock is null or
quantity is null;

-- different categories in data
select distinct(category) from zepto;

-- product in stock vs out of stock and percentage of stock
with cte1 as (select out_of_stock, count(out_of_stock) as number_stock, sum(count(out_of_stock)) over() as total_stock from zepto
group by out_of_stock)
select out_of_stock, number_stock, round((number_stock*100/total_stock),3) as percentage_stock from cte1;

-- product name present multiple time
select name, count(id) as no_of_ids
from zepto group by name having count(id)>1 order by count(id) desc;

-- data cleaning

-- products with price =0

select * from zepto where mrp = 0 or discounted_selling = 0;

delete from zepto where id = 3603;

-- covert price from paisa to rs

update zepto
set mrp = mrp/100.0,
discounted_selling = discounted_selling/100.0;

-- Q1. find the top 10 best-value products based on the discounts ?

select distinct name, mrp,discount_percentage from zepto
order by discount_percentage desc limit 10;

-- Q2. What are the product with high mrp but out-of-stock ?

select distinct name, mrp, out_of_stock from zepto where out_of_stock = 'TRUE' and mrp >300
order by mrp desc;

-- Q3. calculate estimated revenue for each category ?

select category, sum(discounted_selling * available_quantity) as revenue, sum(mrp*available_quantity) as total_without_discount from zepto
group by category order by revenue desc;

with cte1 as (select sum(discounted_selling * available_quantity) as revenue, sum(mrp * available_quantity) as total_without_discount from zepto)
select total_without_discount,revenue,total_without_discount-revenue as gap_between_price,
round(((total_without_discount-revenue)/total_without_discount)*100,3) as gap_percentage from cte1;

-- Q4. find all products where mrp greater than Rs.500 and discount is less than 10% ?

select distinct name, mrp, discount_percentage from zepto 
where mrp>500 and discount_percentage <10 order by mrp desc, discount_percentage desc;

with cte1 as (select distinct name, mrp, discount_percentage from zepto 
where mrp>500 and discount_percentage <10 order by mrp desc, discount_percentage desc) select count(*) from cte1;

-- Q5. identify the top 5 categories offering the highest average discounts percentage ?

select category, round(avg(discount_percentage),2) as avg_discount from zepto
group by category order by avg_discount desc limit 5;

-- Q6. find the price per gram for products above 100g and sort by best value ?

select distinct name, weight_in_grams, discounted_selling, round((discounted_selling/weight_in_grams),2) as price_per_gram 
from zepto
where weight_in_grams >100 order by price_per_gram ;

-- Q7. group the products into categories like low, medium and bulk ?

select distinct name, weight_in_grams,
case
	when weight_in_grams<1000 then 'low'
    when weight_in_grams<5000 then 'medium'
    else 'bulk'
    end as weight_category
from zepto;

-- Q8. what is the total inventory weight per category ?

select category, round(sum(weight_in_grams/1000),2) as `total_weight(kg)`
from zepto group by category order by `total_weight(kg)` desc;

-- Q9. find products whose discount percentage is higher than overall average discount percentage ?

select name, discount_percentage from zepto where discount_percentage >(select avg(discount_percentage) from zepto);

-- Q10. find category where the average discount is higher than the overall average discount ?

select category, round(avg(discount_percentage),2) as avg_disc from zepto group by category
 having avg(discount_percentage) >(select avg(discount_percentage) from zepto);

-- Q11. identify out-of-stock products whose MRP is higher than the average MRP of all products ?

select id, category,name,mrp, out_of_stock from zepto
where mrp >(select avg(mrp) from zepto) and upper(trim(out_of_stock)) = 'TRUE';

with cte1 as (select id, category,name,mrp, out_of_stock from zepto
where mrp >(select avg(mrp) from zepto) and upper(trim(out_of_stock)) = 'TRUE')
select count(*) from cte1;

-- Q12. calculate the following for every category ?
-- 1. total number of products, 2. number of available products, 3. number of out-of-stock products, 4. stock availability percentage.

with cte1 as (select category, count(*) as total_products,
	sum(case
		when upper(trim(out_of_stock)) = 'FALSE' then 1 else 0
        end) as available_products,
        
	sum(case
		when upper(trim(out_of_stock)) = 'TRUE' then 1 else 0
        end) as unavailable_products
        
        from zepto group by category
	
    )
	select category, total_products,available_products,unavailable_products,
    (available_products*100/total_products) as stock_availability_percentage from cte1;
    
-- Q13. rank all products based on their discount percentage ?

select id, category, name, discount_percentage,
rank() over (order by discount_percentage desc) as rank_discount
from zepto order by rank_discount;

-- Q14. find the top 3 products offering the highest discounts within every category ?

with cte1 as (select category, name,discount_percentage,
row_number() over (partition by category order by discount_percentage desc) as highest_discount
from zepto)
select * from cte1 where highest_discount <=3;

-- Q15. find the products whose discounted selling price is higher than their category's average discounted selling price ?

with cte1 as (select id, category, name,discounted_selling, avg(discounted_selling) over (partition by category) as avg_category
from zepto)
select id, category, name, round(avg_category,2) cat_avg_price from cte1 where
discounted_selling>avg_category;

-- Q16. calculate estimated inventory value for each product ?

with cte1 as (select id, category, name, (available_quantity*mrp) as inventory_value,
dense_rank() over (partition by category order by (available_quantity*mrp) desc) as rank_inventory
from zepto)
select category, name, inventory_value, rank_inventory
from cte1 where rank_inventory<=5;

-- Q17. compare products MRP with the previous products ?

select category, name, mrp, 
lag(mrp) over (partition by category order by id) as previous_mrp, mrp - lag(mrp) over (partition by category order by id) as price_diff
from zepto;

-- Q18. find the two products with the highest estimated inventory value within every category ?

with cte1 as(select id, category, name, (available_quantity*mrp) as estimated_value,
row_number() over (partition by category order by (available_quantity*mrp) desc, id) as number_
from zepto)
select category, name, estimated_value from cte1 where number_ <=2;

-- Q19. find products whose discount percentage is higher than their own category's average discounts ?

with cte1 as (select category, name, discount_percentage, avg(discount_percentage) over (partition by category) as avg_discount_category
from zepto)
select * from cte1 where discount_percentage >avg_discount_category;

-- Q20. find the highest-priced products in each category ?

with cte1 as (select category, name,mrp, discounted_selling, row_number() over (partition by category order by mrp desc, id) as numbering
from zepto)
select category, name, mrp, discounted_selling from cte1 where numbering=1;

-- Q21. find products whose discount percentage is more than 1.5 times their category's average discount ?

with cte1 as (select category, name, discount_percentage, avg(discount_percentage) over (partition by category) as category_avg
from zepto)
select category, name, round(category_avg,2) as cat_avg_discount from cte1 where discount_percentage > (1.5*category_avg);

-- Q22. calculate whart percentage of total estimated inventory value each category contributes ?

with cte1 as (select category, sum(available_quantity*discounted_selling) as category_inventory_value from zepto
group by category),

cte2 as (select category, category_inventory_value, sum(category_inventory_value) over() as total_inventory_value from cte1)

select category, category_inventory_value,
round((category_inventory_value*100/total_inventory_value),3) as inventory_contribution
from cte2 order by inventory_contribution desc;








