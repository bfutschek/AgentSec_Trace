# Security model

This lab does not call an external language model, does not use credentials, and does not connect to any customer or internal system. Its network activity is a single OTLP gRPC send to `localhost`.

The Aspire dashboard container is pulled from Microsoft Container Registry (`mcr.microsoft.com/dotnet/aspire-dashboard`). Its OTLP endpoint is unsecured on `localhost`; the container exposes it only on loopback ports. The lab explicitly disables authentication on the local dashboard because that trade-off is appropriate for an offline single-user rehearsal machine and reduces the number of moving parts on stage.

The trace values are hard-coded so they do not depend on model availability or network latency. Replacing the deterministic values with a real language-model call is a straightforward change but expands the scope from "observability sample" to "connected agent workflow" and requires a separate identity and network review before it is used on stage.

The `emit_trace.py` script uses the current OpenTelemetry GenAI attribute names that are documented as Development-stage as of July 2026. If the specification promotes them to Stable, the attribute names may change slightly. In that case the script should be re-checked against the latest spec URL in `README.md` before the next rehearsal.
