--$Database = Research
--$Dataframe = Set Database big_projects
USE big_projects;

--$Dataframe = Drop ED_ATTENDANCES
DROP TABLE IF EXISTS DEBIT.ED_ATTENDANCES
;

--$Dataframe = Create ED_ATTENDANCES
WITH EDVisits AS (
    SELECT  *
    FROM    OPENQUERY(LIVE_EPR, '
        SELECT      EDVisits.PATIENT_ID
                ,   EDVisits.ED_VISIT_ID
                ,   EDVisits.SPELL_ID
                ,   CASE
                      WHEN EDVisits.SPELL_ID IS NULL THEN ''N''
                      ELSE ''Y''
                    END AS DEBIT_SPELL_LINKED_FLAG
                ,   EDVisits.ED_ARRIVAL_DATETIME
                ,   EDVisits.ED_LEFT_DATETIME
                ,   DecChief.ECDS_DESCRIPTION AS REASON_FOR_ATTENDANCE
                ,   DecArrival.ECDS_DESCRIPTION AS ARRIVAL_MODE
                ,   DecAttSrc.ECDS_DESCRIPTION AS ATTENDANCE_SOURCE
                ,   DecAcuity.ECDS_DESCRIPTION AS ACUITY
                ,   TO_DATE(
                        ECDS.EC_INITIALASSESSMENTDATE || LPAD(ECDS.EC_INITIALASSESSMENTTIME, 6, ''0'')
                        DEFAULT NULL ON CONVERSION ERROR
                    ,   ''YYYYMMDDHH24MISS''
                    ) AS INITIAL_ASSESSMENT_TS
                ,   TO_DATE(
                        ECDS.EC_DATESEENFORTREATMENT || LPAD(ECDS.EC_TIMESEENFORTREATMENT, 6, ''0'')
                        DEFAULT NULL ON CONVERSION ERROR
                    ,   ''YYYYMMDDHH24MISS''
                    ) AS SEEN_FOR_TREATMENT_TS
                ,   ECDS.EC_CLINICALLYREADYTOPROCEED AS CLINICALLY_READY_TO_PROCEED_TS
                ,   TO_DATE(
                        ECDS.EC_DECISIONTOADMIT_DATE || LPAD(ECDS.EC_DECISIONTOADMIT_TIME, 6, ''0'')
                        DEFAULT NULL ON CONVERSION ERROR
                    ,   ''YYYYMMDDHH24MISS''
                    ) AS DECISION_TO_ADMIT_TS
                ,   ECDS.EC_DTASPECIALTY AS DTA_SPECIALTY
                ,   TO_DATE(
                        ECDS.EC_CONCLUSIONDATE || LPAD(ECDS.EC_CONCLUSIONTIME, 6, ''0'')
                        DEFAULT NULL ON CONVERSION ERROR
                    ,   ''YYYYMMDDHH24MISS''
                    ) AS CONCLUSION_TS
                ,   TO_DATE(
                        ECDS.EC_DEPARTUREDATE || LPAD(ECDS.EC_DEPARTURETIME, 6, ''0'')
                        DEFAULT NULL ON CONVERSION ERROR
                    ,   ''YYYYMMDDHH24MISS''
                    ) AS DEPARTURE_TS
                ,   ECDS.DEPARTMENT_TYPE                    AS DEPARTMENT_TYPE_CODE
                ,   DecDept.ECDS_DESCRIPTION                AS DEPARTMENT_TYPE
                ,   ECDS.EC_ATTENDANCE_CATEGORY             AS ATTENDANCE_CATEGORY_CODE
                ,   DecAttCat.ECDS_DESCRIPTION              AS ATTENDANCE_CATEGORY
                ,   ECDS.EC_DISCHARGESTATUS                 AS DISCHARGE_STATUS_CODE
                ,   DecDisStat.ECDS_DESCRIPTION             AS DISCHARGE_STATUS
                ,   ECDS.EC_DISCHARGEDESTINATION            AS DISCHARGE_DESTINATION_CODE
                ,   DecDisDest.ECDS_DESCRIPTION             AS DISCHARGE_DESTINATION
                ,   ECDS.EC_DESTINATIONORGCODE              AS DESTINATION_ORGCODE
                ,   ECDS.EC_DISCHARGEFOLLOWUP               AS DISCHARGE_FOLLOWUP_CODE
                ,   DecDisFU.ECDS_DESCRIPTION               AS  DISCHARGE_FOLLOW_UP
                ,   ECDS.EC_DISCHARGEINFORMATIONGIVEN       AS DISCHARGE_INFO_GIVEN_CODE
                ,   DecDisInfo.ECDS_DESCRIPTION             AS DISCHARGE_INFORMATION_GIVEN
                ,
        FROM        DEBIT_AUX_ED_VISITS EDVisits
        LEFT JOIN   CM_ECDS_DATA_TAB ECDS
                    ON (ECDS.EC_ATTENDANCE_NUMBER = EDVisits.ED_ID)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecChief
                    ON (DecChief.DOMAIN = ''AE_CHIEF_COMPLAINT''
                    AND DecChief.ECDS_CODE = ECDS.EC_CHIEFCOMPLAINT)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecArrival
                    ON (DecArrival.DOMAIN = ''AE_ARRIVAL_MODE''
                    AND DecArrival.ECDS_CODE = ECDS.EC_ARRIVAL_MODE)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecAttSrc
                    ON (DecAttSrc.DOMAIN = ''AE_ATTENDANCE_SOURCE''
                    AND DecAttSrc.ECDS_CODE = ECDS.EC_ATTENDANCE_SOURCE)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecAcuity
                    ON (DecAcuity.DOMAIN = ''AE_ACUITY''
                    AND DecAcuity.ECDS_CODE = ECDS.EC_ACUITY)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecDept
                    ON (DecDept.DOMAIN = ''AE_DEPARTMENT_TYPE''
                    AND DecDept.ECDS_CODE = ECDS.DEPARTMENT_TYPE)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecAttCat
                    ON (DecAttCat.DOMAIN = ''AE_ATTENDANCE_CATEGORY''
                    AND DecAttCat.ECDS_CODE = ECDS.EC_ATTENDANCE_CATEGORY)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecDisStat
                    ON (DecDisStat.DOMAIN = ''AE_DISCHARGE_STATUS''
                    AND DecDisStat.ECDS_CODE = ECDS.EC_DISCHARGESTATUS)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecDisDest
                    ON (DecDisDest.DOMAIN = ''AE_DISCHARGE_DESTINATION''
                    AND DecDisDest.ECDS_CODE = ECDS.EC_DISCHARGEDESTINATION)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecDisFU
                    ON (DecDisFU.DOMAIN = ''AE_DISCHARGE_FOLLOWUP''
                    AND DecDisFU.ECDS_CODE = ECDS.EC_DISCHARGEFOLLOWUP)
        LEFT JOIN   CM_ECDS_EMISV33_TAB DecDisInfo
                    ON (DecDisInfo.DOMAIN = ''AE_DISCHARGE_INFORMATION''
                    AND DecDisInfo.ECDS_CODE = ECDS.EC_DISCHARGEINFORMATIONGIVEN)
    ')
)
SELECT  *
INTO    DEBIT.ED_ATTENDANCES
FROM    EDVisits
;

