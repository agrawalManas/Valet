package dto

type RazorpayWebhookRequest struct {
	AccountID string   `json:"account_id"`
	Contains  []string `json:"contains"`
	CreatedAt int64    `json:"created_at"`
	Entity    string   `json:"entity"`
	Event     string   `json:"event"`

	Payload struct {
		PaymentLink struct {
			Entity *RazorpayPaymentLinkEntity `json:"entity"`
		} `json:"payment_link"`

		Payment struct {
			Entity *RazorpayPaymentEntity `json:"entity"`
		} `json:"payment"`

		Order struct {
			Entity *RazorpayOrderEntity `json:"entity"`
		} `json:"order"`
	} `json:"payload"`
}

type RazorpayPaymentLinkEntity struct {
	ID            string `json:"id"`
	ReferenceID   string `json:"reference_id"`
	OrderID       string `json:"order_id"`
	Amount        int64  `json:"amount"`
	AmountPaid    int64  `json:"amount_paid"`
	Currency      string `json:"currency"`
	Status        string `json:"status"`
	AcceptPartial bool   `json:"accept_partial"`
	ExpireBy      int64  `json:"expire_by"`
	ExpiredAt     int64  `json:"expired_at"`
	CancelledAt   int64  `json:"cancelled_at"`
}

type RazorpayPaymentEntity struct {
	ID             string `json:"id"`
	OrderID        string `json:"order_id"`
	Amount         int64  `json:"amount"`
	AmountRefunded int64  `json:"amount_refunded"`
	Currency       string `json:"currency"`
	Status         string `json:"status"`
	Method         string `json:"method"`
	Captured       bool   `json:"captured"`
	CreatedAt      int64  `json:"created_at"`
	ReferenceId    string `json:"reference_id"`
}

type RazorpayOrderEntity struct {
	ID             string `json:"id"`
	Receipt        string `json:"receipt"`
	Amount         int64  `json:"amount"`
	AmountPaid     int64  `json:"amount_paid"`
	AmountDue      int64  `json:"amount_due"`
	Currency       string `json:"currency"`
	Status         string `json:"status"`
	Attempts       int    `json:"attempts"`
	PartialPayment bool   `json:"partial_payment"`
	CreatedAt      int64  `json:"created_at"`
	UpdatedAt      int64  `json:"updated_at"`
}
