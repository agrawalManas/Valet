package repository

import (
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/database"
	"agrawalManas/Valet/internal/models"
	"context"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

const bookingColumns = `user_id, created_by, site_id, slot_id, vehicle_number, vehicle_name, for_date, status, booking_type, booking_mode,
						payment_method, payment_status, cancelled_at, cancel_reason, valet_amount, insurance_opted, insurance_amount, taxes`

func scanBooking(row pgx.Row) (*models.Booking, error) {
	var booking models.Booking = models.Booking{
		PaymentDetails: &models.Payment{},
	}
	err := row.Scan(&booking.Id, &booking.UserId, &booking.CreatedBy, &booking.SiteId, &booking.SlotId, &booking.VehicleNumber, &booking.VehicleName,
		&booking.BookingDate, &booking.Status, &booking.BookingType, &booking.BookingMode, &booking.PaymentDetails.PaymentMethod, &booking.PaymentDetails.PaymentStatus,
		&booking.CancelledAt, &booking.CancelReason, &booking.ValetAmount, &booking.InsuranceOpted, &booking.InsuranceAmount,
		&booking.TotalTax, &booking.TotalAmount, &booking.CreatedAt, &booking.UpdatedAt)
	if err != nil {
		return nil, err
	}
	return &booking, nil
}

func GetBookingCountForASiteInTransaction(ctx context.Context, db database.DBTX, siteId string, bookingDate time.Time) (*int, error) {
	var bookingCount int

	query := `
			 SELECT COUNT(*)
			 FROM bookings
			 WHERE site_id = $1 AND for_date = $2
	`

	err := db.QueryRow(ctx, query, siteId, bookingDate.Format("2006-01-02")).Scan(&bookingCount)
	if err != nil {
		return nil, err
	}
	return &bookingCount, err
}

func GetActiveScheduledBookingsForVRN(ctx context.Context, db database.DBTX, siteId, vrn string) (*int, error) {
	var bookingCount int

	query := `
			 SELECT COUNT(*)
			 FROM bookings
			 WHERE site_id = $1 AND vehicle_number = $2 AND status IN ('SCHEDULED', 'ACTIVE')
	`

	err := db.QueryRow(ctx, query, siteId, vrn).Scan(&bookingCount)
	if err != nil {
		return nil, err
	}
	return &bookingCount, err
}

func CreateBookingInTxn(ctx context.Context, db database.DBTX, userId, createdBy, bookingStatus string, bookingReq *models.Booking) (*models.Booking, error) {

	query := `
		INSERT INTO bookings (` + bookingColumns + `)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18)
		RETURNING ` + `id, ` + bookingColumns + ", total_amount, created_at, updated_at"

	row := db.QueryRow(ctx, query, userId, createdBy, bookingReq.SiteId, bookingReq.SlotId, bookingReq.VehicleNumber, bookingReq.VehicleName,
		bookingReq.BookingDate, bookingStatus, bookingReq.BookingType, bookingReq.BookingMode, nil, "PENDING", nil, nil,
		bookingReq.ValetAmount, bookingReq.InsuranceOpted, bookingReq.InsuranceAmount, bookingReq.TotalTax)

	return scanBooking(row)
}

func UpdateBookingStatusInTxn(ctx context.Context, db database.DBTX, bookingId string, bookingStatus *string) (*models.Booking, error) {
	query := `UPDATE bookings
			  SET status = COALESCE($2, status), updated_at = CURRENT_TIMESTAMP
			  WHERE id = $1
			  RETURNING ` + `id, ` + bookingColumns + ", total_amount, created_at, updated_at"

	row := db.QueryRow(ctx, query, bookingId, bookingStatus)
	return scanBooking(row)
}

func UpdateBookingRecordInTxn(ctx context.Context, db database.DBTX, bookingId string, bookingStatus, paymentStatus, paymentMethod string) (*pgconn.CommandTag, error) {
	query := `UPDATE bookings
			  SET
			  status = CASE
                WHEN status = 'DRAFT' THEN 'SCHEDULED'
                WHEN status = 'ACTIVE' THEN status
				ELSE $2
			  payment_status = $3, payment_method = $4, updated_at = CURRENT_TIMESTAMP
			  WHERE id = $1
			  RETURNING ` + `id, ` + bookingColumns + ", total_amount, created_at, updated_at"

	rowsAffected, err := db.Exec(ctx, query, bookingId, bookingStatus, paymentStatus, paymentMethod)
	if err != nil {
		return nil, err
	}

	return &rowsAffected, nil
}

func GetBookingByIdInTxn(ctx context.Context, db database.DBTX, bookingId string, lockMode database.LockMode) (*models.Booking, error) {
	query := `SELECT id, ` + bookingColumns + `, total_amount, created_at, updated_at
			  FROM bookings
			  WHERE id = $1` + lockMode.Clause()

	row := db.QueryRow(ctx, query, bookingId)
	return scanBooking(row)
}

func GetActiveBookingsForASite(pool *pgxpool.Pool, siteId string) ([]*models.Booking, error) {
	var ctx context.Context
	var cancel context.CancelFunc
	var err error

	ctx, cancel = context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	query := `SELECT id, ` + bookingColumns + `, total_amount, created_at, updated_at
			  FROM bookings
			  WHERE site_id = $1 AND status = $2`

	var bookings []*models.Booking
	rows, err := pool.Query(ctx, query, siteId, constants.BOOKING_STATUS_ACTIVE)
	if err != nil || rows.Err() != nil {
		return nil, err
	}

	defer rows.Close()

	for rows.Next() {
		var booking *models.Booking

		booking, err = scanBooking(rows)
		if err != nil {
			return nil, err
		}

		bookings = append(bookings, booking)
	}
	return bookings, nil
}
