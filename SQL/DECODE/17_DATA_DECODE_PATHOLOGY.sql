-- $Database = Research
use big_projects;

-- $Dataframe = Drop DEBIT_PATHOLOGY_DECODE
DROP TABLE IF EXISTS DEBIT.PATHOLOGY_DECODE;

-- $Dataframe = Create DEBIT_PATHOLOGY_DECODE
WITH    LocalPathology AS (
            SELECT DISTINCT REQUEST_TYPE
                          , TEST_CODE
            FROM   DEBIT.PATHOLOGY
        )

    ,   EPRPathology AS (
            SELECT *
            FROM   OPENQUERY(LIVE_EPR, '
                SELECT  UHS.TEST_CODE
                    ,   UHS.REQUEST_TYPE
                    ,   UHS.TEST_NAME
                    ,   UHS.UNITS
                    ,   RDS.RESULT_CLASS
                    ,   RDS.LOINC_CODE          AS LOINC_CODE
                    ,   RDS.UCUM_UNIT_CODE      AS UCUM_UNITS
                    ,   RDS.RESEARCH_NAME       AS RDS_RESEARCH_NAME
                    ,   RDS.FULL_NAME           AS RDS_FULL_NAME

                FROM        ERR_PATH_TEST       UHS
                LEFT JOIN   RESEARCH_TEST_LIST  RDS ON (RDS.SYSTEM_ID       = UHS.SYSTEM_ID
                                                    AND RDS.REQUEST_TYPE    = UHS.REQUEST_TYPE
                                                    AND RDS.TEST_CODE       = UHS.TEST_CODE)
            ')
        )

    ,  Combined AS (
        SELECT      LocalPathology.REQUEST_TYPE
                ,   LocalPathology.TEST_CODE
                ,   EPRPathology.TEST_NAME
                ,   EPRPathology.UNITS
                ,   EPRPathology.RESULT_CLASS
                ,   EPRPathology.LOINC_CODE
                ,   EPRPathology.UCUM_UNITS
                ,   EPRPathology.RDS_RESEARCH_NAME
                ,   EPRPathology.RDS_FULL_NAME
        
        FROM        LocalPathology      LocalPathology
        LEFT JOIN   EPRPathology        EPRPathology    ON  (LocalPathology.TEST_CODE COLLATE Latin1_General_CS_AS     = EPRPathology.TEST_CODE COLLATE Latin1_General_CS_AS  
                                                        AND LocalPathology.REQUEST_TYPE  = EPRPathology.REQUEST_TYPE)
    )
SELECT *
INTO    DEBIT.PATHOLOGY_DECODE
FROM    Combined
;