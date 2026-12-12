package repository

import (
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/database"
	"agrawalManas/Valet/internal/models"
	CustomUtils "agrawalManas/Valet/pkg/utils"
	"context"
	"encoding/json"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

const webhookEventColumns = `id, gateway, gateway_event_id, event_type, payment_id, payload, status, processing_error, received_at, processed_at`

const paymentColumns = `id, booking_id, gateway, gateway_order_id, gateway_payment_id, gateway_payment_link_id, gateway_payment_link_url,
						amount, currency, payment_method, status, attempt_number, failure_code, failure_description, created_at, updated_at, paid_at`

func scanPayment(row pgx.Row) (*models.Payment, error) {
	var payment models.Payment

	err := row.Scan(&payment.Id, &payment.BookingId, &payment.Gateway, &payment.GatewayOrderId, &payment.GatewayPaymentId,
		&payment.PaymentUrlId, &payment.PaymentUrl, &payment.Amount, &payment.Currency, &payment.PaymentMethod, &payment.PaymentStatus,
		&payment.AttemptNumber, &payment.FailureCode, &payment.FailureDescription, &payment.CreatedAt, &payment.UpdatedAt, &payment.PaidAt)

	if err != nil {
		return nil, err
	}
	return &payment, nil
}

func scanWebhookEvent(row pgx.Row) (*models.WebhookEvents, error) {
	var webhook models.WebhookEvents

	err := row.Scan(&webhook.Id, &webhook.Gateway, &webhook.GatewayEventId, &webhook.EventType, &webhook.PaymentId, &webhook.Payload, &webhook.Status,
		&webhook.ProcessingError, &webhook.ReceivedAt, &webhook.ProcessedAt)
	if err != nil {
		return nil, err
	}

	return &webhook, nil
}

func CreatePayment(pool *pgxpool.Pool, bookingId string, amount int) (*models.Payment, error) {
	var ctx context.Context
	var cancel context.CancelFunc

	ctx, cancel = context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	query := `
        INSERT INTO payments (booking_id, amount)
        VALUES ($1, $2)
        RETURNING ` + paymentColumns

	row := pool.QueryRow(ctx, query, bookingId, amount)
	return scanPayment(row)
}

func UpdatePayment(pool *pgxpool.Pool, paymentId string, gatewayOrderId, gatewayPaymentId, gatewayPaymentLinkId, gatewayPaymentLink *string) (*models.Payment, error) {
	var ctx context.Context
	var cancel context.CancelFunc

	ctx, cancel = context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	query := `
        UPDATE payments
        SET gateway_order_id = COALESCE($2, gateway_order_id),
        gateway_payment_id = COALESCE($3, gateway_payment_id),
        gateway_payment_link_id = COALESCE($4, gateway_payment_link_id),
        gateway_payment_link_url = COALESCE($5, gateway_payment_link_url),
        updated_at = CURRENT_TIMESTAMP
		WHERE id = $1
        RETURNING ` + paymentColumns

	row := pool.QueryRow(ctx, query, paymentId, gatewayOrderId, gatewayPaymentId, gatewayPaymentLinkId, gatewayPaymentLink)
	return scanPayment(row)
}

func UpdatePaymentRecordInTxn(ctx context.Context, db database.DBTX, payment *models.Payment) error {
	var query string
	var err error

	switch payment.PaymentStatus {
	case constants.PAYMENT_STATUS_CAPTURED:
		query = ` UPDATE payments
				  SET gateway_payment_id = $1, payment_method = $2, status = $3, paid_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
				  WHERE id = $4`
		_, err = db.Exec(ctx, query, payment.GatewayPaymentId, payment.PaymentMethod, payment.PaymentStatus, payment.Id)
	case constants.PAYMENT_STATUS_FAILED:
		query = `UPDATE payments
        		 SET status = $1, failure_description = $2, updated_at = CURRENT_TIMESTAMP
        		 WHERE id = $3
          		 AND status NOT IN ('CAPTURED', 'REFUNDED')`
		_, err = db.Exec(ctx, query, payment.PaymentStatus, payment.FailureDescription, payment.Id)
	default:
		return CustomUtils.Invalid("Cannot update this payment record with the given status: " + payment.PaymentStatus)
	}
	if err != nil {
		return err
	}
	return nil
}

func GetPaymentByIdInTxn(ctx context.Context, db database.DBTX, paymentId string, lockMode *database.LockMode) (*models.Payment, error) {
	var query string

	if lockMode != nil {
		query = `SELECT ` + paymentColumns + `
        FROM payments
        WHERE id = $1 ` + lockMode.Clause()
	} else {
		query = `SELECT ` + paymentColumns + `
        FROM payments
        WHERE id = $1`
	}

	row := db.QueryRow(ctx, query, paymentId)
	return scanPayment(row)
}

func AddWebhookEntry(ctx context.Context, db database.DBTX, gateway, eventID, event, paymentID string, payload json.RawMessage) (bool, error) {

	query := ` INSERT INTO webhook_events (gateway, gateway_event_id, event_type, payment_id, payload, status)
        VALUES ($1, $2, $3, $4, $5, 'RECEIVED')
        ON CONFLICT (gateway, gateway_event_id) DO NOTHING`

	tag, err := db.Exec(ctx, query, gateway, eventID, event, paymentID, payload)
	if err != nil {
		return false, err
	}

	return tag.RowsAffected() == 1, nil

	// row := db.QueryRow(ctx, query, eventID, event, paymentID, payload)
	// return scanWebhookEvent(row)
}
