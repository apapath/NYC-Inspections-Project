-- GET A SENSE OF THE DATA
-- How many inspections are in the dataset?
SELECT COUNT(*) FROM inspections

-- Take a sneak peek at our dataset
SELECT * FROM inspections 
LIMIT 5
		
-- DATA CLEANING
-- 1. On restaurant that have not been inspected yet, the inspection date is set as  1/1/1900.
-- How many placeholder dates do we have?
SELECT COUNT(*) FROM inspections
WHERE "INSPECTION DATE" = '01-01-1900' 

-- Set those dates to NULL
UPDATE inspections 
SET "INSPECTION DATE" = NULL
WHERE "INSPECTION DATE" = '01-01-1900' 

-- Check both inspection date and grade date columns data type. Date so we are ok.
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'inspections'
  AND column_name IN ('INSPECTION DATE','GRADE DATE')

-- 2. Standardize boroughs.
SELECT DISTINCT "BORO" FROM inspections

UPDATE inspections
SET "BORO" = NULL
WHERE "BORO" = '0'

-- 3. Standardize cuisine descriptions
SELECT DISTINCT "CUISINE DESCRIPTION" FROM inspections

UPDATE inspections
SET "CUISINE DESCRIPTION" = NULL
WHERE "CUISINE DESCRIPTION" IN ('Other', 'Not Listed/Not Applicable')

UPDATE inspections
SET "CUISINE DESCRIPTION" = 'Asian'
WHERE "CUISINE DESCRIPTION" IN ('Chinese', 'Chinese/Japanese', 'Chinese/Cuban', 'Japanese', 'Korean', 'Thai',
								'Southeast Asian', 'Asian/Asian Fusion', 'Indonesian', 'Filipino')

UPDATE inspections
SET "CUISINE DESCRIPTION" = 'Sandwiches/Salads/Soups'
WHERE "CUISINE DESCRIPTION" IN ('Soups','Salads','Sandwiches','Soups/Salads/Sandwiches','Sandwiches/Salads/Mixed Buffet')

UPDATE inspections
SET "CUISINE DESCRIPTION" = 'Snacks/Street Food'
WHERE "CUISINE DESCRIPTION" IN ('Hotdogs','Hotdogs/Pretzels','Bagels/Pretzels')

UPDATE inspections
SET "CUISINE DESCRIPTION" = 'Bakery/Desserts'
WHERE "CUISINE DESCRIPTION" IN ('Bakery Products/Desserts','Donuts','Frozen Desserts','Nuts/Confectionary')

UPDATE inspections
SET "CUISINE DESCRIPTION" = 'Beverages'
WHERE "CUISINE DESCRIPTION" IN ('Coffee/Tea','Juice, Smoothies, Fruit Salads','Bottled Beverages')

--4. Standardize phone numbers.
-- Count how many NULL values we have
SELECT COUNT(*) FROM inspections 
WHERE "PHONE" IS NULL

-- Remove all non-numeric characters
UPDATE inspections
SET "PHONE" = REGEXP_REPLACE("PHONE", '[^0-9]', '', 'g')

-- Count how many phone entries are not 10 digits long
SELECT LENGTH("PHONE") AS digits, COUNT(*)
FROM inspections
WHERE LENGTH("PHONE") <> 10
GROUP BY LENGTH("PHONE")
ORDER BY digits

-- Trim 11 digit numbers that start with '1' down to last 10 digits
UPDATE inspections
SET "PHONE" = RIGHT("PHONE", 10)
WHERE LENGTH("PHONE") = 11
  AND LEFT("PHONE", 1) = '1'

-- Nullify anything that still isn't exactly 10 digits
UPDATE inspections
SET "PHONE" = NULL
WHERE LENGTH("PHONE") <> 10

--5. Standardize zip codes.
-- Count how many ZIP codes are longer/shorter than 5 characters
SELECT COUNT(*) 
FROM inspections
WHERE LENGTH("ZIPCODE") <> 5

-- Nullify anything that still isn't exactly 5 digits
UPDATE inspections
SET "ZIPCODE" = NULL
WHERE LENGTH("ZIPCODE") <> 5

-- Group by zipcode and count frequency
SELECT "ZIPCODE", COUNT(*)
FROM inspections
GROUP BY "ZIPCODE"
ORDER BY COUNT(*) DESC

-- Convert N/A entries to NULL
UPDATE inspections
SET "ZIPCODE" = NULL
WHERE "ZIPCODE" = 'N/A'

-- Check how many NULL values we have
SELECT COUNT(*) FROM inspections 
WHERE "ZIPCODE" IS NULL

-- 6. Inspect Score and Grade columns
-- Check min, max and average scores
SELECT MIN("SCORE"), MAX("SCORE"), AVG("SCORE")
FROM inspections

-- Find how many have missing scores
SELECT COUNT(*) AS null_scores
FROM inspections
WHERE "SCORE" IS NULL

-- Find how many have missing grades
SELECT COUNT(*) AS null_grades
FROM inspections
WHERE "GRADE" IS NULL

-- Explore unusually high scores (max was 175)
SELECT "SCORE", "GRADE"
FROM inspections
WHERE "SCORE" > 100
ORDER BY "SCORE" DESC

-- EXPLORATORY DATA ANALYSIS (EDA)
-- Overall Analysis
-- 1. How many inspections per borough?
SELECT "BORO", COUNT(*) AS "No. of Inspections"
FROM inspections
GROUP BY "BORO"
ORDER BY "No. of Inspections" DESC

-- 2. Distribution of grades across NYC.
SELECT "GRADE", COUNT(*) AS "No. of Inspections",
		ROUND(100 * COUNT(*)/ SUM(COUNT(*)) OVER (), 2) AS "Percentage"
FROM inspections
GROUP BY "GRADE"
ORDER BY "Percentage" DESC

-- 3. Most common inspection types
SELECT "INSPECTION TYPE", COUNT(*) AS "No. of Inspections"
FROM inspections
GROUP BY "INSPECTION TYPE"
ORDER BY "No. of Inspections" DESC

-- Violation Analysis
-- 1. Top 10 most frequent violations
SELECT "VIOLATION DESCRIPTION", "CRITICAL FLAG", COUNT(*) AS "No. of Occurrences"
FROM inspections
GROUP BY "VIOLATION DESCRIPTION", "CRITICAL FLAG"
ORDER BY "No. of Occurrences" DESC
LIMIT 10

-- 2. Critical vs Not. Critical Violations
SELECT "CRITICAL FLAG", COUNT(*) AS violations,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM inspections WHERE "CRITICAL FLAG" IS NOT NULL), 2) AS percentage
FROM inspections
WHERE "CRITICAL FLAG" IS NOT NULL
GROUP BY "CRITICAL FLAG"

-- 3. Critical Violations per Borough (As a percentage)
-- Approach 1 - Which percentage of all the critical violations were located in each boro. 
-- This has the drawback that the larger boroughs will of course have a higher percentage.
SELECT "BORO", COUNT(*) AS Violations,
		ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM inspections WHERE "CRITICAL FLAG" = 'Critical'), 2) AS "Percentage of Critical Flags"
FROM inspections
WHERE "CRITICAL FLAG" = 'Critical'
GROUP BY "BORO"
ORDER BY "violations" DESC

-- Approach 2 - Percentage of critical flags vs overall inspections in each borough.
-- Normalizes for borough size.
SELECT "BORO", 
		COUNT(*) FILTER (WHERE "CRITICAL FLAG" = 'Critical') AS critical_violations,
		COUNT(*) AS total_inspections,
		ROUND(100.0 * COUNT(*) FILTER (WHERE "CRITICAL FLAG" = 'Critical') / COUNT(*), 2) AS Critical_Percentage
FROM inspections
WHERE "BORO" IS NOT NULL
GROUP BY "BORO"
ORDER BY Critical_Percentage DESC

-- Cuisine Analysis
-- 1. Compare grades by cuisine type
SELECT "CUISINE DESCRIPTION",
       "GRADE",
       COUNT(*) AS inspections
FROM inspections
WHERE "GRADE" IN ('A', 'B', 'C')
GROUP BY "CUISINE DESCRIPTION", "GRADE"
ORDER BY "CUISINE DESCRIPTION", "GRADE" DESC

-- 2. Find the top 5 cuisines with the lowest average scores.
SELECT "CUISINE DESCRIPTION", 
       ROUND(AVG("SCORE"), 2) AS Average_Grade,
       COUNT(*) AS Inspections,
	   DENSE_RANK() OVER (ORDER BY AVG("SCORE") ASC) AS rank
FROM inspections
WHERE "SCORE" IS NOT NULL
GROUP BY "CUISINE DESCRIPTION"
HAVING COUNT(*) > 50
ORDER BY rank
LIMIT 5
