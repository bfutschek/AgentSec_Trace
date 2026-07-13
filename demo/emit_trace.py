"""Emit a deterministic GenAI trace to the local Aspire dashboard.

This script does not call any external model. It creates OpenTelemetry
spans whose attribute names follow the OpenTelemetry GenAI semantic
conventions (Development status) so the presenter can point at a real
trace, real span attributes, and a real trace_id in the local Aspire
dashboard without depending on network access, credentials, or an LLM
endpoint during the live demo.

References:
- https://github.com/open-telemetry/semantic-conventions-genai/blob/main/docs/gen-ai/gen-ai-spans.md
- https://github.com/open-telemetry/semantic-conventions-genai/blob/main/docs/gen-ai/gen-ai-agent-spans.md
- https://github.com/open-telemetry/semantic-conventions-genai/blob/main/docs/registry/attributes/gen-ai.md
- https://aspire.dev/dashboard/overview/
"""

from __future__ import annotations

import argparse
import os
import time

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor


def build_tracer(service_name: str, otlp_endpoint: str) -> trace.Tracer:
    provider = TracerProvider(
        resource=Resource.create({"service.name": service_name})
    )
    provider.add_span_processor(
        BatchSpanProcessor(OTLPSpanExporter(endpoint=otlp_endpoint, insecure=True))
    )
    trace.set_tracer_provider(provider)
    return trace.get_tracer("agentsec-trace-demo")


def emit_demo_trace(scenario: str, tracer: trace.Tracer) -> str:
    """Emit one deterministic agent invocation trace and return its trace_id."""
    with tracer.start_as_current_span("agent invoke_agent") as agent_span:
        agent_span.set_attribute("gen_ai.operation.name", "invoke_agent")
        agent_span.set_attribute("gen_ai.provider.name", "azure.ai.openai")
        agent_span.set_attribute("gen_ai.agent.name", "scheduler-support-agent")
        agent_span.set_attribute("gen_ai.request.model", "gpt-4o-2024-11-20")
        agent_span.set_attribute(
            "gen_ai.conversation.id", "conv-agentsec-demo-001"
        )

        with tracer.start_as_current_span("chat gpt-4o") as chat_span:
            chat_span.set_attribute("gen_ai.operation.name", "chat")
            chat_span.set_attribute("gen_ai.provider.name", "azure.ai.openai")
            chat_span.set_attribute("gen_ai.request.model", "gpt-4o-2024-11-20")
            chat_span.set_attribute("gen_ai.response.model", "gpt-4o-2024-11-20")
            chat_span.set_attribute("gen_ai.usage.input_tokens", 412)
            chat_span.set_attribute("gen_ai.usage.output_tokens", 118)
            chat_span.set_attribute("server.address", "aoai-demo.openai.azure.com")
            time.sleep(0.15)

        if scenario == "tool":
            with tracer.start_as_current_span(
                "execute_tool lookup_tz"
            ) as tool_span:
                tool_span.set_attribute("gen_ai.operation.name", "execute_tool")
                tool_span.set_attribute("gen_ai.tool.type", "function")
                tool_span.set_attribute(
                    "gen_ai.tool.call.arguments",
                    '{"iana_zone": "Europe/Berlin"}',
                )
                tool_span.set_attribute(
                    "gen_ai.tool.call.result",
                    '{"offset_minutes": 120, "abbrev": "CEST"}',
                )
                time.sleep(0.08)

        agent_span.set_attribute("gen_ai.response.finish_reasons", "stop")
        trace_id = format(agent_span.get_span_context().trace_id, "032x")
        return trace_id


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Emit a deterministic GenAI trace to a local OTLP endpoint."
    )
    parser.add_argument(
        "--scenario",
        choices=["chat", "tool"],
        default="tool",
        help="chat = plain LLM call; tool = LLM call plus a tool invocation.",
    )
    parser.add_argument(
        "--endpoint",
        default=os.environ.get(
            "OTEL_EXPORTER_OTLP_ENDPOINT", "http://localhost:4317"
        ),
        help="OTLP gRPC endpoint of the local Aspire dashboard.",
    )
    parser.add_argument(
        "--service",
        default="agentsec-demo-agent",
        help="Service name shown in the Aspire dashboard.",
    )
    args = parser.parse_args()

    tracer = build_tracer(args.service, args.endpoint)
    trace_id = emit_demo_trace(args.scenario, tracer)

    provider = trace.get_tracer_provider()
    provider.force_flush()

    print(f"Emitted scenario={args.scenario} trace_id={trace_id}")
    print(f"Open the Aspire dashboard and search for trace {trace_id}.")


if __name__ == "__main__":
    main()
