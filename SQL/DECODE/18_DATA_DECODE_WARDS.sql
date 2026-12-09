-- $Database = Research
use big_projects;

-- $Dataframe = Drop DEBIT_WARDS_DECODE
DROP TABLE IF EXISTS DEBIT.WARDS_DECODE;

-- $Dataframe = Create DEBIT_WARDS_DECODE
WITH    LocalWardCodes AS (
            SELECT DISTINCT WARD_CODE
            FROM   DEBIT.AUX_WARDS
        )

    ,   OracleWardNames AS (
            SELECT *
            FROM   OPENQUERY(LIVE_EPR, '
                SELECT DISTINCT CODE
                             , NAME
                FROM   CAMIS_CRI_CRI_WARDS
            ')
        )
    , Combined AS (
        SELECT         REPLACE(LocalWardCodes.WARD_CODE, ' ', '_') AS WARD_CODE                 --- added _ to replace the spaces
                ,   OracleWardNames.NAME         AS WARD_NAME


        FROM        LocalWardCodes
        INNER JOIN  OracleWardNames ON  (LocalWardCodes.WARD_CODE = OracleWardNames.CODE)

    )
SELECT * 
INTO DEBIT.WARDS_DECODE
FROM Combined;


