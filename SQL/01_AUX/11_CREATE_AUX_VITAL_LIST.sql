--$Database  = RESEARCH
--$DataFrame = Drop AUX_VITAL_LIST
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_VITAL_LIST
;

--$DataFrame = Create AUX_VITAL_LIST
WITH    AllowedVitals AS (
        SELECT      VitalList.PARAMETER_ID         AS PARAMETER_ID
                ,   Parameters.ParameterName       AS ParameterName
                ,   Units.UnitId                   AS UnitId
                ,   Units.UnitName                 AS UnitName
                ,   Units.Multiplier               AS Multiplier
                ,   Units.Addition                 AS Addition
        FROM        big_projects.DEBIT.man_vitals_list VitalList
        LEFT JOIN   [METAVISION].[SOUTHAMPTON_ARCHIVE].[dbo].[Parameters]   Parameters        ON (Parameters.ParameterId = VitalList.PARAMETER_ID)
        LEFT JOIN   [METAVISION].[SOUTHAMPTON_ARCHIVE].[dbo].[Units]        Units             ON (Units.UnitId = Parameters.UnitId)
        WHERE   1=1
    )
SELECT  *
INTO    big_projects.DEBIT.AUX_VITAL_LIST
FROM    AllowedVitals
;




