--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop Wards
DROP TABLE IF EXISTS DEBIT.WARD_MOVEMENTS
;
--$Dataframe = Create Wards
WITH    Movements AS (
        SELECT  PATIENT_ID
            ,   SPELL_ID
            ,   SEQUENCE
            ,   WARD_CODE
            ,   WARD_BAY
            ,   START_DATE
            ,   END_DATE
            ,   HDU_OR_ICU
        FROM    DEBIT.AUX_WARDS
    )
SELECT      *
INTO DEBIT.WARD_MOVEMENTS
FROM        Movements
ORDER BY    Movements.PATIENT_ID                          
       ,    Movements.SPELL_ID
       ,    Movements.SEQUENCE       


