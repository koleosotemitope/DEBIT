--$Database  = Research
--$Dataframe = Set Database big_projects
use big_projects
;

--$Dataframe = Drop AUX_JAC_COHORT
DROP TABLE IF EXISTS DEBIT.AUX_JAC_COHORT 
;

--$Dataframe = Create AUX_JAC_COHORT
WITH    Cohort AS ( 
        SELECT  *
        FROM    DEBIT.AUX_COHORT
        WHERE   1=1
)
   ,    Patients AS (
        SELECT      Cohort.*
                ,   PatientLink.lnkpid              AS LNKPID         
        FROM        Cohort                          AS Cohort
        LEFT JOIN   WAREHOUSE.JAC.PATIENT_BASIC   PatientLink   ON (PatientLink.HOSPITAL_NO = Cohort.PATIENT_NO)
        )
SELECT    * 
INTO     DEBIT.AUX_JAC_COHORT
FROM     Patients
;

