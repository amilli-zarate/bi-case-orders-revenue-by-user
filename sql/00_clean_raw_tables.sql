-- Standardize the raw tables imported from the Excel workbook.
-- Run after loading data/raw/case_bi_source.xlsx into schema bi_case_raw.

ALTER TABLE bi_case_raw.registros_unicos RENAME COLUMN unnamed_0 TO id_socio;
ALTER TABLE bi_case_raw.registros_unicos RENAME COLUMN unnamed_1 TO origen;
ALTER TABLE bi_case_raw.registros_unicos RENAME COLUMN unnamed_2 TO estado;
ALTER TABLE bi_case_raw.registros_unicos DROP COLUMN unnamed_3;

ALTER TABLE bi_case_raw.registros_unicos
    ALTER COLUMN id_socio TYPE CHAR(7)
    USING
        CASE
            WHEN id_socio ~ '[ a-zA-Z]+' THEN NULL
            WHEN char_length(trim(id_socio)) != 7 THEN NULL
            ELSE trim(id_socio)::integer
        END;

DELETE FROM bi_case_raw.registros_unicos
WHERE id_socio IS NULL;

ALTER TABLE bi_case_raw.registros_unicos
    ADD PRIMARY KEY (id_socio);

ALTER TABLE bi_case_raw.pedidos_unicos
    ALTER COLUMN id_socio TYPE CHAR(7);
