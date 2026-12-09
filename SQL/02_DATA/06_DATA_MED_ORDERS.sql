--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop MED_ORDERS
DROP TABLE IF EXISTS DEBIT.MED_ORDERS
;

--$Dataframe = Create MED_ORDERS
WITH    PatientSpells AS (
        SELECT       Cohort.PATIENT_ID          
                    ,Spells.SPELL_ID
                    ,Spells.ADMISSION_DATE               AS ADMISSION_DATE   
                    ,Spells.DISCHARGE_DATE               AS DISCHARGE_DATE
                    ,Cohort.Lnkpid
        FROM         DEBIT.AUX_SPELLS              Spells 
        LEFT JOIN    DEBIT.AUX_JAC_COHORT          Cohort         ON    (Cohort.PATIENT_HASH    = Spells.PATIENT_HASH)
        WHERE   1=1
    )
    ,   Medications AS (
        SELECT        PatientSpells.PATIENT_ID              AS PATIENT_ID
                  ,   PatientSpells.SPELL_ID                AS SPELL_ID
                  ,   MedOrders.ORDER_TYPE                  AS ORDER_TYPE
                  ,   FORMAT(CAST(start_date AS DATETIME) 
                      +CAST(start_time AS DATETIME)
                      ,'yyyy-MM-dd HH:mm:ss')               AS PRESCRIPTION_START_DATETIME
                  ,   FORMAT(CAST(stop_date AS DATETIME)
                      +CAST( stop_time AS DATETIME)
                      ,'yyyy-MM-dd HH:mm:ss')               AS PRESCRIPTION_STOP_DATETIME
                  ,   MedOrders.PRESCRIBING_DRUG_ID         AS DRUG_ID
        FROM        PatientSpells
        INNER JOIN  WAREHOUSE.JAC.X_MED_ORDERS  MedOrders   ON (MedOrders.lnkpid    = PatientSpells.lnkpid
                                                            AND FORMAT(CAST(start_date AS DATETIME) + CAST(start_time AS DATETIME), 'yyyy-MM-dd HH:mm:ss')  
                                                            BETWEEN  PatientSpells.ADMISSION_DATE 
                                                            AND PatientSpells.DISCHARGE_DATE)
        INNER JOIN  WAREHOUSE.JAC.DRUG          Drug        ON (Drug.DrugId         = MedOrders.prescribing_drug_id)
        WHERE   1=1
            AND ORDER_TYPE='INPATIENT'
        )
SELECT  IDENTITY(BIGINT, 1, 1) AS MED_ORDER_ID   
       , Medications.*   
INTO    DEBIT.MED_ORDERS
FROM    Medications
;
