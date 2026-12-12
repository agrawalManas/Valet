package service

import (
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/database"
	"agrawalManas/Valet/internal/dto"
	"agrawalManas/Valet/internal/models"
	"agrawalManas/Valet/internal/repository"
	CustomUtils "agrawalManas/Valet/pkg/utils"
	"context"
	"encoding/json"
	"errors"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// UpdatePaymentStatusService handles updating the payment status for a given booking id(marking as PAID manually) in a single transaction with following steps:
//
// 1. get the ride details check the current ride_status and match the booking id
// 2. get the booking details and check the booking_status and payment_status
// 3. update the booking status, payment_status in bookings table
func UpdatePaymentStatusService(ctx context.Context, pool *pgxpool.Pool, rideId string) (*models.Booking, error) {
	var err error
	var updatedBooking *models.Booking

	ctx, cancel := context.WithTimeout(context.Background(), 100*time.Second)
	defer cancel()

	err = pgx.BeginFunc(ctx, pool, func(tx pgx.Tx) error {
		var err error

		// ---------Step 1
		ride, err := repository.GetRideDetailsByID(ctx, tx, rideId, database.ForShare)
		if err != nil {
			return err
		}

		err = resolveRideStatus(ride.RideStatus)
		if err != nil {
			return CustomUtils.Invalid(err.Error())
		}

		// -----------Step 2
		booking, err := repository.GetBookingByIdInTxn(ctx, tx, ride.BookingId, database.ForUpdate)
		if err != nil {
			return err
		}

		err = resolveBookingStatus(booking.Status)
		if err != nil {
			return err
		}

		newPaymentStatus, err := resolvePaymentStatus(CustomUtils.Deref(&booking.PaymentDetails.PaymentStatus))
		if err != nil || newPaymentStatus == "" {
			return err
		}

		// -----------Step 3
		updatedBooking, err = repository.UpdateBookingStatusInTxn(ctx, tx, ride.BookingId, &booking.Status)
		if err != nil {
			return err
		}

		return nil
	})
	if err != nil {
		return nil, err
	}

	return updatedBooking, nil
}

// RegisterRazorpayWebhook handles webhook captured from razorpay in a single transaction with following steps:
//
// 1. get the payment associated with this webhook using the internal reference id
// 2. if the corresponding payment details are found then make a new entry in the webhook_events, if the entry already exists then directly return
// 3. with the created entry execute the business logic based on the event_type
// 4. mark webhook as processed
func RegisterRazorpayWebhook(pool *pgxpool.Pool, eventId string, body []byte, req dto.RazorpayWebhookRequest) error {
	var err error

	ctx, cancel := context.WithTimeout(context.Background(), 1000*time.Second)
	defer cancel()

	err = pgx.BeginFunc(ctx, pool, func(tx pgx.Tx) error {

		// --------Step 1
		payment, err := resolveWebhookPaymentID(ctx, tx, req)
		if err != nil {
			return err
		}

		// ----------Step 2
		payload := json.RawMessage(body)
		inserted, err := repository.AddWebhookEntry(ctx, tx, constants.PAYMENT_GATEWAY_RAZORPAY, eventId, req.Event, payment.Id, payload)
		if err != nil {
			return err
		}

		if !inserted {
			return nil
		}

		// -------------Step 3
		err = dispatchRazorpayWebhook(ctx, tx, payment, req)
		if err != nil {
			return err
		}

		return nil
	})
	return err
}

func dispatchRazorpayWebhook(ctx context.Context, tx pgx.Tx, payment *models.Payment, req dto.RazorpayWebhookRequest) error {

	switch req.Event {
	case "payment_link.paid":
		return handlePaymentLinkPaid(ctx, tx, payment, req)
	case "payment_link.expired":
		return handlePaymentLinkExpired(ctx, tx, payment, req)
	case "payment_link.cancelled":
		return handlePaymentLinkCancelled(ctx, tx, payment, req)
	case "payment_link.partially_paid":
		// Partial payment must not confirm the booking.
		return nil
	default:
		// Unsupported events should not cause Razorpay
		// to retry the webhook indefinitely.
		return nil
	}
}

func handlePaymentLinkPaid(ctx context.Context, tx pgx.Tx, payment *models.Payment, req dto.RazorpayWebhookRequest) error {

	if payment == nil {
		return CustomUtils.Invalid("internal payment record is nil")
	}

	link := req.Payload.PaymentLink.Entity
	razorpayPayment := req.Payload.Payment.Entity

	if link == nil || razorpayPayment == nil {
		return CustomUtils.Invalid("payment link or payment entity missing")
	}

	// Step 1: Fetch the latest payment record and lock it.
	currentPayment, err := repository.GetPaymentByIdInTxn(ctx, tx, payment.Id, CustomUtils.GetPtr(database.ForUpdate))
	if err != nil {
		return CustomUtils.Invalid("unable to fetch payment record: " + err.Error())
	}

	// Step 2: Prevent duplicate payment confirmation.
	if currentPayment.PaymentStatus == constants.PAYMENT_STATUS_CAPTURED {
		return nil
	}

	if currentPayment.PaymentStatus == constants.PAYMENT_STATUS_REFUNDED {
		return errors.New("payment is already refunded")
	}

	// Step 3: Verify Payment Link ID.
	if CustomUtils.Deref(currentPayment.PaymentUrlId) != link.ID {
		return errors.New("razorpay payment link ID mismatch")
	}

	// Step 4: Verify Payment Link status.
	if link.Status != "paid" {
		return CustomUtils.Invalid("payment link is not paid: " + link.Status)
	}

	// Step 5: Verify Payment Link amount and currency.
	if link.AmountPaid != currentPayment.Amount {
		return errors.New("payment link amount mismatch")
	}

	if link.Currency != currentPayment.Currency {
		return errors.New("payment link currency mismatch")
	}

	// Step 6: Verify actual Razorpay payment.
	if razorpayPayment.Status != "captured" || !razorpayPayment.Captured {
		return errors.New("razorpay payment is not captured")
	}

	if razorpayPayment.Amount != currentPayment.Amount {
		return errors.New("razorpay payment amount mismatch")
	}

	if razorpayPayment.Currency != currentPayment.Currency {
		return errors.New("razorpay payment currency mismatch")
	}

	if razorpayPayment.ID == "" {
		return errors.New("razorpay payment ID missing")
	}

	// Step 7: Map Razorpay payment method to our application constant.
	method, err := mapRazorpayPaymentMethod(razorpayPayment.Method)
	if err != nil {
		return err
	}

	// Step 8: Update internal payment record.
	paymentReq := &models.Payment{
		Id:               currentPayment.Id,
		GatewayPaymentId: CustomUtils.GetPtr(razorpayPayment.ID),
		PaymentStatus:    constants.PAYMENT_STATUS_CAPTURED,
		PaymentMethod:    CustomUtils.GetPtr(method),
	}
	err = repository.UpdatePaymentRecordInTxn(ctx, tx, paymentReq)
	if err != nil {
		return CustomUtils.Invalid("failed to update payment record: " + err.Error())
	}

	// Step 9: Update associated booking.
	booking, err := repository.UpdateBookingRecordInTxn(ctx, tx, payment.BookingId, constants.BOOKING_STATUS_SCHEDULED, constants.PAYMENT_STATUS_PAID, method)
	if err != nil {
		return CustomUtils.Invalid("failed to update booking: " + err.Error())
	}

	if booking.RowsAffected() != 1 {
		return CustomUtils.Invalid("booking could not be confirmed after payment")
	}

	return nil
}

func handlePaymentLinkExpired(ctx context.Context, tx pgx.Tx, payment *models.Payment, req dto.RazorpayWebhookRequest) error {

	if payment == nil {
		return CustomUtils.Invalid("internal payment record is nil")
	}

	link := req.Payload.PaymentLink.Entity

	if link == nil {
		return CustomUtils.Invalid("payment link entity missing")
	}

	if link.Status != "expired" {
		return CustomUtils.Invalid("unexpected payment link status: " + link.Status)
	}

	// Lock and fetch the latest payment status.
	currentPayment, err := repository.GetPaymentByIdInTxn(ctx, tx, payment.Id, CustomUtils.GetPtr(database.ForUpdate))
	if err != nil {
		return CustomUtils.Invalid("unable to fetch payment record: " + err.Error())
	}
	var currentStatus string = currentPayment.PaymentStatus

	// Never downgrade a successful or refunded payment.
	if currentStatus == constants.PAYMENT_STATUS_CAPTURED || currentStatus == constants.PAYMENT_STATUS_REFUNDED {
		return nil
	}

	if CustomUtils.Deref(currentPayment.PaymentUrlId) != link.ID {
		return CustomUtils.Invalid("razorpay payment link ID mismatch")
	}

	// Mark this payment attempt as failed.
	paymentReq := &models.Payment{
		Id:                 currentPayment.Id,
		PaymentStatus:      constants.PAYMENT_STATUS_FAILED,
		FailureDescription: CustomUtils.GetPtr("Link Expired"),
	}

	err = repository.UpdatePaymentRecordInTxn(ctx, tx, paymentReq)
	if err != nil {
		return CustomUtils.Invalid("failed to mark payment as failed: " + err.Error())
	}

	return nil
}

func handlePaymentLinkCancelled(ctx context.Context, tx pgx.Tx, payment *models.Payment, req dto.RazorpayWebhookRequest) error {

	if payment == nil {
		return CustomUtils.Invalid("internal payment record is nil")
	}

	link := req.Payload.PaymentLink.Entity

	if link == nil {
		return CustomUtils.Invalid("payment link entity missing")
	}

	if link.Status != "cancelled" {
		return CustomUtils.Invalid("unexpected payment link status: " + link.Status)
	}

	currentPayment, err := repository.GetPaymentByIdInTxn(ctx, tx, payment.Id, CustomUtils.GetPtr(database.ForUpdate))
	if err != nil {
		return CustomUtils.Invalid("unable to fetch payment record: " + err.Error())
	}

	var currentStatus string = currentPayment.PaymentStatus

	if currentStatus == constants.PAYMENT_STATUS_CAPTURED || currentStatus == constants.PAYMENT_STATUS_REFUNDED {
		return nil
	}

	if CustomUtils.Deref(currentPayment.PaymentUrlId) != link.ID {
		return CustomUtils.Invalid("razorpay payment link ID mismatch")
	}

	paymentReq := &models.Payment{
		Id:                 currentPayment.Id,
		PaymentStatus:      constants.PAYMENT_STATUS_FAILED,
		FailureDescription: CustomUtils.GetPtr("Link Expired"),
	}
	err = repository.UpdatePaymentRecordInTxn(ctx, tx, paymentReq)
	if err != nil {
		return CustomUtils.Invalid("failed to mark payment as failed: " + err.Error())
	}

	return nil
}

func mapRazorpayPaymentMethod(method string) (string, error) {
	switch strings.ToLower(method) {
	case "upi", "UPI":
		return constants.PAYMENT_METHOD_UPI, nil

	case "card", "CARD":
		return constants.PAYMENT_METHOD_CARD, nil

	case "netbanking", "NETBANKING":
		return constants.PAYMENT_METHOD_NET_BANKING, nil

	default:
		return "", CustomUtils.Invalid("unsupported razorpay payment method: " + method)
	}
}

func resolveWebhookPaymentID(ctx context.Context, db pgx.Tx, webhook dto.RazorpayWebhookRequest) (*models.Payment, error) {

	if webhook.Payload.PaymentLink.Entity == nil {
		return nil, CustomUtils.Invalid("payment link entity missing")
	}

	referenceID := strings.TrimSpace(webhook.Payload.PaymentLink.Entity.ReferenceID)

	if referenceID == "" {
		return nil, CustomUtils.Invalid("payment link reference ID missing")
	}

	payment, err := repository.GetPaymentByIdInTxn(ctx, db, referenceID, nil)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, CustomUtils.Invalid("payment not found for reference ID " + referenceID)
		}

		return nil, err
	}

	return payment, nil
}

func resolveRideStatus(rideStatus string) error {
	if rideStatus == constants.RIDE_STATUS_PARKED {
		return nil
	}
	return CustomUtils.Invalid("Cannot update the current ride status: " + rideStatus)
}

func resolveBookingStatus(bookingStatus string) error {
	if bookingStatus == constants.BOOKING_STATUS_ACTIVE || bookingStatus == constants.BOOKING_STATUS_SCHEDULED {
		return nil
	}
	return CustomUtils.Invalid("Cannot update the booking status from " + bookingStatus + " to " + constants.BOOKING_STATUS_COMPLETED)
}

func resolvePaymentStatus(paymentStatus string) (string, error) {
	if paymentStatus == constants.PAYMENT_STATUS_PENDING {
		return constants.PAYMENT_STATUS_PAID, nil
	}

	if paymentStatus == constants.PAYMENT_STATUS_PAID {
		return "", CustomUtils.Invalid("This booking has already been marked as PAID, cannot update further")
	}
	return "", CustomUtils.Invalid("Cannot update the payment status for this booking: " + paymentStatus + " to " + constants.PAYMENT_STATUS_PAID)
}
