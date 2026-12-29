--
-- PostgreSQL database dump
--

\restrict p2g3dxmdeHlQluScqSeWIga0J1VWcbgVEG9m6eClQz0GMG4cf3yEnmXu8NR39ga

-- Dumped from database version 18.6 (Homebrew)
-- Dumped by pg_dump version 18.6 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: bookings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bookings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    created_by uuid NOT NULL,
    site_id uuid NOT NULL,
    slot_id uuid,
    vehicle_number character varying(12) NOT NULL,
    vehicle_name character varying(255) NOT NULL,
    for_date date NOT NULL,
    status character varying(20) DEFAULT 'SCHEDULED'::character varying NOT NULL,
    booking_type character varying(10) NOT NULL,
    booking_mode character varying(10) NOT NULL,
    payment_method character varying(15),
    payment_status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    cancelled_at timestamp with time zone,
    cancel_reason text,
    valet_amount numeric(10,2) NOT NULL,
    insurance_opted boolean DEFAULT false NOT NULL,
    insurance_amount numeric(10,2) DEFAULT 0 NOT NULL,
    taxes numeric(10,2) DEFAULT 0 NOT NULL,
    total_amount numeric(12,2) GENERATED ALWAYS AS (((valet_amount + insurance_amount) + taxes)) STORED,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bookings_amounts CHECK (((valet_amount >= (0)::numeric) AND (insurance_amount >= (0)::numeric) AND (taxes >= (0)::numeric))),
    CONSTRAINT chk_bookings_cancelled CHECK ((((status)::text = 'CANCELLED'::text) = (cancelled_at IS NOT NULL))),
    CONSTRAINT chk_bookings_insurance CHECK (((insurance_opted AND (insurance_amount > (0)::numeric)) OR ((NOT insurance_opted) AND (insurance_amount = (0)::numeric)))),
    CONSTRAINT chk_bookings_method CHECK (((payment_method IS NULL) OR ((payment_method)::text = ANY ((ARRAY['CASH'::character varying, 'UPI'::character varying, 'CARD'::character varying, 'NET BANKING'::character varying])::text[])))),
    CONSTRAINT chk_bookings_mode CHECK (((booking_mode)::text = ANY ((ARRAY['B2B'::character varying, 'B2C'::character varying])::text[]))),
    CONSTRAINT chk_bookings_pay_status CHECK (((payment_status)::text = ANY ((ARRAY['NOT_REQUIRED'::character varying, 'PENDING'::character varying, 'PAID'::character varying, 'FAILED'::character varying, 'REFUNDED'::character varying])::text[]))),
    CONSTRAINT chk_bookings_payment CHECK (((((booking_type)::text = 'PREPAID'::text) AND ((((status)::text = 'DRAFT'::text) AND (payment_method IS NULL) AND ((payment_status)::text = ANY ((ARRAY['PENDING'::character varying, 'FAILED'::character varying])::text[]))) OR (((status)::text <> 'DRAFT'::text) AND (payment_method IS NOT NULL) AND ((payment_status)::text = ANY ((ARRAY['PAID'::character varying, 'REFUNDED'::character varying])::text[]))))) OR (((booking_type)::text = 'GMC'::text) AND (payment_method IS NULL) AND ((payment_status)::text = ANY ((ARRAY['PENDING'::character varying, 'PAID'::character varying, 'NOT_REQUIRED'::character varying])::text[]))))),
    CONSTRAINT chk_bookings_slot CHECK ((((status)::text <> 'SCHEDULED'::text) OR (slot_id IS NOT NULL))),
    CONSTRAINT chk_bookings_status CHECK (((status)::text = ANY ((ARRAY['DRAFT'::character varying, 'SCHEDULED'::character varying, 'ACTIVE'::character varying, 'COMPLETED'::character varying, 'CANCELLED'::character varying, 'NO_SHOW'::character varying])::text[]))),
    CONSTRAINT chk_bookings_type CHECK (((booking_type)::text = ANY ((ARRAY['PREPAID'::character varying, 'GMC'::character varying])::text[]))),
    CONSTRAINT chk_bookings_vehicle CHECK (((vehicle_number)::text ~ '^[A-Z0-9]{6,12}$'::text))
);


--
-- Name: driver_reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.driver_reviews (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    driver_id uuid NOT NULL,
    reviewer_id uuid NOT NULL,
    rating numeric(2,1) NOT NULL,
    review text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT driver_reviews_rating_check CHECK (((rating >= (0)::numeric) AND (rating <= (5)::numeric)))
);


--
-- Name: driver_supervisors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.driver_supervisors (
    driver_id uuid NOT NULL,
    supervisor_id uuid NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: drivers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.drivers (
    id uuid NOT NULL,
    site_id uuid NOT NULL,
    created_by uuid NOT NULL,
    shift_start_time time without time zone NOT NULL,
    shift_end_time time without time zone NOT NULL,
    current_status character varying(20) DEFAULT 'INACTIVE'::character varying NOT NULL,
    last_login timestamp with time zone,
    last_logout timestamp with time zone,
    total_tip_earned numeric(12,2) DEFAULT 0 NOT NULL,
    aadhaar_number text,
    aadhaar_url character varying(255),
    pan_number character varying(10),
    pan_url character varying(255),
    driving_license character varying(255),
    driving_license_url character varying(255),
    kyc_status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    driving_experience_years smallint NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    current_supervisor uuid NOT NULL,
    CONSTRAINT drivers_check CHECK ((shift_start_time <> shift_end_time)),
    CONSTRAINT drivers_current_status_check CHECK (((current_status)::text = ANY ((ARRAY['AVAILABLE'::character varying, 'ON_DUTY'::character varying, 'OFF_DUTY'::character varying, 'SUSPENDED'::character varying, 'INACTIVE'::character varying])::text[]))),
    CONSTRAINT drivers_driving_experience_years_check CHECK ((driving_experience_years >= 0)),
    CONSTRAINT drivers_kyc_status_check CHECK (((kyc_status)::text = ANY ((ARRAY['PENDING'::character varying, 'SUBMITTED'::character varying, 'VERIFIED'::character varying, 'REJECTED'::character varying])::text[]))),
    CONSTRAINT drivers_total_tip_earned_check CHECK ((total_tip_earned >= (0)::numeric))
);


--
-- Name: files; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.files (
    id integer NOT NULL,
    storage_key text NOT NULL,
    original_name character varying(255) NOT NULL,
    content_type character varying(100) NOT NULL,
    size_bytes bigint NOT NULL,
    kind character varying(10) NOT NULL,
    visibility character varying(10) NOT NULL,
    url character varying(255) NOT NULL,
    uploaded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT files_kind_check CHECK (((kind)::text = ANY ((ARRAY['IMAGE'::character varying, 'FILE'::character varying])::text[]))),
    CONSTRAINT files_size_bytes_check CHECK ((size_bytes > 0)),
    CONSTRAINT files_visibility_check CHECK (((visibility)::text = ANY ((ARRAY['PUBLIC'::character varying, 'PRIVATE'::character varying])::text[])))
);


--
-- Name: files_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.files_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: files_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.files_id_seq OWNED BY public.files.id;


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    booking_id uuid NOT NULL,
    gateway character varying(20) DEFAULT 'RAZORPAY'::character varying NOT NULL,
    gateway_order_id character varying(100),
    gateway_payment_id character varying(100),
    gateway_payment_link_id character varying(100),
    gateway_payment_link_url character varying(255),
    amount bigint NOT NULL,
    currency character varying(3) DEFAULT 'INR'::character varying NOT NULL,
    payment_method character varying(20),
    status character varying(20) DEFAULT 'CREATED'::character varying NOT NULL,
    attempt_number integer DEFAULT 1 NOT NULL,
    failure_code text,
    failure_description text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    paid_at timestamp with time zone,
    CONSTRAINT payments_amount_check CHECK ((amount > 0)),
    CONSTRAINT payments_status_check CHECK (((status)::text = ANY ((ARRAY['CREATED'::character varying, 'ORDER_CREATED'::character varying, 'PAYMENT_LINK_CREATED'::character varying, 'AUTHORIZED'::character varying, 'CAPTURED'::character varying, 'FAILED'::character varying, 'REFUNDED'::character varying])::text[])))
);


--
-- Name: ride_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ride_history (
    sno integer NOT NULL,
    ride_id uuid NOT NULL,
    from_status character varying(20),
    to_status character varying(20) NOT NULL,
    actor_id uuid,
    actor_role character varying(20),
    driver_id uuid,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_ride_history_from CHECK (((from_status IS NULL) OR ((from_status)::text = ANY ((ARRAY['REQUESTED'::character varying, 'PICK_ASSIGNED'::character varying, 'PICK_COMPLETED'::character varying, 'PARKED'::character varying, 'GMC_REQUESTED'::character varying, 'DROP_ASSIGNED'::character varying, 'DROP_ENROUTE'::character varying, 'DROP_COMPLETED'::character varying, 'KEY_RETURNED'::character varying, 'RIDE_FEEDBACK'::character varying, 'COMPLETED'::character varying, 'CANCELLED'::character varying])::text[])))),
    CONSTRAINT chk_ride_history_to CHECK (((to_status)::text = ANY ((ARRAY['REQUESTED'::character varying, 'PICK_ASSIGNED'::character varying, 'PICK_COMPLETED'::character varying, 'PARKED'::character varying, 'GMC_REQUESTED'::character varying, 'DROP_ASSIGNED'::character varying, 'DROP_ENROUTE'::character varying, 'DROP_COMPLETED'::character varying, 'KEY_RETURNED'::character varying, 'RIDE_FEEDBACK'::character varying, 'COMPLETED'::character varying, 'CANCELLED'::character varying])::text[])))
);


--
-- Name: ride_history_sno_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ride_history_sno_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ride_history_sno_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ride_history_sno_seq OWNED BY public.ride_history.sno;


--
-- Name: ride_reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ride_reviews (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    reviewer_id uuid NOT NULL,
    rating numeric(2,1) NOT NULL,
    review text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    ride_id uuid NOT NULL,
    CONSTRAINT ride_reviews_rating_check CHECK (((rating >= (0)::numeric) AND (rating <= (5)::numeric)))
);


--
-- Name: rides; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rides (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    booking_id uuid NOT NULL,
    site_id uuid,
    ride_status character varying(20) DEFAULT 'REQUESTED'::character varying NOT NULL,
    created_by uuid NOT NULL,
    pick_driver_id uuid,
    drop_driver_id uuid,
    supervisor_id uuid,
    pick_review_id uuid,
    drop_review_id uuid,
    ride_review_id uuid,
    parking_location character varying(50),
    parked_car_images text[],
    otp smallint NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_rides_status CHECK (((ride_status)::text = ANY ((ARRAY['REQUESTED'::character varying, 'PICK_ASSIGNED'::character varying, 'PICK_COMPLETED'::character varying, 'PARKED'::character varying, 'GMC_REQUESTED'::character varying, 'DROP_ASSIGNED'::character varying, 'DROP_ENROUTE'::character varying, 'DROP_COMPLETED'::character varying, 'KEY_RETURNED'::character varying, 'RIDE_FEEDBACK'::character varying, 'COMPLETED'::character varying, 'CANCELLED'::character varying])::text[])))
);


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version bigint NOT NULL,
    dirty boolean NOT NULL
);


--
-- Name: sites; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sites (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    site_name character varying(255) NOT NULL,
    is_booking_allowed boolean NOT NULL,
    parking_type character varying(20) NOT NULL,
    total_capacity integer NOT NULL,
    driver_count integer DEFAULT 0 NOT NULL,
    site_opening_time timestamp with time zone NOT NULL,
    site_closing_time timestamp with time zone NOT NULL,
    valet_fee numeric(10,2) DEFAULT 0 NOT NULL,
    site_images text[],
    pin_code character varying(6) NOT NULL,
    city character varying(100) NOT NULL,
    state character varying(100) NOT NULL,
    address_line_1 character varying(255) NOT NULL,
    address_line_2 character varying(255),
    site_coordinates text,
    supervisor_id uuid NOT NULL,
    insurance_add_on_allowed boolean NOT NULL,
    insurance_add_on_price numeric(10,2),
    tipping_allowed boolean NOT NULL,
    tipping_amount numeric(10,2)[],
    pick_tipping_allowed boolean,
    drop_tipping_allowed boolean,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT chk_sites_capacity CHECK ((total_capacity >= 1)),
    CONSTRAINT chk_sites_drivers CHECK ((driver_count >= 0)),
    CONSTRAINT chk_sites_hours CHECK ((site_opening_time < site_closing_time)),
    CONSTRAINT chk_sites_insurance CHECK ((((NOT insurance_add_on_allowed) OR (insurance_add_on_price IS NOT NULL)) AND ((insurance_add_on_price IS NULL) OR (insurance_add_on_price > (0)::numeric)))),
    CONSTRAINT chk_sites_parking_type CHECK (((parking_type)::text = ANY ((ARRAY['BASEMENT'::character varying, 'GROUND'::character varying, 'OTHER'::character varying])::text[]))),
    CONSTRAINT chk_sites_pin_code CHECK (((pin_code)::text ~ '^[0-9]{6}$'::text)),
    CONSTRAINT chk_sites_tipping CHECK ((((NOT tipping_allowed) OR (tipping_amount IS NOT NULL)) AND ((tipping_amount IS NULL) OR (((cardinality(tipping_amount) >= 1) AND (cardinality(tipping_amount) <= 10)) AND ((0)::numeric < ALL (tipping_amount)))))),
    CONSTRAINT chk_sites_valet_fee CHECK ((valet_fee >= (0)::numeric))
);


--
-- Name: slots; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.slots (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    site_id uuid,
    is_open boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_slot_time CHECK ((start_time < end_time))
);


--
-- Name: user_access_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_access_audit (
    id integer NOT NULL,
    user_id uuid NOT NULL,
    changed_by uuid NOT NULL,
    old_role character varying(255),
    new_role character varying(255),
    old_is_active boolean,
    new_is_active boolean,
    reason text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_audit_new_role CHECK (((new_role)::text = ANY ((ARRAY['CUSTOMER'::character varying, 'DRIVER'::character varying, 'SUPERVISOR'::character varying, 'ADMIN'::character varying])::text[]))),
    CONSTRAINT chk_audit_old_role CHECK (((old_role)::text = ANY ((ARRAY['CUSTOMER'::character varying, 'DRIVER'::character varying, 'SUPERVISOR'::character varying, 'ADMIN'::character varying])::text[])))
);


--
-- Name: user_access_audit_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_access_audit_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_access_audit_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_access_audit_id_seq OWNED BY public.user_access_audit.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    full_name character varying(255),
    email character varying(255),
    mobile_number character varying(10) NOT NULL,
    role character varying(255) NOT NULL,
    is_active boolean DEFAULT true,
    dob date,
    gender character varying(10),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT users_gender_check CHECK (((gender)::text = ANY ((ARRAY['MALE'::character varying, 'FEMALE'::character varying, 'OTHER'::character varying])::text[]))),
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['CUSTOMER'::character varying, 'SUPERVISOR'::character varying, 'DRIVER'::character varying, 'ADMIN'::character varying])::text[])))
);


--
-- Name: webhook_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.webhook_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    gateway character varying(20) NOT NULL,
    gateway_event_id character varying(100) NOT NULL,
    event_type character varying(100) NOT NULL,
    payment_id uuid,
    payload jsonb NOT NULL,
    status character varying(20) DEFAULT 'RECEIVED'::character varying NOT NULL,
    processing_error text,
    received_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    processed_at timestamp with time zone,
    CONSTRAINT webhook_events_status_check CHECK (((status)::text = ANY ((ARRAY['RECEIVED'::character varying, 'PROCESSED'::character varying, 'IGNORED'::character varying])::text[])))
);


--
-- Name: files id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.files ALTER COLUMN id SET DEFAULT nextval('public.files_id_seq'::regclass);


--
-- Name: ride_history sno; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_history ALTER COLUMN sno SET DEFAULT nextval('public.ride_history_sno_seq'::regclass);


--
-- Name: user_access_audit id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_access_audit ALTER COLUMN id SET DEFAULT nextval('public.user_access_audit_id_seq'::regclass);


--
-- Data for Name: bookings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bookings (id, user_id, created_by, site_id, slot_id, vehicle_number, vehicle_name, for_date, status, booking_type, booking_mode, payment_method, payment_status, cancelled_at, cancel_reason, valet_amount, insurance_opted, insurance_amount, taxes, created_at, updated_at) FROM stdin;
f86b24b2-8a1e-4bfd-9231-ef369bd35255	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5850	Honda City	2026-12-11	SCHEDULED	PREPAID	B2C	CARD	PAID	\N	\N	150.00	t	49.00	35.82	2026-12-11 15:53:51.051548+05:30	2026-12-11 15:54:39.764002+05:30
ce503c8b-87af-4d20-b456-200f1754068a	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5851	Honda City	2026-12-11	DRAFT	PREPAID	B2C	\N	PENDING	\N	\N	150.00	t	49.00	35.82	2026-12-11 19:47:06.95329+05:30	2026-12-11 19:47:06.95329+05:30
1a456314-aafb-4f0c-be64-cc331b15a7d5	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5851	Honda City	2026-12-11	DRAFT	PREPAID	B2C	\N	PENDING	\N	\N	150.00	t	49.00	35.82	2026-12-11 19:48:02.027568+05:30	2026-12-11 19:48:02.027568+05:30
9fc2a88b-ceb7-4771-975d-ab636874197e	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5851	Honda City	2026-12-11	DRAFT	PREPAID	B2C	\N	PENDING	\N	\N	150.00	t	49.00	35.82	2026-12-11 19:50:03.353572+05:30	2026-12-11 19:50:03.353572+05:30
139ce3fa-1f9c-474f-aa55-2908428ff0f9	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	acc7b086-489e-422c-9eb3-95c82da7ca50	MP09CG5854	Honda City	2026-11-22	COMPLETED	PREPAID	B2C	UPI	PAID	\N	\N	150.00	t	49.00	35.82	2026-11-22 17:09:47.86789+05:30	2026-11-22 23:19:34.68355+05:30
60b7c84f-9d4a-4ef8-978b-7b9a69d018f8	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5851	Honda City	2026-12-11	DRAFT	PREPAID	B2C	\N	PENDING	\N	\N	150.00	t	49.00	35.82	2026-12-11 19:57:43.457288+05:30	2026-12-11 19:57:43.457288+05:30
6a80c68b-7820-4a94-ad2a-ba1f0275972f	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5851	Honda City	2026-12-11	DRAFT	PREPAID	B2C	\N	PENDING	\N	\N	150.00	t	49.00	35.82	2026-12-11 20:00:18.055463+05:30	2026-12-11 20:00:18.055463+05:30
6a0f503b-bc7b-4202-b805-a4ebe92b52bc	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	MP09CG5850	Honda City	2026-11-24	COMPLETED	GMC	B2C	\N	PAID	\N	\N	150.00	t	49.00	35.82	2026-11-24 19:57:21.253222+05:30	2026-11-24 21:10:16.495591+05:30
5206c07d-1d77-41cb-9759-d4eb8600f0fd	7a796afb-40b2-4509-877b-3c5233a4a9a0	7a796afb-40b2-4509-877b-3c5233a4a9a0	83413b0d-d101-4412-a725-b18751c242e3	363493e6-5390-460d-bbce-72c3b79d1674	MP09CG5850	Honda City	2026-11-23	COMPLETED	GMC	B2C	\N	PAID	\N	\N	150.00	t	49.00	35.82	2026-11-23 12:15:32.956772+05:30	2026-11-28 22:44:21.65972+05:30
\.


--
-- Data for Name: driver_reviews; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.driver_reviews (id, driver_id, reviewer_id, rating, review, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: driver_supervisors; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.driver_supervisors (driver_id, supervisor_id, assigned_at) FROM stdin;
4739b926-16c6-49b5-9328-9bf0b79c5961	6b7aabe7-59a8-4fe5-9929-da6449c56737	2026-11-05 13:21:56.382253+05:30
4df33fbe-9010-4c61-ab7f-3591a1abda95	dd3b85b5-bf23-4e01-a2a7-871b543d5e3f	2026-11-05 13:14:07.798749+05:30
\.


--
-- Data for Name: drivers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.drivers (id, site_id, created_by, shift_start_time, shift_end_time, current_status, last_login, last_logout, total_tip_earned, aadhaar_number, aadhaar_url, pan_number, pan_url, driving_license, driving_license_url, kyc_status, driving_experience_years, created_at, updated_at, current_supervisor) FROM stdin;
4739b926-16c6-49b5-9328-9bf0b79c5961	83413b0d-d101-4412-a725-b18751c242e3	6b7aabe7-59a8-4fe5-9929-da6449c56737	08:00:00	17:00:00	INACTIVE	\N	\N	0.00	400500113902	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	DLPPA9430K	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	DUMMY_DL	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	VERIFIED	7	2026-11-05 13:21:56.382253+05:30	2026-11-05 13:21:56.382253+05:30	6b7aabe7-59a8-4fe5-9929-da6449c56737
4df33fbe-9010-4c61-ab7f-3591a1abda95	83413b0d-d101-4412-a725-b18751c242e3	6b7aabe7-59a8-4fe5-9929-da6449c56737	08:00:00	17:00:00	ON_DUTY	\N	\N	0.00	400500113902	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	DLPPA9430K	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	DUMMY_DL	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	VERIFIED	7	2026-11-05 13:14:07.798749+05:30	2026-11-07 21:18:12.090821+05:30	dd3b85b5-bf23-4e01-a2a7-871b543d5e3f
\.


--
-- Data for Name: files; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.files (id, storage_key, original_name, content_type, size_bytes, kind, visibility, url, uploaded_by, created_at) FROM stdin;
1	public/images/1471d0ab-e0da-4580-b3ec-4be38d252eb1.jpeg	img 1.jpeg	image/jpeg	137952	IMAGE	PUBLIC	/public/images/1471d0ab-e0da-4580-b3ec-4be38d252eb1.jpeg	747d3461-9343-4a81-93ba-715270b979c1	2026-11-02 14:03:48.693438+05:30
2	public/images/700372be-b786-4c08-bdd7-6da8189ab012.jpeg	img 1.jpeg	image/jpeg	137952	IMAGE	PUBLIC	https://f1a6dd9ab45afbdfb593787c4e513de3.r2.cloudflarestorage.com/public/images/700372be-b786-4c08-bdd7-6da8189ab012.jpeg	747d3461-9343-4a81-93ba-715270b979c1	2026-11-02 14:06:44.570942+05:30
3	public/images/c08f7cfe-29af-43e3-81be-c5ce834fedcb.jpeg	img 1.jpeg	image/jpeg	137952	IMAGE	PUBLIC	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/c08f7cfe-29af-43e3-81be-c5ce834fedcb.jpeg	747d3461-9343-4a81-93ba-715270b979c1	2026-11-02 14:12:28.010064+05:30
4	public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	netc.png	image/png	8612	IMAGE	PUBLIC	https://pub-3a3fef7de98547d5a21532ee199ae69f.r2.dev/public/images/8d9a49ce-4402-4bcf-a423-1c4fc858d8c8.png	747d3461-9343-4a81-93ba-715270b979c1	2026-11-02 14:52:01.056095+05:30
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.payments (id, booking_id, gateway, gateway_order_id, gateway_payment_id, gateway_payment_link_id, gateway_payment_link_url, amount, currency, payment_method, status, attempt_number, failure_code, failure_description, created_at, updated_at, paid_at) FROM stdin;
eb6c6dd0-f2ce-416c-b867-fc84372f962b	f86b24b2-8a1e-4bfd-9231-ef369bd35255	RAZORPAY	\N	pay_UAhnw1DtNU4MWR	plink_UAhnNpSUmBDfVY	https://rzp.io/rzp/7r1giYr	23482	INR	CARD	CAPTURED	1	\N	\N	2026-12-11 15:53:51.086779+05:30	2026-12-11 15:54:39.764002+05:30	2026-12-11 15:54:39.764002+05:30
0124aa2f-8d11-44be-84e2-325b6b4cf95b	ce503c8b-87af-4d20-b456-200f1754068a	RAZORPAY	\N	\N	\N	\N	23482	INR	\N	CREATED	1	\N	\N	2026-12-11 19:47:07.003722+05:30	2026-12-11 19:47:07.003722+05:30	\N
2412a4d2-87dc-464d-85df-46a45a5d93e9	9fc2a88b-ceb7-4771-975d-ab636874197e	RAZORPAY	\N	\N	plink_UAloyFgKzVKBPr	https://rzp.io/rzp/noNhABo	23482	INR	\N	CREATED	1	\N	\N	2026-12-11 19:50:03.364792+05:30	2026-12-11 19:52:46.643891+05:30	\N
76567c3b-accf-44df-90dc-8f3b4286bf16	60b7c84f-9d4a-4ef8-978b-7b9a69d018f8	RAZORPAY	\N	\N	plink_UAlwzYrL9d2RrX	https://rzp.io/rzp/7e1VsdgF	23482	INR	\N	CREATED	1	\N	\N	2026-12-11 19:57:43.492335+05:30	2026-12-11 19:57:44.190135+05:30	\N
41b10807-ee24-46ea-a8c6-4dc7eff4f95f	6a80c68b-7820-4a94-ad2a-ba1f0275972f	RAZORPAY	\N	\N	\N	\N	23482	INR	\N	CREATED	1	\N	\N	2026-12-11 20:00:18.08149+05:30	2026-12-11 20:00:18.08149+05:30	\N
\.


--
-- Data for Name: ride_history; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ride_history (sno, ride_id, from_status, to_status, actor_id, actor_role, driver_id, created_at, updated_at) FROM stdin;
1	1ec1df02-1f6d-455b-bc46-897da6cbda75	\N	REQUESTED	7a796afb-40b2-4509-877b-3c5233a4a9a0	CUSTOMER	\N	2026-11-22 17:26:24.304867+05:30	2026-11-22 17:26:24.304867+05:30
2	1ec1df02-1f6d-455b-bc46-897da6cbda75	REQUESTED	PICK_ASSIGNED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-22 18:03:52.85878+05:30	2026-11-22 18:03:52.85878+05:30
3	1ec1df02-1f6d-455b-bc46-897da6cbda75	PICK_ASSIGNED	PICK_COMPLETED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-22 18:06:59.10886+05:30	2026-11-22 18:06:59.10886+05:30
4	1ec1df02-1f6d-455b-bc46-897da6cbda75	PICK_COMPLETED	PARKED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-22 21:10:02.658232+05:30	2026-11-22 21:10:02.658232+05:30
6	1ec1df02-1f6d-455b-bc46-897da6cbda75	PARKED	GMC_REQUESTED	7a796afb-40b2-4509-877b-3c5233a4a9a0	CUSTOMER	\N	2026-11-22 22:34:06.583897+05:30	2026-11-22 22:34:06.583897+05:30
8	1ec1df02-1f6d-455b-bc46-897da6cbda75	GMC_REQUESTED	DROP_ASSIGNED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	4739b926-16c6-49b5-9328-9bf0b79c5961	2026-11-22 22:45:52.273354+05:30	2026-11-22 22:45:52.273354+05:30
10	1ec1df02-1f6d-455b-bc46-897da6cbda75	DROP_ASSIGNED	DROP_ENROUTE	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-22 23:08:38.782071+05:30	2026-11-22 23:08:38.782071+05:30
11	1ec1df02-1f6d-455b-bc46-897da6cbda75	DROP_ENROUTE	DROP_COMPLETED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-22 23:10:20.739381+05:30	2026-11-22 23:10:20.739381+05:30
18	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	\N	REQUESTED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 12:16:14.539128+05:30	2026-11-23 12:16:14.539128+05:30
19	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	REQUESTED	PICK_ASSIGNED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	4739b926-16c6-49b5-9328-9bf0b79c5961	2026-11-23 12:54:55.118922+05:30	2026-11-23 12:54:55.118922+05:30
21	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	PICK_ASSIGNED	PICK_COMPLETED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 13:16:44.170359+05:30	2026-11-23 13:16:44.170359+05:30
22	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	PICK_COMPLETED	PARKED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 13:17:40.382429+05:30	2026-11-23 13:17:40.382429+05:30
23	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	PARKED	GMC_REQUESTED	7a796afb-40b2-4509-877b-3c5233a4a9a0	CUSTOMER	\N	2026-11-23 15:02:21.34908+05:30	2026-11-23 15:02:21.34908+05:30
24	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	GMC_REQUESTED	DROP_ASSIGNED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	4739b926-16c6-49b5-9328-9bf0b79c5961	2026-11-23 15:04:20.311464+05:30	2026-11-23 15:04:20.311464+05:30
25	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	DROP_ASSIGNED	DROP_ENROUTE	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 15:05:21.960593+05:30	2026-11-23 15:05:21.960593+05:30
26	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	DROP_ENROUTE	DROP_COMPLETED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 15:05:59.445665+05:30	2026-11-23 15:05:59.445665+05:30
31	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	DROP_COMPLETED	KEY_RETURNED	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 16:02:58.670666+05:30	2026-11-23 16:02:58.670666+05:30
32	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	KEY_RETURNED	RIDE_FEEDBACK	4739b926-16c6-49b5-9328-9bf0b79c5961	DRIVER	\N	2026-11-23 16:03:42.723534+05:30	2026-11-23 16:03:42.723534+05:30
33	cc8b590c-c45c-482d-bb11-dee28dd4e71f	\N	REQUESTED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 20:00:45.824766+05:30	2026-11-24 20:00:45.824766+05:30
34	cc8b590c-c45c-482d-bb11-dee28dd4e71f	REQUESTED	PICK_ASSIGNED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	4df33fbe-9010-4c61-ab7f-3591a1abda95	2026-11-24 20:05:54.202416+05:30	2026-11-24 20:05:54.202416+05:30
35	cc8b590c-c45c-482d-bb11-dee28dd4e71f	PICK_ASSIGNED	PICK_COMPLETED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 20:07:29.543526+05:30	2026-11-24 20:07:29.543526+05:30
36	cc8b590c-c45c-482d-bb11-dee28dd4e71f	PICK_COMPLETED	PARKED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 20:07:56.231425+05:30	2026-11-24 20:07:56.231425+05:30
37	cc8b590c-c45c-482d-bb11-dee28dd4e71f	PARKED	GMC_REQUESTED	7a796afb-40b2-4509-877b-3c5233a4a9a0	CUSTOMER	\N	2026-11-24 20:22:25.777241+05:30	2026-11-24 20:22:25.777241+05:30
38	cc8b590c-c45c-482d-bb11-dee28dd4e71f	GMC_REQUESTED	DROP_ASSIGNED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	4df33fbe-9010-4c61-ab7f-3591a1abda95	2026-11-24 20:26:27.645599+05:30	2026-11-24 20:26:27.645599+05:30
39	cc8b590c-c45c-482d-bb11-dee28dd4e71f	DROP_ASSIGNED	DROP_ENROUTE	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 20:29:01.820251+05:30	2026-11-24 20:29:01.820251+05:30
40	cc8b590c-c45c-482d-bb11-dee28dd4e71f	DROP_ENROUTE	DROP_COMPLETED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 20:30:42.762744+05:30	2026-11-24 20:30:42.762744+05:30
41	cc8b590c-c45c-482d-bb11-dee28dd4e71f	DROP_COMPLETED	KEY_RETURNED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 20:31:25.035438+05:30	2026-11-24 20:31:25.035438+05:30
43	cc8b590c-c45c-482d-bb11-dee28dd4e71f	KEY_RETURNED	COMPLETED	7a796afb-40b2-4509-877b-3c5233a4a9a0	CUSTOMER	\N	2026-11-24 21:04:12.345239+05:30	2026-11-24 21:04:12.345239+05:30
44	cc8b590c-c45c-482d-bb11-dee28dd4e71f	DROP_COMPLETED	KEY_RETURNED	4df33fbe-9010-4c61-ab7f-3591a1abda95	DRIVER	\N	2026-11-24 21:10:16.495591+05:30	2026-11-24 21:10:16.495591+05:30
45	cc8b590c-c45c-482d-bb11-dee28dd4e71f	KEY_RETURNED	COMPLETED	7a796afb-40b2-4509-877b-3c5233a4a9a0	CUSTOMER	\N	2026-11-24 21:11:11.504042+05:30	2026-11-24 21:11:11.504042+05:30
46	e61b2fa3-7312-4e0b-ba1a-104162a1af3c	KEY_RETURNED	COMPLETED	\N	SYSTEM	\N	2026-11-28 22:44:21.65972+05:30	2026-11-28 22:44:21.65972+05:30
\.


--
-- Data for Name: ride_reviews; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ride_reviews (id, reviewer_id, rating, review, created_at, updated_at, ride_id) FROM stdin;
ca2d21ed-2f08-4eb7-b1fb-86ab2bdb4d03	7a796afb-40b2-4509-877b-3c5233a4a9a0	5.0	Very smooth experience	2026-11-24 21:11:11.504042+05:30	2026-11-24 21:11:11.504042+05:30	cc8b590c-c45c-482d-bb11-dee28dd4e71f
\.


--
-- Data for Name: rides; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.rides (id, booking_id, site_id, ride_status, created_by, pick_driver_id, drop_driver_id, supervisor_id, pick_review_id, drop_review_id, ride_review_id, parking_location, parked_car_images, otp, created_at, updated_at) FROM stdin;
1ec1df02-1f6d-455b-bc46-897da6cbda75	139ce3fa-1f9c-474f-aa55-2908428ff0f9	83413b0d-d101-4412-a725-b18751c242e3	COMPLETED	7a796afb-40b2-4509-877b-3c5233a4a9a0	4739b926-16c6-49b5-9328-9bf0b79c5961	4739b926-16c6-49b5-9328-9bf0b79c5961	\N	\N	\N	\N		{}	8888	2026-11-22 17:26:24.304867+05:30	2026-11-22 23:19:34.68355+05:30
cc8b590c-c45c-482d-bb11-dee28dd4e71f	6a0f503b-bc7b-4202-b805-a4ebe92b52bc	83413b0d-d101-4412-a725-b18751c242e3	COMPLETED	4df33fbe-9010-4c61-ab7f-3591a1abda95	4df33fbe-9010-4c61-ab7f-3591a1abda95	4df33fbe-9010-4c61-ab7f-3591a1abda95	\N	\N	\N	ca2d21ed-2f08-4eb7-b1fb-86ab2bdb4d03	\N	\N	8888	2026-11-24 20:00:45.824766+05:30	2026-11-24 21:11:11.504042+05:30
e61b2fa3-7312-4e0b-ba1a-104162a1af3c	5206c07d-1d77-41cb-9759-d4eb8600f0fd	83413b0d-d101-4412-a725-b18751c242e3	COMPLETED	4739b926-16c6-49b5-9328-9bf0b79c5961	4739b926-16c6-49b5-9328-9bf0b79c5961	4739b926-16c6-49b5-9328-9bf0b79c5961	\N	\N	\N	\N	\N	\N	8888	2026-11-23 12:16:14.539128+05:30	2026-11-28 22:44:21.65972+05:30
\.


--
-- Data for Name: schema_migrations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.schema_migrations (version, dirty) FROM stdin;
15	f
\.


--
-- Data for Name: sites; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sites (id, site_name, is_booking_allowed, parking_type, total_capacity, driver_count, site_opening_time, site_closing_time, valet_fee, site_images, pin_code, city, state, address_line_1, address_line_2, site_coordinates, supervisor_id, insurance_add_on_allowed, insurance_add_on_price, tipping_allowed, tipping_amount, pick_tipping_allowed, drop_tipping_allowed, created_by, created_at, updated_at) FROM stdin;
83413b0d-d101-4412-a725-b18751c242e3	Orchid Mall	t	BASEMENT	120	6	2025-01-01 09:00:00+05:30	2025-01-01 22:00:00+05:30	150.00	{}	122001	Gurugram	Haryana	Sector 29	\N	\N	dd3b85b5-bf23-4e01-a2a7-871b543d5e3f	t	49.00	t	{20.00,50.00,100.00}	t	t	747d3461-9343-4a81-93ba-715270b979c1	2026-10-27 13:28:08.090871+05:30	2026-10-27 13:28:08.090871+05:30
781821d6-2a22-48d7-b054-c6b492bfe222	Orchid Mall Valet	t	BASEMENT	120	22	2025-01-01 09:00:00+05:30	2025-01-01 22:00:00+05:30	200.00	{}	122001	Gurugram	Haryana	Sector 29	\N	\N	6b7aabe7-59a8-4fe5-9929-da6449c56737	t	49.00	t	{20.00,50.00,100.00}	t	t	747d3461-9343-4a81-93ba-715270b979c1	2026-10-27 04:10:05.393884+05:30	2026-10-28 19:01:58.790002+05:30
\.


--
-- Data for Name: slots; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.slots (id, start_time, end_time, site_id, is_open, created_at, updated_at) FROM stdin;
acc7b086-489e-422c-9eb3-95c82da7ca50	17:00:00	20:00:00	83413b0d-d101-4412-a725-b18751c242e3	t	2026-11-12 23:21:37.564136+05:30	2026-11-17 19:02:09.54942+05:30
3a404f79-a768-45be-95c3-5f32b004f4a5	08:00:00	11:00:00	83413b0d-d101-4412-a725-b18751c242e3	t	2026-11-22 17:01:56.222004+05:30	2026-11-22 17:01:56.222004+05:30
363493e6-5390-460d-bbce-72c3b79d1674	11:00:00	14:00:00	83413b0d-d101-4412-a725-b18751c242e3	t	2026-11-22 17:02:16.536339+05:30	2026-11-22 17:02:16.536339+05:30
e8567a19-106d-40b6-81b0-f3389d03a793	14:00:00	17:00:00	83413b0d-d101-4412-a725-b18751c242e3	t	2026-11-22 17:02:26.074175+05:30	2026-11-22 17:02:26.074175+05:30
09f63e84-425a-463a-a69c-1c5777413c04	20:00:00	23:00:00	83413b0d-d101-4412-a725-b18751c242e3	t	2026-11-22 17:04:59.727184+05:30	2026-11-22 17:04:59.727184+05:30
b7cbeed8-05c5-45d5-bbae-e0d54452f9ac	17:00:00	20:00:00	83413b0d-d101-4412-a725-b18751c242e3	t	2026-11-24 19:56:13.027872+05:30	2026-11-24 19:56:13.027872+05:30
\.


--
-- Data for Name: user_access_audit; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_access_audit (id, user_id, changed_by, old_role, new_role, old_is_active, new_is_active, reason, created_at) FROM stdin;
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (id, full_name, email, mobile_number, role, is_active, dob, gender, created_at, updated_at) FROM stdin;
747d3461-9343-4a81-93ba-715270b979c1	\N	\N	6207068907	ADMIN	t	\N	\N	2026-10-26 17:37:15.261527+05:30	2026-10-26 17:37:15.261527+05:30
6b7aabe7-59a8-4fe5-9929-da6449c56737	\N	\N	7354358478	SUPERVISOR	t	\N	\N	2026-10-26 17:40:34.719745+05:30	2026-10-26 17:40:34.719745+05:30
7a796afb-40b2-4509-877b-3c5233a4a9a0	Manas Agarwal	manas@gmail.com	7354358479	CUSTOMER	t	2001-05-24	MALE	2026-10-26 17:22:24.886521+05:30	2026-10-27 04:12:42.651047+05:30
dd3b85b5-bf23-4e01-a2a7-871b543d5e3f	Ravi Kumar	\N	9876543210	SUPERVISOR	t	1990-05-14	MALE	2026-10-27 03:59:04.107064+05:30	2026-10-27 13:28:08.090871+05:30
4df33fbe-9010-4c61-ab7f-3591a1abda95	Manas Ag	\N	7354358477	DRIVER	t	2001-05-24	MALE	2026-11-05 13:14:07.798749+05:30	2026-11-05 13:14:07.798749+05:30
4739b926-16c6-49b5-9328-9bf0b79c5961	Manas Ag	\N	7354358476	DRIVER	t	2001-05-24	MALE	2026-11-05 13:21:56.382253+05:30	2026-11-05 13:21:56.382253+05:30
95691d9e-7dc4-4722-a6b8-292291e5208e	\N	\N	8576879331	DRIVER	t	\N	\N	2026-11-22 17:42:36.224165+05:30	2026-11-22 17:42:36.224165+05:30
\.


--
-- Data for Name: webhook_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.webhook_events (id, gateway, gateway_event_id, event_type, payment_id, payload, status, processing_error, received_at, processed_at) FROM stdin;
772f824a-eae3-4977-b51b-73ff21d19b44	RAZORPAY	UAho9pv5cjXn7O	payment_link.paid	eb6c6dd0-f2ce-416c-b867-fc84372f962b	{"event": "payment_link.paid", "entity": "event", "payload": {"order": {"entity": {"id": "order_UAhnZslWcH0Gfl", "notes": [], "amount": 23482, "entity": "order", "status": "paid", "receipt": "eb6c6dd0-f2ce-416c-b867-fc84372f962b", "attempts": 1, "checkout": null, "currency": "INR", "offer_id": null, "amount_due": 0, "created_at": 1796984642, "amount_paid": 23482, "description": null}}, "payment": {"entity": {"id": "pay_UAhnw1DtNU4MWR", "fee": 517, "tax": 0, "vpa": null, "bank": null, "card": {"id": "card_UAhnwKDRJpe5mU", "emi": false, "name": "", "type": "debit", "last4": "1007", "entity": "card", "issuer": "DCBL", "network": "Visa", "sub_type": "consumer", "token_iin": "410028000", "international": false}, "email": "void@razorpay.com", "notes": [], "amount": 23482, "entity": "payment", "method": "card", "status": "captured", "wallet": null, "card_id": "card_UAhnwKDRJpe5mU", "contact": "+917354358479", "captured": true, "currency": "INR", "order_id": "order_UAhnZslWcH0Gfl", "token_id": "token_UAhnwpDIyrFvsP", "created_at": 1796984664, "error_code": null, "error_step": null, "fee_bearer": "platform", "invoice_id": null, "base_amount": 23482, "description": "#UAhnNpSUmBDfVY", "error_reason": null, "error_source": null, "acquirer_data": {"auth_code": "352285"}, "international": false, "refund_status": null, "amount_refunded": 0, "error_description": null, "amount_transferred": 0}}, "payment_link": {"entity": {"id": "plink_UAhnNpSUmBDfVY", "notes": null, "amount": 23482, "notify": {"sms": false, "email": false, "whatsapp": false}, "status": "paid", "user_id": "", "currency": "INR", "customer": {}, "order_id": "order_UAhnZslWcH0Gfl", "upi_link": false, "expire_by": 0, "reminders": {}, "short_url": "https://rzp.io/rzp/7r1giYr", "created_at": 1796984631, "expired_at": 0, "updated_at": 1796984674, "amount_paid": 23482, "description": "Valet Booking", "cancelled_at": 0, "payment_plan": false, "reference_id": "eb6c6dd0-f2ce-416c-b867-fc84372f962b", "whatsapp_link": false, "accept_partial": false, "reminder_enable": false, "allow_full_payment": false, "first_min_partial_amount": 0}}}, "contains": ["payment_link", "order", "payment"], "account_id": "acc_U6LFhyxkCxaD4O", "created_at": 1796984631}	RECEIVED	\N	2026-12-11 15:54:39.764002+05:30	\N
\.


--
-- Name: files_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.files_id_seq', 4, true);


--
-- Name: ride_history_sno_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ride_history_sno_seq', 46, true);


--
-- Name: user_access_audit_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.user_access_audit_id_seq', 1, false);


--
-- Name: bookings bookings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_pkey PRIMARY KEY (id);


--
-- Name: driver_reviews driver_reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.driver_reviews
    ADD CONSTRAINT driver_reviews_pkey PRIMARY KEY (id);


--
-- Name: drivers drivers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.drivers
    ADD CONSTRAINT drivers_pkey PRIMARY KEY (id);


--
-- Name: files files_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.files
    ADD CONSTRAINT files_pkey PRIMARY KEY (id);


--
-- Name: files files_storage_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.files
    ADD CONSTRAINT files_storage_key_key UNIQUE (storage_key);


--
-- Name: payments payments_gateway_order_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_gateway_order_id_key UNIQUE (gateway_order_id);


--
-- Name: payments payments_gateway_payment_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_gateway_payment_id_key UNIQUE (gateway_payment_id);


--
-- Name: payments payments_gateway_payment_link_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_gateway_payment_link_id_key UNIQUE (gateway_payment_link_id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: ride_history ride_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_history
    ADD CONSTRAINT ride_history_pkey PRIMARY KEY (sno);


--
-- Name: ride_reviews ride_reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_reviews
    ADD CONSTRAINT ride_reviews_pkey PRIMARY KEY (id);


--
-- Name: ride_reviews ride_reviews_ride_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_reviews
    ADD CONSTRAINT ride_reviews_ride_id_key UNIQUE (ride_id);


--
-- Name: rides rides_booking_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_booking_id_key UNIQUE (booking_id);


--
-- Name: rides rides_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sites sites_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sites
    ADD CONSTRAINT sites_pkey PRIMARY KEY (id);


--
-- Name: slots slots_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.slots
    ADD CONSTRAINT slots_pkey PRIMARY KEY (id);


--
-- Name: payments uq_payment_booking_attempt; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT uq_payment_booking_attempt UNIQUE (booking_id, attempt_number);


--
-- Name: webhook_events uq_webhook_gateway_event; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhook_events
    ADD CONSTRAINT uq_webhook_gateway_event UNIQUE (gateway, gateway_event_id);


--
-- Name: user_access_audit user_access_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_access_audit
    ADD CONSTRAINT user_access_audit_pkey PRIMARY KEY (id);


--
-- Name: users users_mobile_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_mobile_number_key UNIQUE (mobile_number);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: webhook_events webhook_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhook_events
    ADD CONSTRAINT webhook_events_pkey PRIMARY KEY (id);


--
-- Name: idx_bookings_site_day; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_bookings_site_day ON public.bookings USING btree (site_id, for_date, status);


--
-- Name: idx_bookings_site_vehicle; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_bookings_site_vehicle ON public.bookings USING btree (site_id, vehicle_number);


--
-- Name: idx_bookings_slot_day; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_bookings_slot_day ON public.bookings USING btree (slot_id, for_date);


--
-- Name: idx_bookings_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_bookings_user ON public.bookings USING btree (user_id, created_at DESC);


--
-- Name: idx_payments_booking_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_booking_id ON public.payments USING btree (booking_id, created_at DESC);


--
-- Name: idx_payments_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payments_status ON public.payments USING btree (status);


--
-- Name: idx_rides_auto_complete; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rides_auto_complete ON public.rides USING btree (updated_at) WHERE ((ride_status)::text = 'KEY_RETURNED'::text);


--
-- Name: idx_sites_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sites_created_by ON public.sites USING btree (created_by);


--
-- Name: idx_sites_supervisor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_sites_supervisor ON public.sites USING btree (supervisor_id);


--
-- Name: idx_user_access_audit_actor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_access_audit_actor ON public.user_access_audit USING btree (changed_by, created_at DESC);


--
-- Name: idx_user_access_audit_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_access_audit_user ON public.user_access_audit USING btree (user_id, created_at DESC);


--
-- Name: idx_webhook_events_payment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_webhook_events_payment_id ON public.webhook_events USING btree (payment_id);


--
-- Name: idx_webhook_events_received_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_webhook_events_received_at ON public.webhook_events USING btree (received_at DESC);


--
-- Name: idx_webhook_events_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_webhook_events_status ON public.webhook_events USING btree (status);


--
-- Name: uq_bookings_one_active_per_vehicle; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_bookings_one_active_per_vehicle ON public.bookings USING btree (vehicle_number) WHERE ((status)::text = 'ACTIVE'::text);


--
-- Name: uq_bookings_vehicle_slot_day; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_bookings_vehicle_slot_day ON public.bookings USING btree (vehicle_number, for_date, slot_id) WHERE (((status)::text = ANY ((ARRAY['SCHEDULED'::character varying, 'ACTIVE'::character varying])::text[])) AND (slot_id IS NOT NULL));


--
-- Name: bookings bookings_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: bookings bookings_site_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_site_id_fkey FOREIGN KEY (site_id) REFERENCES public.sites(id);


--
-- Name: bookings bookings_slot_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES public.slots(id);


--
-- Name: bookings bookings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: driver_reviews driver_reviews_driver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.driver_reviews
    ADD CONSTRAINT driver_reviews_driver_id_fkey FOREIGN KEY (driver_id) REFERENCES public.drivers(id);


--
-- Name: driver_reviews driver_reviews_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.driver_reviews
    ADD CONSTRAINT driver_reviews_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.users(id);


--
-- Name: driver_supervisors driver_supervisors_driver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.driver_supervisors
    ADD CONSTRAINT driver_supervisors_driver_id_fkey FOREIGN KEY (driver_id) REFERENCES public.users(id);


--
-- Name: driver_supervisors driver_supervisors_supervisor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.driver_supervisors
    ADD CONSTRAINT driver_supervisors_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.users(id);


--
-- Name: drivers drivers_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.drivers
    ADD CONSTRAINT drivers_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: drivers drivers_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.drivers
    ADD CONSTRAINT drivers_id_fkey FOREIGN KEY (id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: drivers drivers_site_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.drivers
    ADD CONSTRAINT drivers_site_id_fkey FOREIGN KEY (site_id) REFERENCES public.sites(id);


--
-- Name: files files_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.files
    ADD CONSTRAINT files_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: payments payments_booking_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES public.bookings(id);


--
-- Name: ride_history ride_history_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_history
    ADD CONSTRAINT ride_history_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.users(id);


--
-- Name: ride_history ride_history_driver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_history
    ADD CONSTRAINT ride_history_driver_id_fkey FOREIGN KEY (driver_id) REFERENCES public.drivers(id);


--
-- Name: ride_history ride_history_ride_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_history
    ADD CONSTRAINT ride_history_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.rides(id);


--
-- Name: ride_reviews ride_reviews_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_reviews
    ADD CONSTRAINT ride_reviews_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.users(id);


--
-- Name: ride_reviews ride_reviews_ride_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ride_reviews
    ADD CONSTRAINT ride_reviews_ride_id_fkey FOREIGN KEY (ride_id) REFERENCES public.rides(id);


--
-- Name: rides rides_booking_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES public.bookings(id);


--
-- Name: rides rides_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: rides rides_drop_driver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_drop_driver_id_fkey FOREIGN KEY (drop_driver_id) REFERENCES public.drivers(id);


--
-- Name: rides rides_drop_review_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_drop_review_id_fkey FOREIGN KEY (drop_review_id) REFERENCES public.driver_reviews(id);


--
-- Name: rides rides_pick_driver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_pick_driver_id_fkey FOREIGN KEY (pick_driver_id) REFERENCES public.drivers(id);


--
-- Name: rides rides_pick_review_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_pick_review_id_fkey FOREIGN KEY (pick_review_id) REFERENCES public.driver_reviews(id);


--
-- Name: rides rides_ride_review_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_ride_review_id_fkey FOREIGN KEY (ride_review_id) REFERENCES public.ride_reviews(id);


--
-- Name: rides rides_site_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_site_id_fkey FOREIGN KEY (site_id) REFERENCES public.sites(id);


--
-- Name: rides rides_supervisor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rides
    ADD CONSTRAINT rides_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.users(id);


--
-- Name: sites sites_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sites
    ADD CONSTRAINT sites_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: sites sites_supervisor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sites
    ADD CONSTRAINT sites_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.users(id);


--
-- Name: slots slots_site_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.slots
    ADD CONSTRAINT slots_site_id_fkey FOREIGN KEY (site_id) REFERENCES public.sites(id);


--
-- Name: user_access_audit user_access_audit_changed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_access_audit
    ADD CONSTRAINT user_access_audit_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES public.users(id);


--
-- Name: user_access_audit user_access_audit_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_access_audit
    ADD CONSTRAINT user_access_audit_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: webhook_events webhook_events_payment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhook_events
    ADD CONSTRAINT webhook_events_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict p2g3dxmdeHlQluScqSeWIga0J1VWcbgVEG9m6eClQz0GMG4cf3yEnmXu8NR39ga

