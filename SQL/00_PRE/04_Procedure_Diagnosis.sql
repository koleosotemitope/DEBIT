
-- $Database = LIVE_EPR
-- $Dataframe = Drop DEBIT_PROCEDURES_DIAG
ALTER SESSION SET NLS_DATE_FORMAT = 'DD-MON-YYYY HH24:MI:SS'
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_PROCEDURES_DIAG'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
-- $Dataframe = Create DEBIT_PROCEDURES_DIAG
CREATE TABLE DEBIT_PROCEDURES_DIAG AS


With procedure_diagnosis AS (
    SELECT *
    FROM DEBIT_PROCEDURES
),
Diagnosis AS (
SELECT  DISTINCT    Patients.PATIENT_NO                       AS PATIENT_NO
                 ,  DIAGNOSES.DIAGNOSIS_CODE                   AS DIAGNOSIS_CODE    
                 ,  Encounters.ENCOUNTER_NO                     AS ENCOUNTER_NO
                 ,  Diaglist.DESCRIPTION                        AS DESCRIPTION
        FROM        CM_ENCOUNTER_DIAGNOSIS      Diagnoses
        INNER JOIN  CM_PATIENT_ENCOUNTER        Encounters  ON (Encounters.ENCOUNTER_NO = Diagnoses.ENCOUNTER_NO)
        INNER JOIN  CM_DIAGNOSIS                Diaglist    ON (DiagList.CODING_METHOD  = Diagnoses.CODING_METHOD
                                                            AND DiagList.DIAGNOSIS_CODE = Diagnoses.DIAGNOSIS_CODE)
        INNER JOIN  Patient                      Patients    ON (Patients.PATIENT_NO     = Encounters.PATIENT_NO)
        WHERE   1=1
             AND  DIAGNOSES.DIAGNOSIS_CODE IN 
                (
                 'T845', -- Infection due to internal joint prosthesis
                 'T840', -- Mechanical complication of joint prosthesis
                 'T841', -- Mechanical complication of fixation device, limb
                 'T842', -- Mechanical complication of fixation device, other bones
                 'T843', -- Mechanical complication of other bone devices
                 'T844', -- Mechanical complication of other orthopaedic devices
                 'T846', -- Infection due to internal fixation device
                 'T847', -- Infection due to other orthopaedic devices
                 'T848', -- Other orthopaedic implant complications
                 'T849', -- Unspecified orthopaedic implant complication
                 'M000', -- Staphylococcal arthritis
                 'M001', -- Pneumococcal arthritis
                 'M002', -- Streptococcal arthritis
                 'M008', -- Other specified bacterial arthritis
                 'M009', -- Pyogenic arthritis, unspecified
                 'M651', -- Infective tenosynovitis
                 'M244', -- Recurrent joint dislocation
                 'M255'  -- Joint pain
                        )
           -- OR REPLACE(DIAGNOSES.DIAGNOSIS_CODE, '.', '') LIKE 'M01%'
           -- OR REPLACE(DIAGNOSES.DIAGNOSIS_CODE, '.', '') LIKE 'M86%'
           -- OR REPLACE(DIAGNOSES.DIAGNOSIS_CODE, '.', '') LIKE 'M97%'
           -- OR REPLACE(DIAGNOSES.DIAGNOSIS_CODE, '.', '') LIKE 'M16%'
           -- OR REPLACE(DIAGNOSES.DIAGNOSIS_CODE, '.', '') LIKE 'M17%'
             AND  DIAGNOSES.CODING_METHOD = '10'  
)
,
procedure_diagnosis_filtered AS (
    SELECT procedure_diagnosis.*
         , Diagnosis.DIAGNOSIS_CODE
         , Diagnosis.DESCRIPTION
    FROM procedure_diagnosis
    INNER JOIN Diagnosis  ON (procedure_diagnosis.ENCOUNTER_NO = Diagnosis.ENCOUNTER_NO)
)

select *
from procedure_diagnosis_filtered
;

