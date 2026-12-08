package service

import (
	"agrawalManas/Valet/internal/config"
	"agrawalManas/Valet/internal/constants"
	"agrawalManas/Valet/internal/models"
	"agrawalManas/Valet/internal/repository"
	CustomUtils "agrawalManas/Valet/pkg/utils"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"

	"github.com/jackc/pgx/v5/pgxpool"
	razorpay "github.com/razorpay/razorpay-go"
)

type RazorpayPaymentLinkResponse struct {
	ID       string
	ShortURL string
	Status   string
}

func createOrder(amount int64, receipt string, razorpayClient *razorpay.Client) (map[string]interface{}, error) {

	data := map[string]interface{}{
		"amount":   amount,
		"currency": "INR",
		"receipt":  receipt,
	}

	response, err := razorpayClient.Order.Create(data, nil)
	if err != nil {
		return nil, err
	}

	return response, nil
}

func createPaymentLink(amount int64, referenceId, description string, razorpayClient *razorpay.Client) (*RazorpayPaymentLinkResponse, error) {

	if amount <= 0 {
		return nil, CustomUtils.Invalid("invalid payment amount")
	}

	if referenceId == "" {
		return nil, CustomUtils.Invalid("payment reference id is required")
	}

	data := map[string]interface{}{
		"amount":         amount,
		"currency":       "INR",
		"accept_partial": false,
		"reference_id":   referenceId,
		"description":    description,
		"notify": map[string]interface{}{
			"sms":   false,
			"email": false,
		},
		"reminder_enable": false,
	}

	// Add customer details when available.
	// if req.CustomerName != "" ||
	// 	req.CustomerContact != "" ||
	// 	req.CustomerEmail != "" {

	// 	data["customer"] = map[string]interface{}{
	// 		"name":    req.CustomerName,
	// 		"contact": req.CustomerContact,
	// 		"email":   req.CustomerEmail,
	// 	}
	// }

	response, err := razorpayClient.PaymentLink.Create(data, nil)
	if err != nil {
		return nil, CustomUtils.Invalid("failed to create razorpay payment link: " + err.Error())
	}

	linkID, ok := response["id"].(string)
	if !ok || linkID == "" {
		return nil, CustomUtils.Invalid("razorpay returned an invalid payment link id")
	}

	shortURL, ok := response["short_url"].(string)
	if !ok || shortURL == "" {
		return nil, CustomUtils.Invalid("razorpay returned an invalid payment link url")
	}

	status, _ := response["status"].(string)

	return &RazorpayPaymentLinkResponse{
		ID:       linkID,
		ShortURL: shortURL,
		Status:   status,
	}, nil
}

func InitiatePayment(razorpayConfig *config.RazorpayConfig, pool *pgxpool.Pool, bookingId string, amount float64) (*models.Payment, error) {
	var updatedPayment *models.Payment
	var err error

	amountInPaise, err := CustomUtils.ConvertRupeesToPaise(amount)
	if err != nil {
		return nil, err
	}

	payment, err := repository.CreatePayment(pool, bookingId, int(amountInPaise))
	if err != nil {
		return nil, err
	}

	switch razorpayConfig.PaymentFlow {

	case constants.PAYMENT_FLOW_PAYMENT_LINK:
		link, err := createPaymentLink(payment.Amount, payment.Id, "Valet Booking", razorpayConfig.Client)
		if err != nil {
			return nil, err
		}

		updatedPayment, err = repository.UpdatePayment(pool, payment.Id, nil, nil, &link.ID, &link.ShortURL)
		if err != nil {
			return nil, err
		}
	case constants.PAYMENT_FLOW_CHECKOUT:
		order, err := createOrder(payment.Amount, payment.Id, razorpayConfig.Client)
		if err != nil {
			return nil, err
		}

		orderID, ok := order["id"].(string)
		if !ok || orderID == "" {
			return nil, CustomUtils.Invalid("invalid razorpay order response")
		}

		updatedPayment, err = repository.UpdatePayment(pool, payment.Id, &orderID, nil, nil, nil)
		if err != nil {
			return nil, err
		}
	default:
		return nil, CustomUtils.Invalid("unsupported payment flow")
	}
	return updatedPayment, nil
}

func VerifyRazorpayWebhookSignature(body []byte, signature string, secret string) bool {

	if len(body) == 0 || signature == "" || secret == "" {
		return false
	}

	receivedSignature, err := hex.DecodeString(signature)
	if err != nil {
		return false
	}

	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write(body)

	expectedSignature := mac.Sum(nil)

	return hmac.Equal(expectedSignature, receivedSignature)
}
