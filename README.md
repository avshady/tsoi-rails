# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...

## Paid-ads landing page (`/registration`)

`/registration` is the TSOI Summit 2027 landing page used for paid ads. Nothing on the
site links to it on purpose: ads, QR codes and social posts point to it directly.

- View: `app/views/pages/registration.html.erb` (rendered without the site layout)
- Fonts and images: `public/ads-landing/assets/`
- Page settings (form URL, Meta Pixel ID, thank-you URL): `TSOI_CONFIG` near the end of the view
- Leads go to **Ultra-Lead** (form code `2cd71a`), not to the `Inquiry` table. The form's
  styling and its "Success redirect url" (`/thank-you`) are set in Ultra-Lead's admin
  (Form Setups, form 2cd71a), not in this repo.
- The page keeps the date as "10th January 2027".
- Tracking: GTM `GTM-N2XH6XN9`, Meta Pixel, and an `InitiateCheckout` event on Book Now clicks.
