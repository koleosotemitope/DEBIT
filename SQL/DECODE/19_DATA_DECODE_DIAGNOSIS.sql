-- $Database = Research
use big_projects;

-- $Dataframe = Drop DiagnosisDecode
DROP TABLE IF EXISTS DEBIT.DIAGNOSIS_DECODE;

-- $Dataframe = Create DiagnosisDecode
WITH    LocalDiagnoses AS (
            SELECT DISTINCT DIAGNOSIS_CODE
            FROM   DEBIT.DIAGNOSES
        )

    ,   DiagnosesDescriptions AS (
            SELECT *
            FROM   OPENQUERY(LIVE_EPR, '
                SELECT DISTINCT DIAGNOSIS_CODE
                              , DESCRIPTION
                FROM   CM_DIAGNOSIS
                WHERE CODING_METHOD =''10''
            ')
        )

    ,   Combined AS (
            SELECT      LocalDiagnoses.DIAGNOSIS_CODE
                    ,   DiagnosesDescriptions.DESCRIPTION
            FROM        LocalDiagnoses
            INNER JOIN  DiagnosesDescriptions ON  (DiagnosesDescriptions.DIAGNOSIS_CODE = LocalDiagnoses.DIAGNOSIS_CODE)
    )
SELECT * 
INTO  DEBIT.DIAGNOSIS_DECODE
FROM  Combined;




