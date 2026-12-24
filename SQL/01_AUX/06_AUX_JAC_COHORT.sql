--$Database  = Research
USE big_projects
;

--$Dataframe = Drop AUX_JAC_COHORT
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_JAC_COHORT
;

--$Dataframe = Create AUX_JAC_COHORT
WITH    Cohort AS (
        SELECT  *
        FROM    big_projects.DEBIT.AUX_COHORT
        WHERE   1=1

    )

    ,   Patients AS (
        SELECT      Cohort.PATIENT_ID        AS PATIENT_ID
                ,   Cohort.NHS_NUMBER
                ,   Cohort.PATIENT_HASH
                ,   Cohort.PATIENT_NO
                ,   PatientLink.lnkpid       AS LNKPID

        FROM            Cohort                             Cohort
        LEFT JOIN       WAREHOUSE.JAC.PATIENT_BASIC        PatientLink   ON (PatientLink.HOSPITAL_NO = Cohort.PATIENT_NO)

        )

SELECT    *
INTO     big_projects.DEBIT.AUX_JAC_COHORT
FROM     Patients
;
