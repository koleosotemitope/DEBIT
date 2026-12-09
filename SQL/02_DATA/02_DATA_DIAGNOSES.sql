--$Database = Research
--$Dataframe = Set Database big_projects
USE big_projects;

--$Dataframe = Drop DIAGNOSES
DROP TABLE IF EXISTS DEBIT.DIAGNOSES
;
--$Dataframe = Create DIAGNOSES
SELECT  *
INTO    DEBIT.DIAGNOSES
FROM    OPENQUERY(LIVE_EPR, '
        SELECT DISTINCT
               Cohort.PATIENT_ID                     AS PATIENT_ID
            ,  AuxSpells.SPELL_ID                    AS SPELL_ID
            ,  Diagnoses.DIAGNOSIS_CODE              AS DIAGNOSIS_CODE
            ,  CASE
                   WHEN Diagnoses.RANK = 1 THEN ''Y''
                   ELSE ''N''
               END                                   AS PRIMARY_DIAGNOSIS
            ,  ResCodes.DIAGNOSIS_CODE               AS RES_DIAGNOSIS_CODE
            ,  LDCodes.DIAGNOSIS_CODE                AS LD_DIAGNOSIS_CODE
        FROM        DEBIT_AUX_SPELLS AuxSpells
        INNER JOIN  DEBIT_AUX_COHORT Cohort      ON (Cohort.PATIENT_HASH = AuxSpells.PATIENT_HASH)
        INNER JOIN  CM_ENCOUNTER_DIAGNOSIS Diagnoses ON (Diagnoses.ENCOUNTER_NO = AuxSpells.CASEMIX_SPELL_NO)
        LEFT JOIN   CM_PATIENT_ENCOUNTER CMEncounter ON (CMEncounter.ENCOUNTER_NO = Diagnoses.ENCOUNTER_NO)
        LEFT JOIN   (SELECT  PATIENT_NO
                            ,LISTAGG(DIAGNOSIS_CODE, '', '') WITHIN GROUP (ORDER BY DIAGNOSIS_CODE) AS DIAGNOSIS_CODE
                    FROM     DEBIT_PRE_AUX_COHORT_RES
                    GROUP BY PATIENT_NO) ResCodes   ON (ResCodes.PATIENT_NO = Cohort.PATIENT_NO)
        LEFT JOIN   (SELECT PATIENT_NO
                            ,LISTAGG(DIAGNOSIS_CODE, '', '') WITHIN GROUP (ORDER BY DIAGNOSIS_CODE) AS DIAGNOSIS_CODE
                      FROM   DEBIT_PRE_AUX_COHORT_LD
                      GROUP BY PATIENT_NO) LDCodes     ON (LDCodes.PATIENT_NO = Cohort.PATIENT_NO)
        WHERE Diagnoses.CODING_METHOD = ''10''             
')
;


