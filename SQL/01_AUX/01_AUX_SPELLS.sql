-- $Database = LIVE_EPR

--$Dataframe = Drop DEBIT_AUX_SPELLS
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_SPELLS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$Dataframe = Create DEBIT_AUX_SPELLS
CREATE TABLE DEBIT_AUX_SPELLS AS 

WITH Spells AS (
        SELECT      PATIENT_HASH
                ,   SPELL_HASH
                ,   NHS_NUMBER
                ,   PATIENT_NO
                ,   ADMISSION_NO
                ,   ENCOUNTER_NO
                ,   LOCAL_ENCOUNTER_NO
                ,   CAMIS_SPELL_NO
                ,   CASEMIX_SPELL_NO
                ,   ADMISSION_DATE
                ,   DISCHARGE_DATE
                ,   ORGANISATION_CODE
                ,   ADMISSION_METHOD_CODE
                ,   ADMISSION_METHOD
                ,   ADMISSION_SOURCE_CODE
                ,   ADMISSION_SOURCE
                ,   DISCHARGE_DESTINATION_CODE
                ,   DISCHARGE_DESTINATION
                ,   ADMISSION_TYPE
                ,   AGE_AT_ADMISSION
                ,   DATE_OF_DEATH
                ,   LENGTH_OF_STAY

        FROM    DEBIT_PRE_SPELLS
        WHERE   1=1
            AND RESEARCH_STATUS = 'Y'
            
    )

SELECT   CAST(ROW_NUMBER() OVER 
         (ORDER BY Spells.ADMISSION_DATE ASC) AS INTEGER)        AS SPELL_ID
       , Spells.*
FROM     Spells;