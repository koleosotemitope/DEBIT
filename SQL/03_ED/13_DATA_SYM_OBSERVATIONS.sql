
-- $Database = RESEARCH

--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop SYM_OBSERVATIONS
DROP TABLE IF EXISTS DEBIT.SYM_OBSERVATIONS
;

--$Dataframe = Create SYM_OBSERVATIONS

WITH Cohort AS (
    SELECT *
    FROM [LIVE_EPR]..[RDS].DEBIT_AUX_ED_VISITS
)

, Vitals AS (
    SELECT  Cohort.PATIENT_ID                                        AS PATIENT_ID
        ,   Cohort.PATIENT_HASH                                      AS PATIENT_HASH  
        ,   Cohort.ED_VISIT_HASH                                     AS ED_VISIT_HASH        
        ,   Cohort.SPELL_ID                                          AS SPELL_ID 
        ,   res_resid                                                AS RES_RESID
        ,   Attendance.atd_num                                       AS ATD_NUM
        ,   res_atdid                                                AS RES_ATDID
        ,   res_date                                                 AS RES_DATE
        ,   DATEPART(YEAR, res_date)                                 AS RES_YEAR        
        ,   res_field8                                               AS RESP               -- Resps Field
        ,   LookupsSc.lkp_name                                       AS SCALE_NAME -- scale lkp_name
        ,   LookupsAo.Lkp_Name                                       AS AIR_O2_NAME -- air or o2 lkp_name
        ,   res_field7                                               AS SPO2               -- spo2 value
        ,   res_field9                                               AS SYSTOLIC_BP        -- bp sys value
        ,   res_field11                                              AS HEART_RATE        -- pulse value
        ,   LookupsAvpu.lkp_name                                     AS AVPU_NAME -- avpu lkp_name
        ,   res_field12                                              AS TEMPERATURE       -- temp value
        ,   ROW_NUMBER() OVER (
                PARTITION BY res_atdid ORDER BY res_resid ASC )      AS rn
    FROM Cohort Cohort
    LEFT JOIN [SYMPHONY].[SGH_MASTER].[dbo].[Attendance_Details] Attendance
        ON (Cohort.LOCAL_ATTENDANCE_NUMBER COLLATE DATABASE_DEFAULT = Attendance.atd_num COLLATE DATABASE_DEFAULT)
    LEFT JOIN [SYMPHONY].[SGH_MASTER].[dbo].[Result_details] Results
        ON (Results.res_atdid = Attendance.atd_id)
    LEFT JOIN [SYMPHONY].[SGH_MASTER].[dbo].[Lookups] LookupsAo
        ON (res_field2 = LookupsAo.lkp_id)
    LEFT JOIN [SYMPHONY].[SGH_MASTER].[dbo].[Lookups] LookupsSc
        ON (res_field3 = LookupsSc.lkp_id)
    LEFT JOIN [SYMPHONY].[SGH_MASTER].[dbo].[Lookups] LookupsAvpu
        ON (res_field1 = LookupsAvpu.lkp_id)
)
-- $Dataframe = ED_VITALS
SELECT  PATIENT_ID
    ,   SPELL_ID
    ,   RES_DATE
    ,   RES_YEAR
    ,   RESP
    ,   SCALE_NAME
    ,   SPO2
    ,   SYSTOLIC_BP
    ,   HEART_RATE
    ,   TEMPERATURE
    ,   ROW_NUMBER() OVER ( ORDER BY PATIENT_ID, SPELL_ID, RES_DATE ) AS OBSERVATION_ID
INTO DEBIT.SYM_OBSERVATIONS
FROM Vitals
WHERE 
    NULLIF(LTRIM(RTRIM(CONVERT(VARCHAR(100), SPO2))), '') IS NOT NULL
    OR NULLIF(LTRIM(RTRIM(CONVERT(VARCHAR(100), SYSTOLIC_BP))), '') IS NOT NULL
    OR NULLIF(LTRIM(RTRIM(CONVERT(VARCHAR(100), HEART_RATE))), '') IS NOT NULL
    OR NULLIF(LTRIM(RTRIM(CONVERT(VARCHAR(100), TEMPERATURE))), '') IS NOT NULL;


