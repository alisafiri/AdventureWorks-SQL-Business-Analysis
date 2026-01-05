-- SQL Queries for Business Analysis
-- Query 1: Total Sales by Year 

SELECT
    YEAR(OrderDate) AS SalesYear,
    COUNT(DISTINCT SalesOrderNumber) AS NumberOfOrders,
    SUM(SalesAmount) AS TotalSales,
    AVG(SalesAmount) AS AverageOrderValue
FROM 
    FactInternetSales
GROUP BY 
    YEAR(OrderDate)
ORDER BY 
    SalesYear;

-- Query 2: Monthly Sales Trends with Month Names
SELECT
    d.CalendarYear,
    d.EnglishMonthName,
    SUM(SalesAmount) AS MonthlySales,
    COUNT(*) AS total
FROM 
    FactInternetSales fis
    JOIN DimDate d 
    ON fis.OrderDateKey = d.DateKey
GROUP BY 
    d.CalendarYear, d.EnglishMonthName, d.MonthNumberOfYear
ORDER BY 
    d.CalendarYear, d.MonthNumberOfYear;

-- Query 3: Sales Performance by Year and Quarter
-- Objective: Understand overall sales trends over time.

SELECT 
    d.CalendarYear,
    d.CalendarQuarter,
    SUM(fis.SalesAmount) AS TotalSales,
    COUNT(DISTINCT fis.SalesOrderNumber) AS NumberOfOrders,
    AVG(fis.SalesAmount) AS AvgOrderValue
FROM 
    FactInternetSales fis
    JOIN DimDate d 
    ON fis.OrderDateKey = d.DateKey
GROUP BY 
    d.CalendarYear, d.CalendarQuarter
ORDER BY 
    d.CalendarYear, d.CalendarQuarter;

-- Query 4: Top 10 Customers by Total Spending

SELECT TOP 10
    c.CustomerKey,
    CONCAT(c.FirstName, ' ', c.LastName) AS FullName,
    EnglishOccupation AS Occupation,
    EnglishCountryRegionName AS Country,
    SUM(SalesAmount) AS Totalspent,
    COUNT(SalesOrderNumber) AS NumberOfpurchases
FROM 
    FactInternetSales fis
    JOIN DimCustomer c 
    ON fis.CustomerKey = c.CustomerKey
    JOIN DimGeography g 
    ON c.GeographyKey = g.GeographyKey
WHERE c.MaritalStatus IS NOT NULL
GROUP BY 
    c.CustomerKey, c.FirstName, c.LastName, c.EnglishOccupation, g.EnglishCountryRegionName
ORDER BY 
    Totalspent DESC;

-- Query 5: Top 5 Products in Each Category
WITH ProductSales AS (
SELECT
    pc.EnglishProductCategoryName AS Category,
    p.EnglishProductName AS ProductName,
    SUM(fis.SalesAmount) AS TotalSales,
    SUM(fis.OrderQuantity) AS TotalOrderquantity,
    ROW_NUMBER() OVER (PARTITION BY pc.EnglishProductCategoryName 
    ORDER BY SUM(fis.SalesAmount) DESC) AS RankInCategory
FROM 
    FactInternetSales fis
    JOIN DimProduct p 
    ON fis.ProductKey = p.ProductKey
    JOIN DimProductSubcategory ps 
    ON p.ProductSubcategoryKey = ps.ProductSubcategoryKey
    JOIN DimProductCategory pc 
    ON ps.ProductCategoryKey = pc.ProductCategoryKey
GROUP BY 
    pc.EnglishProductCategoryName, p.EnglishProductName
)
SELECT
    Category,
    ProductName,
    TotalSales,
    TotalOrderquantity,
    RankInCategory
FROM ProductSales
WHERE RankInCategory <= 5
ORDER BY Category, RankInCategory;

-- Query 6: Product Sales Share by Category
WITH cte AS (
SELECT 
	EnglishProductCategoryName,
	EnglishProductName,
	SUM(salesamount) AS totalsales
FROM 
    DimProduct dp
    JOIN FactInternetSales fis 
    ON dp.ProductKey = fis.ProductKey
    JOIN DimProductSubcategory dps
    ON dp.ProductSubcategoryKey = dps.ProductSubcategoryKey
    JOIN DimProductCategory dpc
    ON dps.ProductCategoryKey = dpc.ProductCategoryKey
GROUP BY EnglishProductCategoryName,EnglishProductName 
)
SELECT
    EnglishProductCategoryName,
    EnglishProductName,
    TotalSales,
    CAST (TotalSales * 100.0 /
    SUM(TotalSales) OVER (PARTITION BY EnglishProductCategoryName)
    AS DECIMAL(10,2)) AS SharePercent
FROM cte
ORDER BY
    EnglishProductCategoryName,
    SharePercent DESC;

-- Query 7: Best Sales Month Each Year (Using Subquery)
SELECT
    CalendarYear,
    EnglishMonthName AS BestMonth,
    MonthlySales
FROM (
    SELECT
        d.CalendarYear,
        d.EnglishMonthName,
        SUM(fis.SalesAmount) AS MonthlySales,
        ROW_NUMBER() OVER (PARTITION BY d.CalendarYear ORDER BY SUM(fis.SalesAmount) DESC) 
        AS MonthRank
    FROM 
        FactInternetSales fis
        JOIN DimDate d ON fis.OrderDateKey = d.DateKey
    GROUP BY 
        d.CalendarYear, d.EnglishMonthName
) AS RankedMonths
WHERE 
    MonthRank = 1
ORDER BY 
    CalendarYear;