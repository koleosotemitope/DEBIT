--$Database  = Research
--$Dataframe = Set Database big_projects
use big_projects
;

--$Dataframe = Drop AUX_VITALS_UNITS
DROP TABLE IF EXISTS DEBIT.AUX_VITALS_UNITS
;

--$Dataframe = Create AUX_VITALS_UNITS
SELECT  Params.ParameterId      AS PARAMETER_ID
    ,   Units.UnitName          AS UNIT_NAME
    ,   CASE
          WHEN Units.Addition IS NULL
          THEN 0
          ELSE Units.Addition   
        END                     AS ADDITION
    ,   CASE
          WHEN Units.Multiplier IS NULL
          THEN 1
          ELSE Units.Multiplier
        END                     AS MULTIPLIER
INTO DEBIT.AUX_VITALS_UNITS
FROM        [METAVISION].[Southampton_Prod].[dbo].[Parameters]      Params
LEFT JOIN   [METAVISION].[Southampton_Prod].[dbo].[Units]           Units       ON (Units.UnitID            = Params.UnitID)
;

