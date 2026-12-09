-- $Database = LIVE_EPR
--$Dataframe = Drop DEBIT_AUX_WARD_MOVEMENTS
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_WARD_MOVEMENTS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$Dataframe = Create DEBIT_AUX_WARD_MOVEMENTS
CREATE TABLE DEBIT_AUX_WARD_MOVEMENTS AS

WITH  AuxSpells AS (
        SELECT      Cohort.PATIENT_ID
                ,   AuxSpells.*
        FROM        DEBIT_AUX_COHORT    Cohort
        INNER JOIN  DEBIT_AUX_SPELLS    AuxSpells    ON (AuxSpells.PATIENT_HASH  = Cohort.PATIENT_HASH)
    )
    ,   WardMovements AS (
        SELECT  AuxSpells.PATIENT_ID                            AS PATIENT_ID
            ,   AuxSpells.SPELL_ID                              AS SPELL_ID    
            ,   AuxSpells.ADMISSION_NO                          AS ADMISSION_NO      
            ,   AuxSpells.LOCAL_ENCOUNTER_NO                    AS LOCAL_ENCOUNTER_NO
            ,   ROW_NUMBER() OVER(
                  PARTITION BY  AuxSpells.ADMISSION_NO
                  ORDER BY      Wards.IWE_STARTDATE ASC
                            ,   Wards.IWE_STARTTIME ASC)        AS SEQUENCE
            ,   TRIM(Wards.IWE_WARDCODE)                        AS WARD_CODE
            ,   TRIM(Wards.IWE_BAY)                             AS WARD_BAY
            ,   CASE 
                  WHEN Wards.IWE_STARTDATE IS NULL 
                  THEN NULL 
                  ELSE TO_DATE(
                          TO_CHAR(
                          Wards.IWE_STARTDATE
                          ,'DD-MON-YYYY')
                          ||' '
                          ||Wards.IWE_STARTTIME
                          ,'DD-MON-YYYY HH24:MI'
                          ) 
                END                                       AS START_DATE
            ,   CASE 
                    WHEN Wards.IWE_ENDDATE IS NULL 
                    THEN NULL 
                    ELSE TO_DATE(
                            TO_CHAR(
                            Wards.IWE_ENDDATE
                            ,'DD-MON-YYYY')
                            ||' '
                            ||Wards.IWE_ENDTIME
                            ,'DD-MON-YYYY HH24:MI'
                            ) 
                    END                                   AS END_DATE
        FROM        AuxSpells                  
        LEFT JOIN   CAMIS_IPS_IPS_WARDEPISODE   Wards     ON (Wards.IPE_EPINUMBER LIKE AuxSpells.CAMIS_SPELL_NO||'%')
    )
    ,   WardMovementsValid AS (
        SELECT      WardMovements.*
                ,   WP.IWP_CAREINTENS                     AS IWP_CAREINTENS
                ,   CASE
                      WHEN WP.IWP_CAREINTENS = '11'
                      THEN 'Y'
                      ELSE 'N'
                    END                                 AS HDU_OR_ICU
        FROM WardMovements
        LEFT JOIN RDS.DEBIT_AUX_WARD_PLAN WP    ON (TRIM(WP.IWP_WARD)           = WardMovements.WARD_CODE
                                                    AND WardMovements.START_DATE    BETWEEN WP.PLAN_START_DATE 
                                                                                    AND WP.PLAN_END_DATE)
)
SELECT  * 
FROM    WardMovementsValid
ORDER BY ADMISSION_NO
;

