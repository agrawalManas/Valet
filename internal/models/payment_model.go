package models

import "time"

type Payment struct {
	Id                 string     `json:"id"`
	BookingId          string     `json:"booking_id"`
	Gateway            string     `json:"gateway"`
	GatewayOrderId     *string    `json:"gateway_order_id"`
	GatewayPaymentId   *string    `json:"gateway_payment_id"`
	Amount             int64      `json:"amount"`
	Currency           string     `json:"currency"`
	PaymentMethod      *string    `json:"payment_method"`
	PaymentStatus      string     `json:"payment_status"`
	PaymentUrlId       *string    `json:"payment_url_id"`
	PaymentUrl         *string    `json:"payment_url"`
	AttemptNumber      int8       `json:"attempt_number"`
	FailureCode        *string    `json:"failure_code"`
	FailureDescription *string    `json:"failure_description"`
	PaidAt             *time.Time `json:"paid_at"`
	CreatedAt          time.Time  `json:"created_at"`
	UpdatedAt          time.Time  `json:"updated_at"`
}
