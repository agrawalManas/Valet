package handler

import (
	"agrawalManas/Valet/internal/config"
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/dto"
	"agrawalManas/Valet/internal/middleware"
	"agrawalManas/Valet/internal/models"
	services "agrawalManas/Valet/internal/service"
	CustomUtils "agrawalManas/Valet/pkg/utils"
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

func CreateBookingHandler(pool *pgxpool.Pool, config *config.RazorpayConfig) gin.HandlerFunc {
	return func(ctx *gin.Context) {
		var currentUser = middleware.MustCurrentUser(ctx)
		var req dto.CreateBookingRequest
		var err error

		err = ctx.ShouldBindJSON(&req)
		if err != nil {
			ctx.JSON(http.StatusBadRequest, CustomUtils.HandleErrorResponse(err.Error()))
			return
		}

		if req.BookingMode == constants.BOOKING_MODE_B2B && currentUser.Role == constants.ROLE_CUSTOMER {
			ctx.JSON(http.StatusForbidden, CustomUtils.HandleErrorResponse("Cannot create a B2B booking with "+constants.ROLE_CUSTOMER+" role"))
			return
		}

		if req.BookingMode == constants.BOOKING_MODE_B2C && currentUser.Role == constants.ROLE_SUPERVISOR {
			ctx.JSON(http.StatusForbidden, CustomUtils.HandleErrorResponse("Cannot create a B2C booking with "+constants.ROLE_SUPERVISOR+" role"))
			return
		}

		err = req.ValidateBookingRequest()
		if err != nil {
			ctx.JSON(http.StatusBadRequest, CustomUtils.HandleErrorResponse(err.Error()))
			return
		}

		booking, err := services.CreateBooking(ctx, pool, currentUser.ID, req, config)
		if err != nil {
			CustomUtils.RespondRepoError(ctx, err)
			return
		}
		ctx.JSON(http.StatusCreated, CustomUtils.HandleSuccessResponse(booking))
	}
}

func CreateGMCPaymentHandler(pool *pgxpool.Pool, config *config.RazorpayConfig) gin.HandlerFunc {
	return func(ctx *gin.Context) {
		var err error
		var booking *models.Booking

		bookingId := ctx.Param("booking_id")

		err = CustomUtils.ValidateUUIDs(bookingId)
		if err != nil {
			ctx.JSON(http.StatusBadRequest, CustomUtils.HandleErrorResponse(err.Error()))
			return
		}

		booking, err = services.CreatePaymentForBooking(ctx, pool, bookingId, config)
		if err != nil {
			CustomUtils.RespondRepoError(ctx, err)
			return
		}
		ctx.JSON(http.StatusCreated, CustomUtils.HandleSuccessResponse(booking))
	}
}
