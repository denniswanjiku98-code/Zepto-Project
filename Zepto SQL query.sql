### Confirming the data was imported by checking the first 10 Rows
SELECT TOP 10 *
FROM dbo.zepto_v2;

## Checking the total number of records
SELECT COUNT(*) AS Total_Records
FROM dbo.zepto_v2

## Checking for Missing Values
SELECT *
FROM dbo.zepto_v2
WHERE Category IS NULL
	OR name IS NULL
	OR discountPercent IS NULL
	OR availableQuantity IS NULL
	OR discountedSellingPrice IS NULL
	OR weightInGms IS NULL
	OR outOfStock IS NULL
	OR quantity IS NULL;


## Check for duplicate records
SELECT
	Category,
	name, 
	discountPercent,
	availableQuantity,
	discountedSellingPrice,
	weightInGms,
	outOfStock,
	quantity,
	COUNT(*) AS Duplicate_Count
FROM dbo.zepto_v2
GROUP BY
	Category,
	name,
	discountPercent,
	availableQuantity,
	discountedSellingPrice,
	weightInGms,
	outOfStock,
	quantity
HAVING COUNT(*) >1;

## Identify Invalid Product Prices
SELECT *
FROM dbo.zepto_v2
WHERE mrp <= 0
	OR discountedSellingPrice <= 0
	or discountedSellingPrice > mrp;

## Check for Invalid Product Weight
SELECT *
FROM dbo.zepto_v2
WHERE weightInGms <= 0;

## Check for inventory inconsistencies
SELECT *
FROM dbo.zepto_v2
WHERE (outOfStock = 1 AND availableQuantity > 0)
	OR (outOfStock = 0 AND availableQuantity = 0);

## Create a cleaned dataset
GO
CREATE VIEW dbo.zepto_v2Clean AS
	SELECT DISTINCT
		TRIM(Category) AS Category,
		TRIM(name) AS Product_Name,
		mrp AS MRP,
		discountPercent AS Discount_Percent,
		availableQuantity AS Available_Quantity,
		discountedSellingPrice AS Selling_Price,
		weightInGms AS Weight,
		outOfStock AS Out_Of_Stock,
		quantity as Quantity
	FROM dbo.zepto_v2
	WHERE mrp > 0
		AND discountedSellingPrice > 0
		AND discountedSellingPrice <= mrp;
GO

## Objective 2: Evaluate Product Availability and Identify Inventory Shortage
1. Determine the number of instock and out of stock product listings
SELECT
	CASE
		WHEN Out_Of_Stock = 1 THEN 'Out of Stock'
		ELSE 'In Stock'
	END AS Stock_Status,
	COUNT(*) AS Total_Listings
FROM dbo.zepto_v2Clean
GROUP BY Out_Of_Stock;

2. Calculate the Stockout Percentage
SELECT
	CAST(
		SUM(CASE WHEN Out_Of_Stock = 1 THEN 1 ELSE 0 END)
		* 100.0 / NULLIF(COUNT(*), 0)
		AS DECIMAL(10,2)
		) AS Stockout_Percentage
FROM dbo.zepto_v2Clean

3. Identify out of stock products
SELECT
	Product_Name,
	Category,
	Available_Quantity
FROM dbo.zepto_v2Clean
WHERE Out_Of_Stock = 1
ORDER BY Product_Name ASC;

4. Products with low inventory levels
SELECT 
	Product_Name,
	Category,
	Available_Quantity
FROM dbo.zepto_v2Clean
WHERE Available_Quantity BETWEEN 1 AND 2
ORDER BY Available_Quantity ASC;

5. Categories with the highest stockout rates
SELECT 
	Category,
	COUNT(*) AS Total_Listings,
	SUM(CASE WHEN Out_Of_Stock = 1 THEN 1 ELSE 0 END)
		AS Out_Of_Stock_Listings,
	CAST(
		SUM(CASE WHEN Out_Of_Stock = 1 THEN 1 ELSE 0 END)
		* 100.0 / NULLIF(COUNT(*), 0)
		AS DECIMAL(10,2)
	) AS Stockout_Percentage
FROM dbo.zepto_v2Clean
GROUP BY Category
ORDER BY Stockout_Percentage DESC;

## Analyse Product Distribution Across Different Categories
1. Determine the number of categories
SELECT COUNT(DISTINCT Category) AS Total_Categories
FROM dbo.zepto_v2Clean;

2. Number of Product Listings in Each Category
SELECT
	Category,
	COUNT(*) AS Total_Listings
FROM dbo.zepto_v2Clean
GROUP BY Category
ORDER BY Total_Listings DESC;

3. Percentage Contribution of Each Category
SELECT
	Category,
	COUNT(*) AS Total_Listings,
	CAST(
		COUNT(*) * 100.0 /
		(SELECT COUNT (*) FROM dbo.zepto_v2Clean)
		AS DECIMAL (10,2)
	) AS Percentage_Contribution
FROM dbo.zepto_v2Clean
GROUP BY Category
ORDER BY Percentage_Contribution DESC;

4. Available Inventory by Category
SELECT
	Category,
	SUM(Available_Quantity) AS Total_Available_Stock
FROM dbo.zepto_v2Clean
GROUP BY Category
ORDER BY Total_Available_Stock DESC;

## Product Pricing and Discount Strategies
1. Pricing Statistics
SELECT
	CAST(
		AVG(CAST(Selling_Price AS DECIMAL(12,2)))
		AS DECIMAL(12,2)
	) AS Average_Selling_Price,
	MIN(Selling_Price) AS Minimum_Selling_Price,
	MAX(Selling_Price) AS Maximum_Selling_Price
FROM dbo.zepto_v2Clean

2. Top 10 Product Listings
SELECT TOP 10
	Product_Name,
	Category,
	Selling_Price
FROM dbo.zepto_v2Clean
ORDER BY Selling_Price DESC;

3. 10 Least Expensive Product Listings
SELECT TOP 10
	Product_Name,
	Category,
	Selling_Price
FROM dbo.zepto_v2Clean
ORDER BY Selling_Price ASC;

4. Products Offering the Highest Discount
SELECT TOP 10
	Product_Name,
	Category,
	MRP,
	Selling_Price,
	Discount_Percent
FROM dbo.zepto_v2Clean
ORDER BY Discount_Percent DESC;

5. Average Discount by Category
SELECT
	Category,
	CAST(
		AVG(CAST(Discount_Percent AS DECIMAL(10,2)))
		AS DECIMAL(10,2)
	) AS Average_Discount
FROM dbo.zepto_v2Clean
GROUP BY Category
ORDER BY Average_Discount DESC;

6. Product Listings Based on their Discount Levels
SELECT
	Product_Name,
	Category,
	Discount_Percent,
	CASE 
		WHEN Discount_Percent = 0 THEN 'No Discount'
		WHEN Discount_Percent <= 10 THEN 'Low Discount'
		WHEN Discount_Percent <= 30 THEN 'Medium Discount'
		ELSE 'High Discount'
	END AS Discount_Category
FROM dbo.zepto_v2Clean;

## Retail Value of the Available Inventory
1. Total Estimated Retail Inventory Value
SELECT
	CAST(
		SUM(CAST(Selling_Price AS DECIMAL(18,2))
		* Available_Quantity)
	AS DECIMAL(18,2)
) AS Total_Inventory_Value
FROM dbo.zepto_v2Clean

2. Estimated Inventory Value By Category
SELECT 
	Category,
	SUM(Available_Quantity) AS Total_Stock,
	CAST(
		SUM(CAST(Selling_Price AS DECIMAL(18,2))
		* Available_Quantity)
		AS DECIMAL(18,2)
	) AS Inventory_Value
FROM dbo.zepto_v2Clean
GROUP BY Category
ORDER BY Inventory_Value DESC;

3. Estimated Inventory Value Per Product Listing
SELECT
	Product_Name,
	Category,
	Selling_Price,
	Available_Quantity,
	Selling_Price * Available_Quantity 
		AS Inventory_Value
FROM dbo.zepto_v2Clean
ORDER BY Inventory_Value DESC;

4. Effects of Duplicated Category Records on Inventory Value
SELECT 
	SUM(CAST(Selling_Price AS DECIMAL(18,2))
		* Available_Quantity) AS Adjusted_Inventory_Value
FROM
(
SELECT DISTINCT
	Product_Name,
	MRP,
	Discount_Percent,
	Available_Quantity,
	Selling_Price,
	Weight,
	Out_Of_Stock,
	Quantity
FROM dbo.zepto_v2Clean
) AS Distinct_Records;


## Products Offering the Best Value Relative to their Weight
1. Price Per 100 Grams
SELECT
	Product_Name,
	Category,
	Selling_Price,
	Weight,
	CAST(
		Selling_Price * 100.0 / NULLIF(Weight, 0)
		AS DECIMAL(12,2)
	) AS Price_Per_100_Grams
FROM dbo.zepto_v2Clean
WHERE Weight > 0
ORDER BY Price_Per_100_Grams ASC;

2. Affordability Within a Particular Category
SELECT TOP 10
	Product_Name,
	Category,
	Weight,
	Selling_Price,
	CAST(
	Selling_Price * 100.0 /NULLIF(Weight, 0)
	AS DECIMAL(12,2)
) AS Price_Per_100_Grams
FROM dbo.zepto_v2Clean
WHERE Weight > 0
	AND Out_Of_Stock = 0
ORDER BY Price_Per_100_Grams ASC;

3. Affordability within a particular category
SELECT
	Product_Name,
	Weight,
	Selling_Price,
	CAST(
		Selling_Price * 100.0 / NULLIF(Weight, 0)
		AS DECIMAL(12,2)
	) AS Price_Per_100_Grams
FROM dbo.zepto_v2Clean
WHERE Category = 'Fruits & Vegetables'
	AND Weight > 0
	AND Out_Of_Stock = 0
ORDER BY Price_Per_100_Grams ASC;

##  Inventory Monitoring Table
SELECT 
	Product_Name,
	Category,
	Available_Quantity,
	Selling_Price,
	CASE
		WHEN Available_Quantity = 0 THEN 'Out of Stock'
		WHEN Available_Quantity <= 2 THEN 'Low Stock'
		ELSE 'Stock Available'
	END AS Inventory_Status,
	CASE
		WHEN Available_Quantity = 0 THEN 'Review Restocking'
		WHEN Available_Quantity <= 2 THEN 'Monito Inventory'
		ELSE 'Maintain Inventory Monitoring'
	END AS Recommended_Action
FROM dbo.zepto_v2Clean
ORDER BY Available_Quantity ASC;

2. Summary of Inventory Levels
SELECT
    Inventory_Status,
    COUNT(*) AS Total_Listings
FROM
(
    SELECT
        CASE
            WHEN Available_Quantity = 0 THEN 'Out of Stock'
            WHEN Available_Quantity <= 2 THEN 'Low Stock'
            ELSE 'Stock Available'
        END AS Inventory_Status
    FROM dbo.zepto_v2Clean
) AS Inventory
GROUP BY Inventory_Status
ORDER BY Total_Listings DESC;