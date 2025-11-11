-- Table: dw.dim_tiempo

-- DROP TABLE IF EXISTS dw.dim_tiempo;

CREATE TABLE IF NOT EXISTS dw.dim_tiempo
(
    sk_tiempo bigint NOT NULL GENERATED ALWAYS AS IDENTITY ( INCREMENT 1 START 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1 ),
    fecha date NOT NULL,
    anio integer NOT NULL,
    mes integer NOT NULL,
    nombre_mes text COLLATE pg_catalog."default",
    dia integer NOT NULL,
    dia_semana integer NOT NULL,
    nombre_dia text COLLATE pg_catalog."default",
    CONSTRAINT dim_tiempo_pkey PRIMARY KEY (sk_tiempo),
    CONSTRAINT dim_tiempo_fecha_key UNIQUE (fecha),
    CONSTRAINT dim_tiempo_mes_check CHECK (mes >= 1 AND mes <= 12),
    CONSTRAINT dim_tiempo_dia_check CHECK (dia >= 1 AND dia <= 31),
    CONSTRAINT dim_tiempo_dia_semana_check CHECK (dia_semana >= 1 AND dia_semana <= 7)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.dim_tiempo
    OWNER to postgres;

COMMENT ON TABLE dw.dim_tiempo
    IS 'Dimensión de tiempo diaria.';
-- Index: idx_tiempo_anio_mes

-- DROP INDEX IF EXISTS dw.idx_tiempo_anio_mes;

CREATE INDEX IF NOT EXISTS idx_tiempo_anio_mes
    ON dw.dim_tiempo USING btree
    (anio ASC NULLS LAST, mes ASC NULLS LAST)
    TABLESPACE pg_default;