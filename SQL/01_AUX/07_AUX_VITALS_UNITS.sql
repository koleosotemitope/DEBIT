--$Database  = Research
use big_projects
;

--$Dataframe = Drop AUX_VITALS_UNITS
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_VITALS_UNITS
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

INTO big_projects.DEBIT.AUX_VITALS_UNITS

FROM        [METAVISION].[Southampton_archive].[dbo].[Parameters]      Params
LEFT JOIN   [METAVISION].[Southampton_archive].[dbo].[Units]           Units       ON (Units.UnitID = Params.UnitID)
;
