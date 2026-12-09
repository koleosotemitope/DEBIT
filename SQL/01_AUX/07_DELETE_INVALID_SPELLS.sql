--$Database  = LIVE_EPR
--$Dataframe = Delete Invalid_Spells
DELETE FROM DEBIT_AUX_SPELLS
WHERE   1=1
    AND SPELL_ID 
        NOT IN ( -- Join CaMIS wards from SGH and PAH only to give valid spells with at least one matching ward, and remove those that are not found
            SELECT DISTINCT SPELL_ID
            FROM        DEBIT_AUX_WARD_MOVEMENTS    WardMovements
            INNER JOIN  CAMIS_CRI_CRI_WARDS         CamisWards      ON (TRIM(CamisWards.CODE) = WardMovements.WARD_CODE
                                                                    AND TRIM(CamisWards.HOSPITAL) IN ('SGH','PAH'))
    )
;

--$Dataframe = Delete Invalid_Patients
DELETE FROM DEBIT_AUX_COHORT
WHERE   1=1
    AND NHS_NUMBER NOT IN (SELECT DISTINCT NHS_NUMBER FROM DEBIT_AUX_SPELLS)
;

--$Dataframe = Delete Invalid_Ward_Moves
DELETE FROM DEBIT_AUX_WARD_MOVEMENTS
WHERE 1=1
    AND SPELL_ID NOT IN (SELECT SPELL_ID FROM DEBIT_AUX_SPELLS)
;


