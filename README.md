# Flavor Entertainers Booking Platform

Flavor Entertainers is a mobile‑first adult‑entertainment booking platform built with **Next.js 15**, **TypeScript**, **Supabase** and **Twilio WhatsApp**.  It allows clients to browse performers, pick a service and time slot, pay a deposit via PayID, and receive confirmations via WhatsApp.  Performers can manage their availability and bookings in real time, while admins oversee vetting, payments and overall operations.

## Project structure

This repository is organised into a Next.js application (`/app`), shared libraries (`/lib` and `/types`), React components (`/components`), API route handlers (`/app/api`), database schema and row level security definitions (`/supabase/sql`), and tests (`/tests`).  A detailed file tree is printed later in this document when you run the code generation step.

### Key technologies

- **Next.js 15** with the App Router for modern routing patterns, React Server Components, and API route handlers.
- **Tailwind CSS** and **shadcn/ui** for styling and UI components.
- **Supabase** for PostgreSQL, Auth, Realtime subscriptions, Storage and row level security (RLS).
- **Twilio WhatsApp API** for sending booking notifications to clients, performers and admins.
- **Zod** for runtime input validation in API handlers.
- **Vitest** and **Playwright** for unit and end‑to‑end tests.

## Setup checklist

1. **Create a Supabase project** and obtain your project URL and keys.
2. **Create a Vercel project** and connect it to this repository.  Configure the environment variables listed in `.env.local.example` under your project settings.
3. **Import the schema** by pasting the contents of `supabase/sql/schema.sql` into the SQL editor in Supabase.  This will create tables, indexes, helper functions and views.
4. **Import RLS policies** by pasting `supabase/sql/policies.sql` into the SQL editor.  Policies protect your data based on the user’s role and ensure that performers, clients and admins see only their own records.
5. **Seed data** by running the SQL in `supabase/sql/seed.sql` (e.g. via the SQL editor or `psql`).  This file creates six demo performers, eight services and some sample bookings.
6. **Configure Supabase storage buckets** for `ids/`, `receipts/` and `performer_media/` and apply the storage policies defined in `supabase/sql/policies.sql`.
7. **Set up Twilio WhatsApp** with the provided sandbox number.  Update the environment variables `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_WHATSAPP_NUMBER` and `ADMIN_WHATSAPP` accordingly.
8. **Configure PayID** to receive deposits at the `PAYID_EMAIL` address.  Clients will upload their PayID receipt as proof of payment.
9. **Deploy to Vercel**.  Set the build command to `next build` and the output directory to `.vercel/output`.  Ensure all environment variables are added to Vercel, including the Supabase keys and Twilio credentials.
10. **Run tests** locally by executing `pnpm test` for unit tests and `pnpm e2e` for Playwright tests.

## Running locally

```bash
# Install dependencies
pnpm install

# Copy the example env file and provide your own values
cp .env.local.example .env.local

# Start the development server
pnpm dev

# Run unit tests
pnpm test

# Run e2e tests (requires a running Supabase and Twilio sandbox)
pnpm e2e
```

## License and disclaimer

This project is provided for educational purposes only.  It includes age‑gate prompts, Western Australian compliance notes, and sample vetting workflows, but it is **not legal advice**.  You are responsible for ensuring that your own deployment complies with all applicable laws and regulations in your jurisdiction.

## Messaging templates and examples

The platform sends WhatsApp notifications using Twilio.  Templates are simple text strings with placeholders wrapped in `{{double braces}}`.  When a notification is sent the placeholders are replaced with real values (see the [Twilio API](https://www.twilio.com/docs/whatsapp) for details).

Here are the templates used in this project and example payloads:

| Template key | Description | Template string |
| --- | --- | --- |
| `client_booking_pending` | Sent to the client when a booking is created and a deposit is required. | `Hello {{client}}, your booking request for {{service}} on {{date}} has been created.  Please pay a 15% deposit via PayID and upload your receipt to confirm.` |
| `client_confirmed` | Sent to the client when the admin verifies their payment. | `Great news {{client}}!  Your payment has been verified and your booking with {{performer}} on {{date}} is confirmed.  See you soon.` |
| `client_cancelled` | Sent to the client if the booking is cancelled. | `Hello {{client}}, unfortunately your booking on {{date}} has been cancelled.  If you have any questions please contact support.` |
| `performer_new_request` | Sent to the performer when a new booking request arrives. | `New booking request from {{client}} on {{date}} for {{service}}.  Please log in to accept or decline.` |
| `performer_request_accepted` | Sent to the performer when they accept a booking. | `You have accepted a booking with {{client}} on {{date}}.  Please prepare accordingly.` |
| `performer_request_declined` | Sent to the performer when they decline a booking. | `You have declined the booking request from {{client}} on {{date}}.` |
| `admin_new_payment_submission` | Sent to admin when a client submits a payment receipt. | `Payment receipt uploaded by {{client}} for booking {{bookingId}}.  Please verify.` |
| `admin_booking_override` | Sent to admin if they override a booking status. | `Booking {{bookingId}} has been manually updated to {{status}}.` |

To send a custom WhatsApp message via the API as an admin you can call the `/api/whatsapp/send` endpoint.  Provide the recipient number (with country code), a template string and an optional `variables` object.  For example, to notify a performer about a new request:

```bash
curl -X POST https://your-domain.vercel.app/api/whatsapp/send \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <ADMIN_JWT>" \
  -d '{
    "to": "+61412345678",
    "template": "New booking request from {{client}} on {{date}}.",
    "variables": { "client": "Anna", "date": "2025-10-09 14:00" }
  }'
```

Replace `<ADMIN_JWT>` with a valid admin access token obtained from Supabase Auth and change the phone number and variables as appropriate.

## API examples and cURL usage

Below are sample calls for the core API endpoints.  All requests must include an `Authorization` header with a valid JWT for the user’s role.  In these examples `BASE_URL` is your deployed site (e.g. `https://flavor.vercel.app`).

### Create a booking

As a client, post to `/api/bookings` to create a booking.  You need the performer ID and service ID from the performer’s profile along with the desired start and end timestamps.  The server calculates the total amount and deposit automatically.

```bash
curl -X POST $BASE_URL/api/bookings \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <CLIENT_JWT>" \
  -d '{
    "performerId": 1,
    "serviceId": 3,
    "startTs": "2025-10-12T14:00:00Z",
    "endTs": "2025-10-12T16:00:00Z",
    "location": "Perth CBD hotel",
    "notes": "Please wear red."
  }'
```

If successful the API returns the booking record with status `pending`.  The client then follows the PayID instructions on the booking page and uploads a receipt.

### Submit a payment receipt

To submit a PayID receipt, the client uploads a file to `/api/payments/:bookingId/submit` using multipart/form-data.  The payload must include a `receipt` file field.  Example using `curl`:

```bash
curl -X POST $BASE_URL/api/payments/42/submit \
  -H "Authorization: Bearer <CLIENT_JWT>" \
  -F receipt=@/path/to/receipt.png
```

The server stores the file in the `receipts/` bucket and creates a `payments` row with status `submitted`.  An admin is notified via WhatsApp.

### Verify a payment (admin)

Admins verify payments by calling `/api/payments/:id/verify`.  This marks the payment as `verified`, updates the booking status to `confirmed` and triggers WhatsApp notifications to both the client and the performer.

```bash
curl -X POST $BASE_URL/api/payments/15/verify \
  -H "Authorization: Bearer <ADMIN_JWT>"
```

### Accept or decline a booking (performer)

Performers can accept or decline pending booking requests by posting to `/api/bookings/:id/accept` or `/api/bookings/:id/decline`.  For example, to accept booking `42`:

```bash
curl -X POST $BASE_URL/api/bookings/42/accept \
  -H "Authorization: Bearer <PERFORMER_JWT>"
```

Declining is analogous:

```bash
curl -X POST $BASE_URL/api/bookings/42/decline \
  -H "Authorization: Bearer <PERFORMER_JWT>"
```

## End‑to‑end test run

To test the entire booking flow from start to finish:

1. **Client booking:** Sign in as a client.  Browse the performers on the landing page, select a performer and service, choose a date and time via the date/time picker, and submit the booking.  On success you will see a summary page with PayID deposit instructions and a prompt to upload your receipt.  Twilio sends a `performer_new_request` message to the performer and an `admin_new_payment_submission` notification to the admin.
2. **Deposit upload:** After paying the 15% deposit via PayID, upload your receipt through the booking details page (`/dashboard/client`).  This calls `/api/payments/:bookingId/submit` and transitions the payment status to `submitted`.  The admin is notified via WhatsApp.
3. **Admin verification:** Sign in as an admin and visit `/dashboard/admin` → Payments tab.  Review the uploaded receipt and click **Verify**.  This calls `/api/payments/:id/verify`, sets the payment status to `verified` and updates the booking status to `confirmed`.  WhatsApp messages `client_confirmed` and `performer_request_accepted` (or declined if the performer rejected) are dispatched.
4. **Performer preparation:** The performer receives a confirmation message and can view the upcoming booking in their dashboard.  All further communication (cancellations, overrides) follow similar patterns.

This flow ensures that clients, performers and admins remain informed at each stage and that deposits are verified before services are confirmed.

## Legal and compliance notes

Flavor Entertainers was built with Western Australian legislation in mind.  It is important to understand the legal context of sex work in WA if you intend to operate such a platform.  The Prostitution Act 2000 makes it an offence to involve anyone under 18 in sex work【305616086044603†L344-L352】.  Independent escorts who provide protected sexual services for payment in a private place are not committing a crime in Western Australia【305616086044603†L404-L410】, however brothel keeping and employing people under 21 are offences【305616086044603†L445-L449】.  The page’s age‑gate enforces that users must be at least 18 years old before browsing performers or booking services.

Australia’s eSafety Commissioner has introduced new industry codes requiring online pornographic services to implement age assurance measures.  From **9 March 2026** adult websites accessible from Australia must verify that users are over 18 years old【870310652549416†L84-L89】.  Services that fail to implement appropriate age‑checking technology could face significant civil penalties.  While Flavor Entertainers is designed primarily for booking in‑person services rather than streaming pornographic content, the age‑gate and vetting workflow are aligned with these broader regulatory trends to protect minors and ensure compliant operation.

These notes are provided for informational purposes only and do not constitute legal advice.  Always consult with a lawyer or regulatory expert before launching an adult service in your jurisdiction.