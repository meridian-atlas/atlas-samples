import { AtlasApiError, AtlasClient, AtlasConfigurationError, AtlasTransportError } from "@meridian-atlas/api";

try {
  // ATLAS_API_KEY: a server key from Atlas Studio. ATLAS_BASE_URL: the Atlas service unless you set one.
  const atlas = new AtlasClient({
    apiKey: process.env.ATLAS_API_KEY ?? "",
    ...(process.env.ATLAS_BASE_URL ? { baseUrl: process.env.ATLAS_BASE_URL } : {}),
  });
  const { data: route, usage } = await atlas.route({
    origin: [-2.2426, 53.4808],
    destination: [-2.1165, 53.5444],
    profile: "quickest",
  });
  console.log({
    routeId: route.routeId,
    distanceMetres: route.distanceMetres,
    durationSeconds: route.durationSeconds,
    billedUnits: usage.units,
    requestId: usage.requestId,
  });
} catch (error) {
  if (!(error instanceof AtlasApiError || error instanceof AtlasTransportError || error instanceof AtlasConfigurationError)) throw error;
  // The message says what to fix (a missing or refused key, a wrong address, no connection) and
  // links to the code's entry in the docs. retryable: whether trying again later can work.
  console.error(`${error.code}: ${error.message}`);
  // A refusal from the service carries its request ID: quote it to support.
  if (error instanceof AtlasApiError && error.requestId) console.error(`requestId (for support): ${error.requestId}`);
  process.exitCode = 1;
}
