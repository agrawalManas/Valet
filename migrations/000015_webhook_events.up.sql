
CREATE TABLE IF NOT EXISTS webhook_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    gateway VARCHAR(20) NOT NULL,
    gateway_event_id VARCHAR(100) NOT NULL,
    event_type VARCHAR(100) NOT NULL,

    payment_id UUID REFERENCES payments(id) ON DELETE SET NULL,

    payload JSONB NOT NULL,

    status VARCHAR(20) NOT NULL DEFAULT 'RECEIVED'
        CHECK (status IN ('RECEIVED', 'PROCESSED', 'IGNORED')),

    processing_error TEXT,

    received_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMPTZ,

    CONSTRAINT uq_webhook_gateway_event
        UNIQUE (gateway, gateway_event_id)
);

CREATE INDEX IF NOT EXISTS idx_webhook_events_payment_id
    ON webhook_events(payment_id);

CREATE INDEX IF NOT EXISTS idx_webhook_events_status
    ON webhook_events(status);

CREATE INDEX IF NOT EXISTS idx_webhook_events_received_at
    ON webhook_events(received_at DESC);
