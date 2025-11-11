-- Table: dw.dim_validacion_oferta

-- DROP TABLE IF EXISTS dw.dim_validacion_oferta;

CREATE TABLE IF NOT EXISTS dw.dim_validacion_oferta
(
    sk_validacion_oferta integer NOT NULL DEFAULT nextval('dw.dim_validacion_oferta_sk_validacion_oferta_seq'::regclass),
    id_solicitud text COLLATE pg_catalog."default",
    fecha_validacion date,
    resultado_validacion text COLLATE pg_catalog."default",
    cartas_emitidas integer,
    cartas_aprobadas integer,
    CONSTRAINT dim_validacion_oferta_pkey PRIMARY KEY (sk_validacion_oferta)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.dim_validacion_oferta
    OWNER to postgres;
-- Index: dim_validacion_oferta_fecha_validacion_idx

-- DROP INDEX IF EXISTS dw.dim_validacion_oferta_fecha_validacion_idx;

CREATE INDEX IF NOT EXISTS dim_validacion_oferta_fecha_validacion_idx
    ON dw.dim_validacion_oferta USING btree
    (fecha_validacion ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: dim_validacion_oferta_id_solicitud_idx

-- DROP INDEX IF EXISTS dw.dim_validacion_oferta_id_solicitud_idx;

CREATE INDEX IF NOT EXISTS dim_validacion_oferta_id_solicitud_idx
    ON dw.dim_validacion_oferta USING btree
    (id_solicitud COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: dim_validacion_oferta_resultado_validacion_idx

-- DROP INDEX IF EXISTS dw.dim_validacion_oferta_resultado_validacion_idx;

CREATE INDEX IF NOT EXISTS dim_validacion_oferta_resultado_validacion_idx
    ON dw.dim_validacion_oferta USING btree
    (resultado_validacion COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default;