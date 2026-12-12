package constants

const DOBLayout = "2006-01-02"

// ---------Roles
const (
	ROLE_CUSTOMER   = "CUSTOMER"
	ROLE_DRIVER     = "DRIVER"
	ROLE_SUPERVISOR = "SUPERVISOR"
	ROLE_ADMIN      = "ADMIN"
	ROLE_SYSTEM     = "SYSTEM"
)

// ----------Auth-Middleware
const (
	CLAIM_USER_ID   = "user_id"
	CLAIM_USER_ROLE = "user_role"
	CLAIM_IS_ACTIVE = "is_active"
	CLAIM_EXP       = "exp"
	CTX_AUTH_USER   = "auth_user"

	FAILED_TO_GENERATE_TOKEN  = "Cannot get the token at the moment"
	NO_AUTH_HEADER            = "No authorization header found"
	MALFORMED_TOKEN           = "Malformed token"
	UNEXPECTED_SIGNING_METHOD = "Unexpected Signing Method"
	NO_TOKEN_CLAIMS_FOUND     = "No token claims found"
	INVALID_TOKEN_CLAIM       = "Invalid token claim"
)

// -------------Response-Fields
const (
	RESPONSE_STATUS_FAILED  = "FAILED"
	RESPONSE_STATUS_SUCCESS = "SUCCESS"
)

// --------------Auth-Related-Errors
const (
	INVALID_MOBILE_NUMBER = "Please Provide a valid 10 digit mobile number"
	INVALID_OTP           = "Invalid OTP"
)

// ---------------User-Related-Errors
const (
	USER_EXISTS              = "User with mobile number already exist"
	NO_USER_WITH_TOKEN       = "Couldn't find the user associated with this token"
	USER_INACTIVE            = "User inactive"
	NO_USER_ROLE             = "User does not have a defined role"
	NO_PERMISSION            = "You do not have permission(s) to perform this action"
	CANNOT_MODIFY_OWN_ACCESS = "Cannot modify own access"
)

// -----------------Error-Message
const (
	SOMETHING_WENT_WRONG = "Oops, Something went wrong"
	INVALID_REQUEST_BODY = "Provide a valid request body"
	INVALID_USER_ID      = "Provide valid user id"
	USER_NOT_FOUND       = "User not found"
	UNAUTHORIZED         = "Unauthorized"
	FORBIDDEN            = "Forbidden"
	TOKEN_EXPIRED        = "Token Expired"
	SITE_ID              = "site id"
	SUPERVISOR_ID        = "supervisor id"
	INVALID              = "Invalid"
	QUERY_PARAMS         = "Query Params"
	NOT_FOUND            = "Not Found"
	MALFORMED_REQUEST    = "Malformed Request"
)

// --------------File-Related-Constants
const (
	FILE_VISIBILITY_PRIVATE      = "PRIVATE"
	FILE_VISIBILITY_PUBLIC       = "PUBLIC"
	TOTAL_FILE_SIZE_LIMIT_EXCEED = "Total file upload limit is 50MB/request"
	FILE_LENGTH_EXCEED           = "Total no. of files in a request should be less than 10"
	REQUIRE_AT_LEAST_ONE_FILE    = "Please add at least one file to upload"
	INVALID_FORM_DATA            = "Invalid form data"
	FILE_KIND_IMAGE              = "IMAGE"
	FILE_KIND_FILE               = "FILE"
)

// ----------------Driver-Related-Constants
const (
	DRIVER_STATUS_AVAILABLE = "AVAILABLE"
	DRIVER_STATUS_ON_DUTY   = "ON_DUTY"
	DRIVER_STATUS_OFF_DUTY  = "OFF_DUTY"
	DRIVER_STATUS_SUSPENDED = "SUSPENDED"
	DRIVER_STATUS_INACTIVE  = "INACTIVE"
)

// ---------------KYC-Related-Constants
const (
	KYC_STATUS_PENDING   = "PENDING"
	KYC_STATUS_SUBMITTED = "SUBMITTED"
	KYC_STATUS_VERIFIED  = "VERIFIED"
	KYC_STATUS_REJECTED  = "REJECTED"
)

// -------------Booing-Type
const (
	BOOKING_TYPE_PREPAID = "PREPAID"
	BOOKING_TYPE_GMC     = "GMC"
)

const (
	BOOKING_MODE_B2B = "B2B"
	BOOKING_MODE_B2C = "B2C"
)

// ---------------Payment-Methods
const (
	PAYMENT_METHOD_CASH        = "CASH"
	PAYMENT_METHOD_UPI         = "UPI"
	PAYMENT_METHOD_CARD        = "CARD"
	PAYMENT_METHOD_NET_BANKING = "NET BANKING"
)

// -----------------Payment-Status
const (
	PAYMENT_STATUS_NOT_REQUIRED         = "NOT_REQUIRED"
	PAYMENT_STATUS_PENDING              = "PENDING"
	PAYMENT_STATUS_PAID                 = "PAID"
	PAYMENT_STATUS_FAILED               = "FAILED"
	PAYMENT_STATUS_REFUNDED             = "REFUNDED"
	PAYMENT_STATUS_CREATED              = "CREATED"
	PAYMENT_STATUS_ORDER_CREATED        = "ORDER_CREATED"
	PAYMENT_STATUS_PAYMENT_LINK_CREATED = "PAYMENT_LINK_CREATED"
	PAYMENT_STATUS_AUTHORIZED           = "AUTHORIZED"
	PAYMENT_STATUS_CAPTURED             = "CAPTURED"
)

// -------------------Booking-Status
const (
	BOOKING_STATUS_DRAFT     = "DRAFT"
	BOOKING_STATUS_SCHEDULED = "SCHEDULED"
	BOOKING_STATUS_ACTIVE    = "ACTIVE"
	BOOKING_STATUS_COMPLETED = "COMPLETED"
	BOOKING_STATUS_CANCELLED = "CANCELLED"
	BOOKING_STATUS_NO_SHOW   = "NO_SHOW"
)

// -------------------Ride-Status
const (
	RIDE_STATUS_REQUESTED      = "REQUESTED"
	RIDE_STATUS_PICK_ASSIGNED  = "PICK_ASSIGNED"
	RIDE_STATUS_PICK_COMPLETED = "PICK_COMPLETED"
	RIDE_STATUS_PARKED         = "PARKED"
	RIDE_STATUS_GMC_REQUESTED  = "GMC_REQUESTED"
	RIDE_STATUS_DROP_ASSIGNED  = "DROP_ASSIGNED"
	RIDE_STATUS_DROP_ENROUTE   = "DROP_ENROUTE"
	RIDE_STATUS_DROP_COMPLETED = "DROP_COMPLETED"
	RIDE_STATUS_KEY_RETURNED   = "KEY_RETURNED"
	RIDE_STATUS_COMPLETED      = "COMPLETED"
	RIDE_STATUS_CANCELED       = "CANCELED"
)

// ------------------Payment-Flow
const (
	PAYMENT_FLOW_CHECKOUT     = "CUSTOMER_CHECKOUT"
	PAYMENT_FLOW_PAYMENT_LINK = "PAYMENT_LINK"
)

// --------------Payment-Gateway
const (
	PAYMENT_GATEWAY_RAZORPAY = "RAZORPAY"
)
