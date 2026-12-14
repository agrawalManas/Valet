package handler

import (
	"agrawalManas/Valet/internal/config"
	"agrawalManas/Valet/internal/dto"
	"agrawalManas/Valet/internal/service"
	"encoding/json"
	"io"
	"log"
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/jackc/pgx/v5/pgxpool"
)

func RazorpayWebhookHandler(pool *pgxpool.Pool, razorpayConfig *config.RazorpayConfig) gin.HandlerFunc {
	return func(c *gin.Context) {
		// Read the original request body.
		const maxBodySize = 1 << 20 // 1 MB

		body, err := io.ReadAll(
			io.LimitReader(c.Request.Body, maxBodySize+1),
		)

		if err != nil {
			c.AbortWithStatus(http.StatusBadRequest)
			return
		}

		if len(body) == 0 || len(body) > maxBodySize {
			c.AbortWithStatus(http.StatusBadRequest)
			return
		}

		// Read Razorpay headers.
		signature := c.GetHeader("X-Razorpay-Signature")
		eventID := c.GetHeader("x-razorpay-event-id")

		if signature == "" || eventID == "" {
			log.Print("Invalid webhook headers: signature/eventId")
			c.AbortWithStatus(http.StatusBadRequest)
			return
		}

		// Verify webhook signature.
		isValid := service.VerifyRazorpayWebhookSignature(
			body,
			signature,
			razorpayConfig.WebhookSecret,
		)

		if !isValid {
			log.Print("Invalid webhook signature")
			c.AbortWithStatus(http.StatusUnauthorized)
			return
		}

		// Parse the verified payload.
		var webhook dto.RazorpayWebhookRequest

		if err := json.Unmarshal(body, &webhook); err != nil {
			c.AbortWithStatus(http.StatusBadRequest)
			return
		}

		if webhook.Entity != "event" || webhook.Event == "" {
			log.Print("Invalid webhook entity/event")
			c.AbortWithStatus(http.StatusBadRequest)
			return
		}

		err = service.RegisterRazorpayWebhook(pool, eventID, body, webhook)
		if err != nil {
			c.AbortWithStatus(http.StatusInternalServerError)
			return
		}

		c.Status(http.StatusOK)
	}
}
