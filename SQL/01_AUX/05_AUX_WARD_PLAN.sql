-- $Database = LIVE_EPR

--$Dataframe = Drop DEBIT_AUX_WARD_PLAN
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_WARD_PLAN'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$Dataframe = Create DEBIT_AUX_WARD_PLAN
CREATE TABLE DEBIT_AUX_WARD_PLAN AS 

    
WITH    CareIntensityChanges AS (
        SELECT  IWP_WARD                                AS IWP_WARD
            ,   IWP_STARTDATE                           AS IWP_STARTDATE
            ,   IWP_ENDDATE                             AS IWP_ENDDATE
            ,   IWP_CAREINTENS                          AS IWP_CAREINTENS
            ,   COALESCE(LAG(IWP_CAREINTENS) 
                   OVER (
                       PARTITION BY IWP_WARD 
                       ORDER BY IWP_STARTDATE)
                   ,   IWP_CAREINTENS)                 AS PREV_CARE_INTENSITY
        FROM    CAMIS_IPS_IPS_WARDOPPLAN
    )
      , GroupedChanges AS (
        SELECT  IWP_WARD
            ,   IWP_STARTDATE
            ,   IWP_ENDDATE
            ,   IWP_CAREINTENS
            ,   ROW_NUMBER() OVER (
               PARTITION BY  IWP_WARD 
               ORDER BY      IWP_STARTDATE) - ROW_NUMBER() OVER (
                       PARTITION BY IWP_WARD
                                 ,   IWP_CAREINTENS 
                       ORDER BY IWP_STARTDATE)                AS CareChangeGroup
        FROM    CareIntensityChanges
    )
    ,   WardPlans AS (
        SELECT  TRIM(IWP_WARD)              AS IWP_WARD
            ,   MIN(IWP_STARTDATE)          AS CombinedStartDate
            ,   CASE -- If there is any NULL value in the IWP_ENDDATE, set CombinedEndDate as NULL for the whole group.
                  WHEN COUNT(CASE 
                               WHEN IWP_ENDDATE IS NULL THEN 1 END) > 0 
                  THEN NULL
                  ELSE MAX(IWP_ENDDATE) 
                END                         AS CombinedEndDate
            ,   IWP_CAREINTENS              AS IWP_CAREINTENS

        FROM GroupedChanges
        GROUP BY    IWP_WARD
                ,   IWP_CAREINTENS
                ,   CareChangeGroup
        ORDER BY    IWP_WARD
                ,   CombinedStartDate
    )

   ,   FinalWardPlans AS (
    SELECT      IWP_WARD                    AS IWP_WARD
            ,   CombinedStartDate           AS PLAN_START_DATE
            ,   CASE 
                  WHEN CombinedEndDate IS NOT NULL 
                  THEN CombinedEndDate  
                  ELSE SYSDATE 
                END                         AS PLAN_END_DATE
            ,   IWP_CAREINTENS              AS IWP_CAREINTENS
    FROM  WardPlans

    )

SELECT  * 
FROM    FinalWardPlans
;






