# Meridian Atlas quick start (server)

A minimal server-side integration: one route from the Atlas service with the
`@meridian-atlas/api` client, printing its distance, time and what it was
billed. It uses only the client's public API. Everything it does is in
[`index.mjs`](index.mjs). Needs Node 20.6 or later.

## Get an API key

Sign in to [Atlas Studio](https://studio.meridianatlas.dev) and create a
**server key** with the **Routes** feature. The key is shown once. Keep it on
your servers and out of source control: this sample reads it from `.env`,
which git ignores.

## Run it

In this folder:

1. `npm install` (installs `@meridian-atlas/api` 1.0.0 from npm).
2. Copy `.env.example` to `.env` and set `ATLAS_API_KEY` to your server key.
   Leave `ATLAS_BASE_URL` out to use the Atlas service
   (`https://api.meridianatlas.dev`), or set the address Meridian gave you.
3. `npm start`.

It prints the route's ID, its distance in metres and time in seconds, the
units it was billed and the request's ID:

```text
{
  routeId: '…',
  distanceMetres: …,
  durationSeconds: …,
  billedUnits: …,
  requestId: '…'
}
```

When something is wrong the sample prints the error's code and message, which
says what to fix: an empty key (`missing_api_key`), a refused one
(`invalid_api_key`), a key without the feature (`capability_required`), a
wrong address (`wrong_service_address`) or no connection (`network_error`).
Every code is in [Errors](https://meridianatlas.dev/docs/errors).

Keep the API key on the server, and send route results to your mobile or web
clients from your own backend.

## Learn more

- [Servers (TypeScript)](https://meridianatlas.dev/docs/server-typescript):
  routes, multi-stop routes, route matrices, Places and stop-order
  optimisation with this client.
- [REST API reference](https://meridianatlas.dev/docs/api).

The sample code is under the MIT licence ([LICENSE](../LICENSE)). The Meridian
Atlas SDK it uses is under its own licence:
[Meridian Atlas SDK Licence](https://meridianatlas.dev/legal/sdk-licence).
