--$Database = Research
--$Dataframe = Set Database big_projects
USE big_projects;

--$Dataframe = Drop ED_TREATMENTS
DROP TABLE IF EXISTS DEBIT.ED_TREATMENTS
;

--$Dataframe = Create ED_TREATMENTS
WITH Treatments AS (
    SELECT  *
    FROM    OPENQUERY(LIVE_EPR, '
        WITH Base AS (
            SELECT      EDVisits.PATIENT_ID
                    ,   EDVisits.ED_VISIT_ID
                    ,   EDVisits.SPELL_ID
                    ,   ECDS.*
            FROM        DEBIT_AUX_ED_VISITS EDVisits
            INNER JOIN  CM_ECDS_DATA_TAB ECDS
                        ON (ECDS.EC_ATTENDANCE_NUMBER = EDVisits.ED_ID)
        )

        SELECT      PATIENT_ID
                ,   ED_VISIT_ID
                ,   SPELL_ID
                ,   Treatments.TRT_SEQ AS TREATMENT_SEQ
                ,   Treatments.TRT_CODE AS TREATMENT_CODE
                ,   DecTrt.ECDS_DESCRIPTION AS TREATMENT_DESCRIPTION
        FROM        Base
        UNPIVOT INCLUDE NULLS
            (TRT_CODE FOR TRT_SEQ IN
                ( EC_TREATMENT#1 AS 1
                , EC_TREATMENT#2 AS 2
                , EC_TREATMENT#3 AS 3
                , EC_TREATMENT#4 AS 4
                , EC_TREATMENT#5 AS 5
                , EC_TREATMENT#6 AS 6
                , EC_TREATMENT#7 AS 7
                , EC_TREATMENT#8 AS 8
                , EC_TREATMENT#9 AS 9
                , EC_TREATMENT#10 AS 10
                , EC_TREATMENT#11 AS 11
                , EC_TREATMENT#12 AS 12
                , EC_TREATMENT#13 AS 13
                , EC_TREATMENT#14 AS 14
                , EC_TREATMENT#15 AS 15
                , EC_TREATMENT#16 AS 16
                , EC_TREATMENT#17 AS 17
                , EC_TREATMENT#18 AS 18
                , EC_TREATMENT#19 AS 19
                , EC_TREATMENT#20 AS 20
                )
            ) Treatments
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecTrt
                    ON (DecTrt.DOMAIN = ''AE_TREATMENT''
                    AND DecTrt.ECDS_CODE = Treatments.TRT_CODE)
        WHERE       Treatments.TRT_CODE IS NOT NULL
    ')
)
SELECT  *
INTO    DEBIT.ED_TREATMENTS
FROM    Treatments
;

