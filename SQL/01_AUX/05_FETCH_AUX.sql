--$Database  = RESEARCH
--$Dataframe = Drop AUX_COHORT (Research)
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_COHORT;

--$Dataframe = Fetch AUX_COHORT (Research)
SELECT  *
INTO    big_projects.DEBIT.AUX_COHORT
FROM    [LIVE_EPR]..[RDS].[DEBIT_AUX_COHORT]
;

--$Dataframe = Drop AUX_VISITS (Research)
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_VISITS;

--$Dataframe = Fetch AUX_VISITS (Research)
SELECT  *
INTO    big_projects.DEBIT.AUX_VISITS
FROM    [LIVE_EPR]..[RDS].[DEBIT_AUX_VISITS]
;

