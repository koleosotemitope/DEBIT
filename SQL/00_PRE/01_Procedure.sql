-- $Database = LIVE_EPR
-- $Dataframe = Drop DEBIT_PROCEDURES
DEFINE GlobalStartDate  = '01-JUN-2011' -- Inclusive
DEFINE GlobalEndDate    = '30-JUN-2026' -- Inclusive (End of Day)
DEFINE MinimumAge               = "18"
DEFINE ProjectID                = "DEBIT"

ALTER SESSION SET NLS_DATE_FORMAT = 'DD-MON-YYYY HH24:MI:SS'
/

BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_PROCEDURES'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- $Dataframe = Create DEBIT_PROCEDURES
CREATE TABLE DEBIT_PROCEDURES AS

WITH SourceProcedures AS (
            SELECT
                    Admissions.PATIENT_NO                          AS PATIENT_NO
                ,   CMPatient.ENCOUNTER_NO                         AS ENCOUNTER_NO
                ,   CMProc.PROCEDURE_CODE                          AS OPCS4_CODE
                ,   CMProc.PROCEDURE_DATE                          AS PROCEDURE_DATE
                ,   ROUND((Procedures.PROCEDURE_DATE-Patients.DATE_OF_BIRTH)/365.24,2) AS AGE_AT_SURGERY
                ,   CASE
                        WHEN CMProc.Rank = 1 THEN 'Y'
                        ELSE 'N'
                    END                                             AS PRIMARY_PROCEDURE
                ,   Patients.NHS_NUMBER                             AS NHS_NUMBER
            FROM            PATIENT                         Patients           
            INNER JOIN      PATIENT_INTERVENTION            Interventions       ON (Interventions.PATIENT_NO        = Patients.PATIENT_NO)
            INNER JOIN      INTERVENTION_PROCEDURE          Procedures          ON (Procedures.INTERVENTION_ID      = Interventions.INTERVENTION_ID
                                                                                AND Procedures.CLINIC_CODE          = 'SUR')
            INNER JOIN      SUR_INTERVENTION_PROCEDURE      Surgeries           ON (Surgeries.PROCEDURE_ID          = Procedures.PROCEDURE_ID)
            LEFT JOIN       PATIENT_ADT                     Admissions          ON (Admissions.ADMISSION_NO         = Interventions.ADMISSION_NO)
            INNER JOIN      CM_PATIENT_ENCOUNTER            CMPatient           ON CMPatient.PATIENT_NO      = Admissions.PATIENT_NO
            INNER JOIN      CM_ENCOUNTER_PROCEDURE          CMProc              ON (CMProc.ENCOUNTER_NO      = CMPatient.ENCOUNTER_NO) 
                                                                                AND (Admissions.ADT_SEQUENCE         = Interventions.ADT_SEQUENCE)
            -- Decodes Tables
            LEFT JOIN       REFERRAL_SOURCE                 SourceList          ON (SourceList.SOURCE_CODE          = Admissions.SOURCE_OF_REFERRAL)
            LEFT JOIN       PROCEDURE_OPCS4_HEADER          Operations          ON (Procedures.PROCEDURE_ID         = Operations.PROCEDURE_ID)
            LEFT JOIN       OPCS4_PACKAGE_DETAIL            OPCS4PDET           ON (OPCS4PDET.OPCS_PACKAGE_ID       = Operations.OPCS_PACKAGE_ID)
            LEFT JOIN       OPCS4_DETAIL                    OPCS4DET            ON (OPCS4DET.CODE                   = OPCS4PDET.CODE)
            WHERE UPPER(CMProc.PROCEDURE_CODE) IN (
              -- REVISION PROCEDURES
                            'W41.4', -- REV ONE COMPONENT TOTAL PROS REPLACE KNEE JOINT NOT CEMENT
                            'W42.3', -- REVISION OF TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NEC
                            'W38.4', -- REV ONE COMPONENT TOTAL PROS REPLACE HIP JOINT NOT USING CEM
                            'W38.3', -- REVISION OF TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NOT USING CEMENT
                            'W37.3', -- REVISION OF TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT USING CEMENT
                            'W41.3', -- REVISION OF TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NOT USING CEMENT
                            'W39.3', -- REVISION OF TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NEC
                            'W40.3', -- REVISION OF TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT USING CEMENT
                            'W46.3', -- Revision of prosthetic replacement of head of femur using cement
                            'W48.3', -- Revision of prosthetic replacement of head of femur NEC
                            
                            -- PRIMARY REPLACEMENT PROCEDURES
                            'W39.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NEC
                            'W42.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NEC
                            'W40.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT USING CEMENT
                            'W38.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NOT USING CEMENT
                            'W41.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NOT USING CEMENT
                            'W37.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT USING CEMENT
                            'W48.1', -- Primary prosthetic replacement of head of femur NEC
                            'W46.1', -- Primary prosthetic replacement of head of femur using cement
                            
                            -- CONVERSION PROCEDURES
                            'W46.0', -- Conversion from previous cemented prosthetic replacement of head of femur
                            'W46.2', -- Conversion to prosthetic replacement of head of femur using cement
                            'W48.0', -- Conversion from previous prosthetic replacement of head of femur NEC
                            'W48.2', -- Conversion to prosthetic replacement of head of femur NEC
                            
                            -- OTHER / ATTENTION / UNSPECIFIED PROCEDURES
                            'W39.9', -- OTHER TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT UNSPECIFIED
                            'W39.4', -- ATTENTION TO TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NEC
                            'W42.4', -- ATTENTION TO TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NEC
                            'W42.6', -- ARTHROLYSIS OF TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT
                            'W37.8', -- OTHER SPECIFIED TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT USING CEMENT
                            'W46.8', -- Other specified prosthetic replacement of head of femur using cement
                            'W48.4', -- Attention to prosthetic replacement of head of femur NEC
                            'W48.9', -- Unspecified other prosthetic replacement of head of femur
                            'W48.5', -- Closed reduction of dislocated prosthetic replacement of head of femur
                            'W46.9', -- Unspecified prosthetic replacement of head of femur using cement
                            'W48.8'  -- Other specified other prosthetic replacement of head of femur
        )
            AND 
            CMProc.PROCEDURE_DATE     >= TO_DATE('&GlobalStartDate')
            AND CMProc.PROCEDURE_DATE   <  TO_DATE('&GlobalEndDate') + 1
            AND ROUND((Procedures.PROCEDURE_DATE-Patients.DATE_OF_BIRTH)/365.24,2) >= &MinimumAge
)
,  RankedProcedures AS (
SELECT  SourceProcedures.*
        ,ROW_NUMBER() OVER (
                    PARTITION BY
                            SourceProcedures.PATIENT_NO
                        ,   SourceProcedures.ENCOUNTER_NO
                        ,   SourceProcedures.OPCS4_CODE
                        ,   SourceProcedures.PROCEDURE_DATE
                    ORDER BY
                            SourceProcedures.PATIENT_NO
                        ,   SourceProcedures.OPCS4_CODE
                    )   AS MATCH_RANK
        FROM        SourceProcedures
    )
SELECT RankedProcedures.*
FROM   RankedProcedures
WHERE  RankedProcedures.MATCH_RANK = 1
   ;

SELECT *
FROM DEBIT_PROCEDURES
WHERE RANK = 1;