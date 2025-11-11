-- Table: dw.dim_dotacion_real

-- DROP TABLE IF EXISTS dw.dim_dotacion_real;

CREATE TABLE IF NOT EXISTS dw.dim_dotacion_real
(
    sk_dotacion_real integer NOT NULL DEFAULT nextval('dw.dim_dotacion_real_sk_dotacion_real_seq'::regclass),
    clase_contrato text COLLATE pg_catalog."default",
    rol text COLLATE pg_catalog."default",
    texto_gerencia text COLLATE pg_catalog."default",
    area_personal text COLLATE pg_catalog."default",
    denominacion_posicion text COLLATE pg_catalog."default",
    dotacion_real integer,
    fecha_ingreso date,
    CONSTRAINT dim_dotacion_real_pkey PRIMARY KEY (sk_dotacion_real)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.dim_dotacion_real
    OWNER to postgres;