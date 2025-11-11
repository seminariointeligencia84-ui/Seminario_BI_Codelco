-- Table: dw.fact_reclutamiento

-- DROP TABLE IF EXISTS dw.fact_reclutamiento;

CREATE TABLE IF NOT EXISTS dw.fact_reclutamiento
(
    sk_puesto bigint,
    sk_tiempo bigint NOT NULL,
    sk_egreso bigint,
    sk_dotacion_presupuestada bigint,
    sk_dotacion_real bigint,
    sk_validacion_oferta integer,
    m_cumpl_premo_pct numeric(10,2),
    m_desv_dotacion_pct numeric(10,2),
    m_tasa_rotacion_pct numeric(10,2),
    m_tasa_aceptacion_cartas numeric(10,2),
    kpi_cartas_emitidas_global integer,
    kpi_egresos_global integer,
    kpi_cumpl_plazo_norm_72d numeric(10,2),
    m_tiempo_promedio_cobertura_dias numeric(10,2),
    m_cargos_cubiertos_global integer,
    CONSTRAINT fact_reclutamiento_sk_dotacion_presupuestada_fkey FOREIGN KEY (sk_dotacion_presupuestada)
        REFERENCES dw.dim_dotacion_presupuestada (sk_dotacion_presupuestada) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT fact_reclutamiento_sk_dotacion_real_fkey FOREIGN KEY (sk_dotacion_real)
        REFERENCES dw.dim_dotacion_real (sk_dotacion_real) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT fact_reclutamiento_sk_puesto_fkey FOREIGN KEY (sk_puesto)
        REFERENCES dw.dim_puesto (sk_puesto) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT fact_reclutamiento_sk_tiempo_fkey FOREIGN KEY (sk_tiempo)
        REFERENCES dw.dim_tiempo (sk_tiempo) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT fact_reclutamiento_sk_validacion_oferta_fkey FOREIGN KEY (sk_validacion_oferta)
        REFERENCES dw.dim_validacion_oferta (sk_validacion_oferta) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT fk_fact_egreso FOREIGN KEY (sk_egreso)
        REFERENCES dw.dim_egreso (egreso_key) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS dw.fact_reclutamiento
    OWNER to postgres;

COMMENT ON TABLE dw.fact_reclutamiento
    IS 'Hecho de reclutamiento.';
-- Index: f_reclu_ix1

-- DROP INDEX IF EXISTS dw.f_reclu_ix1;

CREATE INDEX IF NOT EXISTS f_reclu_ix1
    ON dw.fact_reclutamiento USING btree
    (sk_tiempo ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: f_reclu_ix2

-- DROP INDEX IF EXISTS dw.f_reclu_ix2;

CREATE INDEX IF NOT EXISTS f_reclu_ix2
    ON dw.fact_reclutamiento USING btree
    (sk_puesto ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: f_reclu_ix4

-- DROP INDEX IF EXISTS dw.f_reclu_ix4;

CREATE INDEX IF NOT EXISTS f_reclu_ix4
    ON dw.fact_reclutamiento USING btree
    (sk_egreso ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: idx_fact_reclutamiento_sk_egreso

-- DROP INDEX IF EXISTS dw.idx_fact_reclutamiento_sk_egreso;

CREATE INDEX IF NOT EXISTS idx_fact_reclutamiento_sk_egreso
    ON dw.fact_reclutamiento USING btree
    (sk_egreso ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: ix_fact_sk_egreso

-- DROP INDEX IF EXISTS dw.ix_fact_sk_egreso;

CREATE INDEX IF NOT EXISTS ix_fact_sk_egreso
    ON dw.fact_reclutamiento USING btree
    (sk_egreso ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: ix_fact_sk_puesto

-- DROP INDEX IF EXISTS dw.ix_fact_sk_puesto;

CREATE INDEX IF NOT EXISTS ix_fact_sk_puesto
    ON dw.fact_reclutamiento USING btree
    (sk_puesto ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: ix_fact_sk_tiempo

-- DROP INDEX IF EXISTS dw.ix_fact_sk_tiempo;

CREATE INDEX IF NOT EXISTS ix_fact_sk_tiempo
    ON dw.fact_reclutamiento USING btree
    (sk_tiempo ASC NULLS LAST)
    TABLESPACE pg_default;