package models

import (
	"time"
)

type WebhookEvents struct {
	Id              string
	Gateway         string
	GatewayEventId  string
	EventType       string
	PaymentId       string
	Payload         map[string]interface{}
	Status          string
	ProcessingError *string
	ReceivedAt      time.Time
	ProcessedAt     *time.Time
}
