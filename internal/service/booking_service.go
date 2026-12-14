package service

import (
	"agrawalManas/Valet/internal/config"
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/database"
	"agrawalManas/Valet/internal/dto"
	"agrawalManas/Valet/internal/models"
	"agrawalManas/Valet/internal/repository"
	CustomUtils "agrawalManas/Valet/pkg/utils"
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// CreateBooking runs the following transaction:
//  1. get the site details using the site id and check if bookings are allowed
//  2. check the total bookings for this site against the capacity of the site, also if there exist a current active/scheduled booking for the given vehicle number
//  3. get the slot details using the given slot id and verify if this slot is associated with given site id and also compare the booking time
//  4. check wether there exist an active user with the given mobile number, if not then create a new user and retrieve the user id
//  5. compute the taxes and total amount(valet + insurance + taxes)
//  6. create a new entry in bookings table
//
// Start the payment if the booking type is prepaid, and update the booking entry upon payment
// If any step fails, nothing is written: no orphan entry in the bookings table.
func CreateBooking(ctx context.Context, pool *pgxpool.Pool, createdBy string, req dto.CreateBookingRequest, config *config.RazorpayConfig) (*models.Booking, error) {
	var err error

	ctx, cancel := context.WithTimeout(ctx, 500*time.Second)
	defer cancel()

	var booking *models.Booking

	err = pgx.BeginFunc(ctx, pool, func(tx pgx.Tx) error {
		var insuranceAmount float64 = 0

		//--------------Step 1
		site, err := repository.GetSiteBySiteId(pool, req.SiteId)
		if err != nil {
			return err
		}

		if !site.IsBookingAllowed {
			return CustomUtils.Invalid("The bookings for site are disabled at the moment")
		}

		if !site.InsuranceAddOnAllowed && req.InsuranceOpted {
			return CustomUtils.Invalid("This site does not allow insurance, please opt out")
		} else if site.InsuranceAddOnAllowed && req.InsuranceOpted {
			if site.SiteInsuranceAddOn.InsuranceAddOnPrice != nil {
				insuranceAmount = CustomUtils.Deref(site.SiteInsuranceAddOn.InsuranceAddOnPrice)
			}
		}

		//--------------Step 2
		currentBookingCount, err := repository.GetBookingCountForASiteInTransaction(ctx, tx, req.SiteId, req.BookingDate)
		if err != nil {
			return err
		}
		if CustomUtils.Deref(currentBookingCount) > site.TotalCapacity {
			return CustomUtils.Invalid("Not enough remaining spots for a new booking")
		}

		currentBookingCount, err = repository.GetActiveScheduledBookingsForVRN(ctx, tx, req.SiteId, req.VehicleNumber)
		if err != nil {
			return err
		}
		if CustomUtils.Deref(currentBookingCount) == 1 {
			return CustomUtils.Invalid("This vehicle has an active or scheduled booking, cannot create a new one")
		}

		//--------------Step 3
		slot, err := repository.GetSlotByIdAndLockTxn(ctx, tx, req.SlotId, req.SiteId, database.ForShare)
		if err != nil {
			return err
		}

		if !slot.IsOpen {
			return CustomUtils.Invalid("This slot is not active at the moment")
		}

		//---------------Step 4
		user, err := repository.FindUserByMobileForUpdate(ctx, tx, req.MobileNumber)
		if err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				user, err = repository.CreateUserInTransaction(ctx, tx, nil, nil, req.MobileNumber, constants.ROLE_CUSTOMER, nil, nil)
				if err != nil {
					return CustomUtils.Invalid(err.Error())
				}
				return err
			}
		}

		if !user.IsActive {
			return CustomUtils.Invalid("Cannot create a booking for an inactive user")
		}

		//-----------------Step 5
		var cgst float64 = 0.09
		var sgst float64 = 0.09
		var totalTaxes float64 = (site.ValetFee * cgst) + (site.ValetFee * sgst) + (insuranceAmount * 0.18)

		//------------------Step 6
		bookingReq := buildBooking(createdBy, site.ValetFee, totalTaxes, insuranceAmount, req)
		var bookingStatus string

		if req.BookingType == constants.BOOKING_TYPE_PREPAID {
			bookingStatus = constants.BOOKING_STATUS_DRAFT
		} else {
			bookingStatus = constants.BOOKING_STATUS_SCHEDULED
		}

		booking, err = repository.CreateBookingInTxn(ctx, tx, user.Id, createdBy, bookingStatus, bookingReq)
		if err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return nil, err
	}

	if booking.BookingType == constants.BOOKING_TYPE_PREPAID {
		err = handleNewBookingPayment(config, pool, booking)
		if err != nil {
			return nil, err
		}
	}
	return booking, nil
}

func handleNewBookingPayment(razorpayConfig *config.RazorpayConfig, pool *pgxpool.Pool, booking *models.Booking) error {
	payment, err := InitiatePayment(razorpayConfig, pool, booking.Id, booking.TotalAmount)
	if err != nil {
		return err
	}

	booking.PaymentDetails = &models.Payment{
		Id:             payment.Id,
		PaymentMethod:  payment.PaymentMethod,
		PaymentStatus:  payment.PaymentStatus,
		GatewayOrderId: payment.GatewayOrderId,
		PaymentUrl:     payment.PaymentUrl,
	}
	return nil
}

// CreatePaymentForBooking runs the following transaction:
// 1. get the booking details using the bookingId
// 2. check if there exist a current active/scheduled booking for the given booking status and relevant payment status(Pending/Failed)
// 3. create a new razorpay payment link using the given info
func CreatePaymentForBooking(ctx context.Context, pool *pgxpool.Pool, bookingId string, config *config.RazorpayConfig) (*models.Booking, error) {
	var err error
	var booking *models.Booking

	ctx, cancel := context.WithTimeout(ctx, 500*time.Second)
	defer cancel()

	err = pgx.BeginFunc(ctx, pool, func(tx pgx.Tx) error {
		// ----------Step 1
		booking, err = repository.GetBookingByIdInTxn(ctx, tx, bookingId, database.ForShare)
		if err != nil {
			return err
		}

		if booking.BookingType == constants.BOOKING_TYPE_PREPAID {
			return CustomUtils.Invalid("This is a prepaid booking, please proceed with GMC")
		}

		if booking.Status != constants.BOOKING_STATUS_ACTIVE {
			return CustomUtils.Invalid("Cannot initiate a GMC payment for a non active booking")
		}

		// -----------Step 2
		paymentStatus := booking.PaymentDetails.PaymentStatus
		paymentRequired, err := resolvePaymentStatusForGMCBooking(paymentStatus)
		if err != nil {
			return err
		}

		// ------------Step 3
		if paymentRequired {
			err = handleNewBookingPayment(config, pool, booking)
			if err != nil {
				return err
			}
		}
		return nil
	})
	return booking, nil
}

func resolvePaymentStatusForGMCBooking(paymentStatus string) (bool, error) {
	switch paymentStatus {
	case constants.PAYMENT_STATUS_NOT_REQUIRED, constants.PAYMENT_STATUS_PAID:
		return false, CustomUtils.Invalid("The payment for this booking has already been made")
	case constants.PAYMENT_STATUS_PENDING, constants.PAYMENT_STATUS_FAILED:
		return true, nil
	}
	return false, CustomUtils.Invalid("Cannot make a new payment request for the payment status- " + paymentStatus)
}

func buildBooking(createdBy string, valetAmount, totalTax, insuranceAmount float64, req dto.CreateBookingRequest) *models.Booking {
	var booking *models.Booking

	booking = &models.Booking{
		CreatedBy:       createdBy,
		SiteId:          req.SiteId,
		SlotId:          req.SlotId,
		VehicleNumber:   req.VehicleNumber,
		VehicleName:     req.VehicleName,
		BookingDate:     req.BookingDate,
		BookingType:     req.BookingType,
		BookingMode:     req.BookingMode,
		ValetAmount:     valetAmount,
		TotalTax:        totalTax,
		InsuranceOpted:  req.InsuranceOpted,
		InsuranceAmount: insuranceAmount,
	}
	return booking
}
