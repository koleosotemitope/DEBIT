--$Database  = LIVE_EPR
--$DataFrame = Drop AUX_COHORT
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_COHORT'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$DataFrame = Create AUX_COHORT
CREATE TABLE DEBIT_AUX_COHORT AS

WITH    DistinctPatients AS (
        SELECT DISTINCT Visits.PATIENT_HASH     AS PATIENT_HASH
                    ,   Visits.NHS_NUMBER       AS NHS_NUMBER
                    ,   Patients.PATIENT_NO     AS PATIENT_NO

        FROM        DEBIT_AUX_VISITS    Visits
        INNER JOIN  RESEARCH_PATIENTS   Patients    ON (Patients.NHS_NUMBER = Visits.NHS_NUMBER
                                                    AND Patients.MAIN_FLAG  = 'Y') -- obtain main record for the NHS Number
    )

    ,   Patients AS (
        SELECT DISTINCT DistinctPatients.PATIENT_HASH   AS PATIENT_HASH
                    ,   DistinctPatients.NHS_NUMBER     AS NHS_NUMBER
                    ,   DistinctPatients.PATIENT_NO     AS PATIENT_NO
                    ,   Patients.DATE_OF_BIRTH          AS DATE_OF_BIRTH
                    ,   Patients.DATE_OF_DEATH          AS DATE_OF_DEATH
                    ,   Patients.POSTCODE               AS POSTCODE
                    ,   Patients.SEX                    AS SEX
                    ,   Patients.ETHNIC_GROUP           AS ETHNIC_GROUP

        FROM        DistinctPatients    DistinctPatients
        LEFT JOIN   PATIENT             Patients            ON (Patients.PATIENT_NO = DistinctPatients.PATIENT_NO)
    )

SELECT  ROW_NUMBER()
          OVER(ORDER BY Patients.PATIENT_HASH)  AS PATIENT_ID
    ,   Patients.PATIENT_HASH                   AS PATIENT_HASH
    ,   Patients.NHS_NUMBER                     AS NHS_NUMBER
    ,   Patients.PATIENT_NO                     AS PATIENT_NO
    ,   Patients.DATE_OF_BIRTH                  AS DATE_OF_BIRTH
    ,   Patients.DATE_OF_DEATH                  AS DATE_OF_DEATH
    ,   Patients.POSTCODE                       AS POSTCODE
    ,   Patients.SEX                            AS SEX
    ,   Patients.ETHNIC_GROUP                   AS ETHNIC_GROUP

FROM    Patients
;

