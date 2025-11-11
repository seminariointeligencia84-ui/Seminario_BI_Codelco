-- Table: dw.dim_egreso

-- DROP TABLE IF EXISTS dw.dim_egreso;

CREATE TABLE IF NOT EXISTS dw.dim_egreso
(
    egreso_key bigint NOT NULL DEFAULT nextval('dw.dim_egreso_egreso_key_seq1'::regclass),
    termino_contrato date,
    motivo_egreso text COLLATE pg_catalog."default",
    clase_contrato text COLLATE pg_catalog."default",
    egresos integer,
    CONSTRAINT dim_egreso_pkey PRIMARY KEY (egreso_key)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.dim_egreso
    OWNER to postgres;
-- Index: dim_egreso_termino_contrato_idx

-- DROP INDEX IF EXISTS dw.dim_egreso_termino_contrato_idx;

CREATE INDEX IF NOT EXISTS dim_egreso_termino_contrato_idx
    ON dw.dim_egreso USING btree
    (termino_contrato ASC NULLS LAST)
    TABLESPACE pg_default;