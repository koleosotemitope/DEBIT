--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop DRUGS_DECODE
DROP TABLE IF EXISTS DEBIT.DRUGS_DECODE
;

--$Dataframe = Create DRUGS_DECODE
WITH    Admins AS (
        SELECT  DISTINCT DRUG_ID
        FROM    DEBIT.MED_ADMINS
        UNION
        SELECT  DISTINCT DRUG_ID
        FROM    DEBIT.MED_ORDERS
    )

,   DrugDecode AS (
    SELECT DISTINCT Admins.DRUG_ID  AS DRUG_ID
                ,   Drugs.DrugName  AS DRUG_NAME

    FROM          Admins
    INNER JOIN    WAREHOUSE.JAC.DRUG Drugs   ON (Drugs.DrugId  = Admins.DRUG_ID)
)

SELECT  * 
INTO    DEBIT.DRUGS_DECODE
FROM    DrugDecode
;


