-- $Database = LIVE_EPR

-- $Dataframe = Drop DEBIT_PRE_AUX_COHORT_LD
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_PRE_AUX_COHORT_LD'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- $Dataframe = Create DEBIT_PRE_AUX_COHORT_LD
CREATE TABLE DEBIT_PRE_AUX_COHORT_LD AS

WITH Pre_cohort_ld AS (
SELECT  DISTINCT    Patients.PATIENT_NO
                 ,  DIAGNOSES.DIAGNOSIS_CODE
        FROM        CM_ENCOUNTER_DIAGNOSIS      Diagnoses
        INNER JOIN  CM_PATIENT_ENCOUNTER        Encounters  ON (Encounters.ENCOUNTER_NO = Diagnoses.ENCOUNTER_NO)
        INNER JOIN  CM_DIAGNOSIS                Diaglist    ON (DiagList.CODING_METHOD  = Diagnoses.CODING_METHOD
                                                            AND DiagList.DIAGNOSIS_CODE = Diagnoses.DIAGNOSIS_CODE)
        INNER JOIN  Patient                     Patients    ON (Patients.PATIENT_NO     = Encounters.PATIENT_NO)
        WHERE   1=1
             AND  DIAGNOSES.DIAGNOSIS_CODE IN 
                (
                 'F70','F71X','F73X','F78X','F79X','F70X','F700','F708','F709','F710',
                 'F718','F719','F72X','F720','F728','F729','Q90X','Q871','Q935','F842'
                )
             AND  DIAGNOSES.CODING_METHOD = '10'  
)
SELECT *
FROM Pre_cohort_ld;


