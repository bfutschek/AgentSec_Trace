# Presenter guide: Trace and Aspire demo

This guide assumes no development experience. The point of this demo is to show a real trace with the correct attribute names appearing in the local Aspire dashboard, not to prove that a language model works.

## The one-sentence message

"When an agent runs, every step becomes a span with a shared trace ID; the developer, the operations team, and the security team can all reach the same trace from their own tools."

## Important honesty statement

The trace values in this lab are deterministic. The Python script does not call a real language model. It emits an OpenTelemetry trace whose attribute names match the Development-stage GenAI semantic conventions. The proof is the trace shape and the attribute names, not that a model produced text.

## What is in this repository

| Item | Plain-language explanation | Why it exists |
| --- | --- | --- |
| `demo/emit_trace.py` | A small Python program that creates one demo trace with an agent span, a chat span, and a tool span. | The visible content of the demo. |
| `demo/requirements.txt` | The list of Python packages the program needs. | Ensures the demo installs the same versions every time. |
| `docker-compose.yml` | The recipe that starts the local Aspire dashboard. | The dashboard is the visible receiver on stage. |
| `scripts/run-demo.ps1` | A one-line command that starts the dashboard, prepares Python, and emits a trace. | Removes the need to remember commands during the talk. |
| `scripts/reset-demo.ps1` | Stops the dashboard and cleans up. | Discards demo state after the rehearsal. |

## Before the event: prepare once

Do this on the presenter machine.

1. Install Docker Desktop and start it once. It is normal for the first start to take a few minutes.
2. Install Python 3.11 or later from the Microsoft Store or python.org.
3. Open PowerShell in the local repository folder.
4. Run `scripts\run-demo.ps1` once. It should:
   - pull the Aspire dashboard image from Microsoft Container Registry;
   - create a Python virtual environment in `.venv`;
   - install three OpenTelemetry packages;
   - emit one trace and print a `trace_id`.
5. Open http://localhost:18888 in a browser. Select **Traces** in the left navigation. You should see one row named `agentsec-demo-agent: agent invoke_agent`.
6. Open that trace, expand the spans, and confirm that the attribute names include:
   - `gen_ai.provider.name`
   - `gen_ai.request.model`
   - `gen_ai.response.model`
   - `gen_ai.usage.input_tokens`
   - `gen_ai.usage.output_tokens`
   - `gen_ai.tool.type`
   - `gen_ai.tool.call.arguments`
7. Run `scripts\reset-demo.ps1` when you are done.

If step 4 fails on any machine, do not attempt to install Docker or Python on stage. Use the fallback screenshot approach described below.

## The live demo: exact sequence

Plan for three to four minutes. Before you start, have PowerShell open in the repository folder and the browser ready.

### 1. Start the local receiver (30 seconds)

Say:

> "This dashboard runs entirely on my laptop. It is the standard OTLP receiver from the .NET Aspire project. It knows nothing about my keys or my customers."

Run:

```powershell
scripts\run-demo.ps1
```

Wait for the script to print a line that starts with `Emitted scenario=tool trace_id=`.

### 2. Open the dashboard (20 seconds)

Open http://localhost:18888. Open **Traces** directly. This demo uses Traces only; do not show Structured logs or Metrics.

Say:

> "Every request to a language model or a tool becomes a span. The dashboard groups spans that share a trace ID."

### 3. Open the trace (60 seconds)

Select the row named `agentsec-demo-agent: agent invoke_agent`.

You will see three spans:

1. `agent invoke_agent` — the outer agent operation.
2. `chat gpt-4o` — the LLM call.
3. `execute_tool lookup_tz` — a tool invocation.

Say:

> "One trace, three spans, all sharing the same trace ID. The attribute names come straight from the OpenTelemetry GenAI semantic conventions. They are Development-stage today, which means they may change slightly before they are declared stable; the shape is stable enough for adoption."

### 4. Point at the important attributes (60 seconds)

Open the chat span. Point at:

- `gen_ai.provider.name` — which provider is behind this call.
- `gen_ai.request.model` and `gen_ai.response.model` — which model actually ran.
- `gen_ai.usage.input_tokens` and `gen_ai.usage.output_tokens` — the cost dimension for the operator.

Open the tool span. Point at:

- `gen_ai.tool.type` — the class of tool.
- `gen_ai.tool.call.arguments` — the exact input the model asked the tool to run.

Say:

> "This is what a security operations engineer needs to be able to ask questions like 'which model saw this input?' and 'which tool did the agent invoke, with what arguments?'. Not a text log line, a structured record."

### 5. Explain the correlation (30 seconds)

Copy the trace ID from the URL or the top bar.

Say:

> "This same trace ID is the anchor for the Aspire developer view, an Application Insights query, and a Sentinel query in a production environment. The three roles look at the same event from three angles."

Do not claim that Sentinel or Defender is showing this specific trace on stage. This lab does not include a Sentinel pipeline. That correlation is the architectural pattern, not something proven in this lab.

## What this demo proves

- OpenTelemetry with the current GenAI semantic conventions produces structured, human-readable evidence for an agent run.
- A local Aspire dashboard is a legitimate OTLP receiver, including for the inner loop.
- The `trace_id` is a real join key across spans that come from different components.

## What it does not prove

- It does not use a real language-model call.
- It does not use production credentials, Managed Identity, or Workload Identity Federation.
- It does not include a live Sentinel or Defender pipeline.
- It does not show a cross-tenant or cross-cloud propagation.

## If something goes wrong

| Problem | What to do |
| --- | --- |
| Docker Desktop is not running | Start it, wait one minute, then re-run `run-demo.ps1`. |
| The dashboard shows no trace | Re-run `demo\emit_trace.py` from the same PowerShell window; the export is best-effort. |
| The dashboard shows a login screen | Restart the container with the compose file; the demo runs anonymously by design. |
| Docker or Python is missing on the machine | Use a labelled screenshot from the rehearsal; do not install anything live. |

## Reset after rehearsal

1. Run `scripts\reset-demo.ps1`.
2. Confirm no `agentsec-aspire` container is running (`docker ps`).
3. Optionally delete the `.venv` folder; the next `run-demo.ps1` will recreate it.

