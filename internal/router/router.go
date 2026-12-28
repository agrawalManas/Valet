package router

import (
	"agrawalManas/Valet/internal/config"
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/handler"
	"agrawalManas/Valet/internal/middleware"
	"agrawalManas/Valet/internal/storage"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

func Initialize(cfg *config.Config, pool *pgxpool.Pool, r2Client *storage.R2Client, razorpayConfig *config.RazorpayConfig, port string) error {

	router := gin.Default()
	router.SetTrustedProxies(nil)
	router.Use(middleware.CORSMiddleware())
	setupApiRoutes(router, pool, cfg, r2Client, razorpayConfig)

	return router.Run("0.0.0.0:" + port)
}

func setupApiRoutes(router *gin.Engine, pool *pgxpool.Pool, cfg *config.Config, r2Client *storage.R2Client, razorpayConfig *config.RazorpayConfig) {
	authApi := router.Group("/api/auth")
	{
		authApi.GET("/get-otp", handler.GenerateOTPHandler(pool))
		authApi.POST("/customer/verify-otp", handler.VerifyOTPHandler(pool, cfg, constants.ROLE_CUSTOMER))
		authApi.POST("/supervisor/verify-otp", handler.VerifyOTPHandler(pool, cfg, constants.ROLE_SUPERVISOR))
		authApi.POST("/driver/verify-otp", handler.VerifyOTPHandler(pool, cfg, constants.ROLE_DRIVER))
		authApi.POST("/admin/verify-otp", handler.VerifyOTPHandler(pool, cfg, constants.ROLE_ADMIN))
	}

	userApi := router.Group("api/user")
	userApi.Use(middleware.AuthMiddleware(pool, cfg))
	{
		userApi.PATCH("/update-profile", handler.UpdateProfileHandler(pool))
	}

	adminApi := router.Group("api/admin")
	adminApi.Use(middleware.AuthMiddleware(pool, cfg), middleware.RequireRoles(constants.ROLE_ADMIN))
	{
		adminApi.PATCH("/user-access", handler.AdminUpdateUserHandler(pool))
		adminApi.POST("/add-site", handler.AddValetSiteHandler(pool))
		adminApi.GET("/get-sites", handler.GetValetSitesHandler(pool))
		adminApi.PATCH("/update-site/:id", handler.UpdateSiteHandler(pool))
		adminApi.PATCH("/change-supervisor-for-driver", handler.ChangeSupervisorForDriverHandler(pool))
		//TODO
		adminApi.PATCH("/mark_user_inactive", handler.AdminUpdateUserHandler(pool))
	}

	filesApi := router.Group("api/files")
	filesApi.Use(middleware.AuthMiddleware(pool, cfg))
	{
		filesApi.POST("/upload", handler.FileUploadHandler(pool, r2Client))
	}

	supervisorApi := router.Group("/api/supervisor")
	supervisorApi.Use(middleware.AuthMiddleware(pool, cfg), middleware.RequireRoles(constants.ROLE_SUPERVISOR))
	{
		supervisorApi.POST("/add-driver-to-site", handler.AddDriverToSiteHandler(pool))
		supervisorApi.PATCH("/update-driver-info", handler.UpdateSiteDriverHandler(pool))
	}

	adminSupervisorCommonApi := router.Group("api/site")
	adminSupervisorCommonApi.Use(middleware.AuthMiddleware(pool, cfg), middleware.RequireRoles(constants.ROLE_SUPERVISOR, constants.ROLE_ADMIN))
	{
		adminSupervisorCommonApi.GET("/drivers-by-supervisor", handler.GetAllDriversForSiteHandler(pool, false))
		adminSupervisorCommonApi.GET("/drivers-by-site/:id", handler.GetAllDriversForSiteHandler(pool, true))
		adminSupervisorCommonApi.POST("/create-slot", handler.CreateSlotHandler(pool))
		adminSupervisorCommonApi.PATCH("/update-slot", handler.UpdateSlotHandler(pool))
	}

	bookingApi := router.Group("api/bookings")
	bookingApi.Use(middleware.AuthMiddleware(pool, cfg), middleware.RequireRoles(constants.ROLE_CUSTOMER, constants.ROLE_SUPERVISOR))
	{
		bookingApi.POST("/create-booking", handler.CreateBookingHandler(pool, razorpayConfig))
		bookingApi.POST("/gmc-payment/", handler.CreateGMCPaymentHandler(pool, razorpayConfig))
	}

	ridesApi := router.Group("/api/rides")
	ridesApi.Use(middleware.AuthMiddleware(pool, cfg))

	rideOperations := ridesApi.Group("")
	rideOperations.Use(middleware.RequireRoles(constants.ROLE_DRIVER, constants.ROLE_SUPERVISOR))
	{
		rideOperations.POST("/start-ride", handler.StartRideHandler(pool))
		rideOperations.PATCH("/update-ride", handler.UpdateRideHandler(pool))
	}

	rideOperationsDriver := rideOperations.Group("")
	rideOperationsDriver.Use(middleware.RequireRoles(constants.ROLE_DRIVER))
	{
		rideOperationsDriver.PATCH("/accept-pick-request", handler.AcceptPickDropRequestHandler(pool))
		rideOperationsDriver.PATCH("/accept-drop-request", handler.AcceptPickDropRequestHandler(pool))
		rideOperationsDriver.GET("/get-available-rides/:id", handler.GetDriverRidesHandler(pool))
	}

	rideManagement := ridesApi.Group("")
	rideManagement.Use(middleware.RequireRoles(constants.ROLE_CUSTOMER, constants.ROLE_SUPERVISOR, constants.ROLE_ADMIN))
	{
		rideManagement.GET("/get-ride-timeline/:id", handler.RideTimelineHandler(pool))
		rideManagement.POST("/request-gmc", handler.RequestGMCHandler(pool))
	}

	rideOperationsCustomer := ridesApi.Group("")
	rideOperationsCustomer.Use(middleware.RequireRoles(constants.ROLE_CUSTOMER))
	{
		rideOperationsCustomer.POST("/ride-feedback", handler.AddRideFeedbackHandler(pool))
	}

	paymentsApi := router.Group("/api/payments")
	paymentsApi.Use(middleware.AuthMiddleware(pool, cfg), middleware.RequireRoles(constants.ROLE_CUSTOMER))
	{
		paymentsApi.POST("/verify-payment", handler.StartRideHandler(pool))
	}
	paymentsInternalApi := router.Group("/internal")
	{
		paymentsInternalApi.POST("/webhook/razorpay", handler.RazorpayWebhookHandler(pool, razorpayConfig))
	}
	// customerSupervisorCommonApi := router.Group("api/review")
	// customerSupervisorCommonApi.Use(middleware.AuthMiddleware(pool, cfg), middleware.RequireRoles(constants.ROLE_SUPERVISOR, constants.ROLE_CUSTOMER))
	// {
	// 	customerSupervisorCommonApi.POST("/driver-review", handler.AdminUpdateUserHandler(pool))
	// }
}
