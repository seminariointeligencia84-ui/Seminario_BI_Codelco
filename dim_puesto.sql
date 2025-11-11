-- Table: dw.dim_puesto

-- DROP TABLE IF EXISTS dw.dim_puesto;

CREATE TABLE IF NOT EXISTS dw.dim_puesto
(
    sk_puesto bigint NOT NULL GENERATED ALWAYS AS IDENTITY ( INCREMENT 1 START 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1 ),
    fecha_solicitud date,
    puesto_solicitado text COLLATE pg_catalog."default",
    contrato_tipo text COLLATE pg_catalog."default",
    gerencia text COLLATE pg_catalog."default",
    solicitudes integer,
    id_solicitud_p text COLLATE pg_catalog."default",
    CONSTRAINT dim_puesto_pkey PRIMARY KEY (sk_puesto)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.dim_puesto
    OWNER to postgres;

COMMENT ON TABLE dw.dim_puesto
    IS 'Dimensión de puesto.';
-- Index: dim_puesto_fecha_solicitud_idx

-- DROP INDEX IF EXISTS dw.dim_puesto_fecha_solicitud_idx;

CREATE INDEX IF NOT EXISTS dim_puesto_fecha_solicitud_idx
    ON dw.dim_puesto USING btree
    (fecha_solicitud ASC NULLS LAST)
    TABLESPACE pg_default;