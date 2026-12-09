
-- $Database = LIVE_EPR
DEFINE GlobalStartDate          = "01-JAN-2018"
DEFINE GlobalEndDate            = "31-DEC-2025"
-- $Dataframe = Drop DEBIT_PRE_AUX_COHORT_RES
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_PRE_AUX_COHORT_RES'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
CREATE TABLE DEBIT_PRE_AUX_COHORT_RES AS

WITH Respiratory_Disease AS (

SELECT  DISTINCT    Patients.PATIENT_NO
                 ,  DIAGNOSES.DIAGNOSIS_CODE
        FROM        CM_ENCOUNTER_DIAGNOSIS      Diagnoses
        INNER JOIN  CM_PATIENT_ENCOUNTER        Encounters  ON (Encounters.ENCOUNTER_NO = Diagnoses.ENCOUNTER_NO)
        INNER JOIN  CM_DIAGNOSIS                Diaglist    ON (DiagList.CODING_METHOD  = Diagnoses.CODING_METHOD
                                                            AND DiagList.DIAGNOSIS_CODE = Diagnoses.DIAGNOSIS_CODE)
        INNER JOIN  Patient                     Patients    ON (Patients.PATIENT_NO     = Encounters.PATIENT_NO)
        WHERE   1=1
             AND DIAGNOSES.DIAGNOSIS_CODE IN (-- SELECT ICD10_CODE FROM DEBIT_RES_ICD
                   'J00X','J01X','J010','J011','J012','J013','J014','J018','J019','J02X','J020','J028','J029','J03X','J030','J038','J039','J04X','J040','J041','J042','J05X','J050','J051','J06X','J060','J068','J069',
                   'J09X','J20X','J200','J201','J202','J203','J204','J205','J206','J207','J208','J209','J21X','J210','J211','J218','J219','J22X','J10X','J100','J101','J108','J11X','J110','J111','J118','J12X',
                   'J120','J121','J122','J123','J128','J129','J13X','J14X','J15X','J150','J151','J152','J153','J154','J155','J156','J157','J158','J159','J16X','J160','J168','J17X','J170','J171','J172','J173','J178',
                   'J18X','J180','J181','J182','J188','J189','J39X','J40X','J41X'
                       )
             AND DIAGNOSES.CODING_METHOD = '10'
             AND Encounters.ADMIT_DATE >= TO_DATE('&GlobalStartDate')
             AND Encounters.ADMIT_DATE <  TO_DATE('&GlobalEndDate') + 1
    )
SELECT *
FROM Respiratory_Disease;