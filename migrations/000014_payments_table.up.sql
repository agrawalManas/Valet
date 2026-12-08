
CREATE TABLE IF NOT EXISTS payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_id UUID NOT NULL REFERENCES bookings(id),

    gateway VARCHAR(20) NOT NULL DEFAULT 'RAZORPAY',
    gateway_order_id VARCHAR(100) UNIQUE,
    gateway_payment_id VARCHAR(100) UNIQUE,
    gateway_payment_link_id VARCHAR(100) UNIQUE,
    gateway_payment_link_url VARCHAR(255),

    -- Amount in smallest currency unit (paise for INR)
    amount BIGINT NOT NULL CHECK (amount > 0),
    currency VARCHAR(3) NOT NULL DEFAULT 'INR',

    payment_method VARCHAR(20),

    status VARCHAR(20) NOT NULL DEFAULT 'CREATED'
        CHECK (status IN (
            'CREATED',
            'ORDER_CREATED',
            'PAYMENT_LINK_CREATED',
            'AUTHORIZED',
            'CAPTURED',
            'FAILED',
            'REFUNDED'
        )),

    attempt_number INTEGER NOT NULL DEFAULT 1,

    failure_code TEXT,
    failure_description TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    paid_at TIMESTAMPTZ,

    CONSTRAINT uq_payment_booking_attempt
        UNIQUE (booking_id, attempt_number)
);

CREATE INDEX IF NOT EXISTS idx_payments_booking_id
ON payments (booking_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_payments_status
ON payments (status);
