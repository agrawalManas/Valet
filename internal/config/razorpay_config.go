package config

import (
	"errors"
	"os"

	"github.com/razorpay/razorpay-go"
)

type RazorpayConfig struct {
	KeyID         string
	KeySecret     string
	WebhookSecret string
	PaymentFlow   string
	Client        *razorpay.Client
}

func LoadRazorpayConfig() (*RazorpayConfig, error) {
	keyId := "rzp_test_U6LKubm7pdD1Hg"
	keySecret := "cYhlZ4pmkekwmhPud1iGw145"
	// keyId := os.Getenv("RAZORPAY_KEY_ID")
	// keySecret := os.Getenv("RAZORPAY_KEY_SECRET")

	if keyId == "" {
		return nil, errors.New("Razorpay Key Id is missing from configuration")
	}
	if keySecret == "" {
		return nil, errors.New("Razorpay Key Secret is missing from configuration")
	}

	client := razorpay.NewClient(keyId, keySecret)

	config := RazorpayConfig{
		KeyID:         keyId,
		KeySecret:     keySecret,
		WebhookSecret: "yjN2xHH3Wwr677",
		// WebhookSecret: os.Getenv("RAZORPAY_WEBHOOK_SECRET"),
		PaymentFlow: os.Getenv("PAYMENT_FLOW"),
		Client:      client,
	}

	return &config, nil
}
