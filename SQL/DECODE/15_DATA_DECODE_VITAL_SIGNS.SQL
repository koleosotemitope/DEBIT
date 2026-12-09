--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop VITALS_DECODE
DROP TABLE IF EXISTS DEBIT.VITALS_DECODE
;

--$Dataframe = Create VITALS_DECODE
WITH    Vitals AS (
        SELECT  DISTINCT PARAMETER_ID
        FROM    DEBIT.VITALS
    )

, VitalsDecode AS (

    SELECT    Vitals.PARAMETER_ID
            , Param.ParameterName       AS PARAMETER_NAME
            , Units.UnitName            AS UNIT

    FROM            Vitals                                                  Vitals
    INNER JOIN      [METAVISION].[Southampton_Archive].[dbo].[parameters]   Param   ON (Param.ParameterId   = Vitals.Parameter_Id)
    INNER JOIN      [METAVISION].[Southampton_Archive].[dbo].[units]        Units   ON (Units.UnitID        = Param.UnitID)
)

SELECT  * 
INTO    DEBIT.VITALS_DECODE
FROM    VitalsDecode
;





