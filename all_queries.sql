\c telecom_analysis
 
CREATE TABLE telecom_data (
  costat VARCHAR(50),
  curcd VARCHAR(10),
  datafmt VARCHAR(50),
  indfmt VARCHAR(50),
  consol VARCHAR(50),
  tic VARCHAR(20),
  datadate VARCHAR(20),
  gvkey INTEGER,
  conm VARCHAR(200),
  sic INTEGER,
  fyear INTEGER,
  at NUMERIC(15,2),
  ceq NUMERIC(15,2),
  dlc NUMERIC(15,2),
  dltt NUMERIC(15,2),
  lt NUMERIC(15,2),
  re NUMERIC(15,2),
  cogs NUMERIC(15,2),
  ebit NUMERIC(15,2),
  revt NUMERIC(15,2),
  xint NUMERIC(15,2),
  oancf NUMERIC(15,2),
  csho NUMERIC(15,2),
  prcc_f NUMERIC(15,2)
);
 
COPY telecom_data FROM 'Your path to original_dataset_2020_2025.csv'
DELIMITER ','
CSV HEADER;
 
SELECT COUNT(*) FROM telecom_data;
 
\COPY (
SELECT 
  conm as company_name,
  AVG(dltt + dlc) as avg_total_debt,
  MAX(dltt + dlc) as max_total_debt,
  MIN(dltt + dlc) as min_total_debt,
  COUNT(DISTINCT fyear) as years_analyzed
FROM telecom_data
GROUP BY conm
ORDER BY avg_total_debt DESC
) TO 'Your path to 01_total_debt_by_company.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  (dltt + dlc) as total_debt,
  LAG(dltt + dlc) OVER (PARTITION BY conm ORDER BY fyear) as previous_year_debt,
  ROUND((dltt + dlc) - LAG(dltt + dlc) OVER (PARTITION BY conm ORDER BY fyear), 0) as debt_change
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 02_debt_trend_over_time.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  (dltt + dlc) as total_debt,
  ceq as common_equity,
  ROUND(((dltt + dlc) / ceq)::NUMERIC, 2) as debt_to_equity_ratio,
  CASE 
    WHEN (dltt + dlc) / ceq < 0.5 THEN 'Conservative'
    WHEN (dltt + dlc) / ceq < 1.0 THEN 'Moderate'
    WHEN (dltt + dlc) / ceq < 1.5 THEN 'Aggressive'
    ELSE 'Very High'
  END as leverage_category
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 03_debt_to_equity_ratio.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  ebit,
  xint as interest_expense,
  ROUND((ebit / xint)::NUMERIC, 2) as interest_coverage_ratio,
  CASE 
    WHEN ebit / xint > 10 THEN 'Excellent'
    WHEN ebit / xint > 5 THEN 'Good'
    WHEN ebit / xint > 2.5 THEN 'Fair'
    WHEN ebit / xint > 1.5 THEN 'Weak'
    ELSE 'Very Weak'
  END as coverage_quality
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 04_interest_coverage_ratio.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  oancf as operating_cash_flow,
  xint as interest_expense,
  ROUND((oancf / xint)::NUMERIC, 2) as dscr,
  CASE 
    WHEN oancf / xint > 10 THEN 'Excellent'
    WHEN oancf / xint > 5 THEN 'Good'
    WHEN oancf / xint > 2.5 THEN 'Adequate'
    WHEN oancf / xint > 1.5 THEN 'Tight'
    ELSE 'Stressed'
  END as cash_coverage_quality
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 05_debt_service_coverage.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  xint as interest_expense,
  (dltt + dlc) as total_debt,
  ROUND((100 * (xint / (dltt + dlc)))::NUMERIC, 2) as wacd_percent
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 06_weighted_avg_cost_of_debt.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  (dltt + dlc) as total_debt,
  at as total_assets,
  ROUND(((dltt + dlc) / at)::NUMERIC, 2) as debt_to_assets_ratio,
  ROUND((100 * ((dltt + dlc) / at))::NUMERIC, 1) as pct_debt_financed
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 08_debt_to_assets.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  (dltt + dlc) as total_debt,
  ceq as common_equity,
  oancf as operating_cash_flow,
  ebit,
  xint as interest_expense,
  ROUND(((dltt + dlc) / ceq)::NUMERIC, 2) as d_e_ratio,
  ROUND((ebit / xint)::NUMERIC, 2) as interest_coverage,
  ROUND((oancf / xint)::NUMERIC, 2) as dscr
FROM telecom_data
ORDER BY fyear DESC, ((dltt + dlc) / ceq) DESC
) TO 'Your path to 09_leverage_comparison.csv' WITH (FORMAT csv, HEADER);
 
\COPY (
SELECT 
  conm as company_name,
  fyear as fiscal_year,
  ROUND(((dltt + dlc) / ceq)::NUMERIC, 2) as d_e_ratio,
  LAG(ROUND(((dltt + dlc) / ceq)::NUMERIC, 2)) OVER (PARTITION BY conm ORDER BY fyear) as previous_year_d_e,
  ROUND((ebit / xint)::NUMERIC, 2) as icr,
  LAG(ROUND((ebit / xint)::NUMERIC, 2)) OVER (PARTITION BY conm ORDER BY fyear) as previous_year_icr,
  CASE 
    WHEN ROUND(((dltt + dlc) / ceq)::NUMERIC, 2) < LAG(ROUND(((dltt + dlc) / ceq)::NUMERIC, 2)) OVER (PARTITION BY conm ORDER BY fyear) THEN 'Improving'
    WHEN ROUND(((dltt + dlc) / ceq)::NUMERIC, 2) > LAG(ROUND(((dltt + dlc) / ceq)::NUMERIC, 2)) OVER (PARTITION BY conm ORDER BY fyear) THEN 'Worsening'
    ELSE 'Flat'
  END as leverage_trend
FROM telecom_data
ORDER BY conm, fyear
) TO 'Your path to 12_year_over_year_changes.csv' WITH (FORMAT csv, HEADER);
