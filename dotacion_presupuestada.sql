-- Table: dw.dim_dotacion_presupuestada

-- DROP TABLE IF EXISTS dw.dim_dotacion_presupuestada;

CREATE TABLE IF NOT EXISTS dw.dim_dotacion_presupuestada
(
    sk_dotacion_presupuestada integer NOT NULL DEFAULT nextval('dw.dim_dotacion_presupuestada_sk_dotacion_presupuestada_seq'::regclass),
    origen_plan text COLLATE pg_catalog."default",
    clase_contrato text COLLATE pg_catalog."default",
    rol text COLLATE pg_catalog."default",
    texto_gerencia text COLLATE pg_catalog."default",
    area_personal text COLLATE pg_catalog."default",
    denominacion_posicion text COLLATE pg_catalog."default",
    dotacion_presupuestada integer,
    fecha_ingreso_plan date,
    CONSTRAINT dim_dotacion_presupuestada_pkey PRIMARY KEY (sk_dotacion_presupuestada)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.dim_dotacion_presupuestada
    OWNER to postgres;