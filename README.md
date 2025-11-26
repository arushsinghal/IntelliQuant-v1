# IntelliTrade: Autonomous Multi-Agent Trading System

**Autonomous multi-agent trading floor powered by MCP and real market data.**

[![Python](https://img.shields.io/badge/Python-3.12+-blue.svg)](https://www.python.org/)
[![AsyncIO](https://img.shields.io/badge/AsyncIO-Enabled-green.svg)](https://docs.python.org/3/library/asyncio.html)
[![MCP](https://img.shields.io/badge/MCP-Protocol-orange.svg)](https://modelcontextprotocol.io/)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

---

## 🎯 Engineering Strengths

**Modular MCP Architecture**: Composable services (accounts, market, push, search) as separate MCP servers with process isolation and dynamic configuration. Enables plug-and-play capabilities and independent scaling.

**Agent-as-Tool Composition**: Researcher agent exposed as tool to traders, enabling multi-agent collaboration and model flexibility. Promotes code reuse and sophisticated workflows.

**Multi-Model Routing**: Unified interface across OpenAI, DeepSeek, Grok, Gemini, OpenRouter with conditional initialization and intelligent routing. Provider-agnostic design with cost optimization.

**Async Lifecycle Control**: AsyncExitStack manages MCP server cleanup, ensuring guaranteed resource release. Concurrent execution via `asyncio.gather()` maximizes throughput.

**Concurrency Safety**: Per-account `asyncio.Lock` prevents race conditions. Latest state reloaded before transactions, ensuring integrity with concurrent traders.

**Pydantic Domain Models**: Type-safe models with automatic validation and JSON serialization. Enables accurate P&L calculation, full audit trail, and time series tracking.

**Real-Time Dashboard**: Gradio UI with Plotly charts, auto-refresh, and live log streaming. Provides operational visibility and debugging support.

---

## 📐 Architecture Diagram

```mermaid
flowchart TB
    subgraph "Trading Floor Scheduler"
        Scheduler[trading_floor.py<br/>Scheduler Loop]
    end

    subgraph "AI Traders"
        T1[Trader: Warren<br/>Value Investor]
        T2[Trader: George<br/>Macro Trader]
        T3[Trader: Ray<br/>Systematic Investor]
        T4[Trader: Cathie<br/>Crypto/Innovation]
    end

    subgraph "Researcher Agent"
        R[Researcher Agent<br/>Web Research & Analysis]
    end

    subgraph "Trader MCP Servers"
        A[Accounts Server<br/>Portfolio Management]
        M[Market Server<br/>Price Lookup]
        P[Push Server<br/>Notifications]
    end

    subgraph "Researcher MCP Servers"
        F[Fetch Server<br/>Web Scraping]
        B[Brave Search<br/>Web Search]
        MM1[Memory: Warren.db<br/>Knowledge Graph]
        MM2[Memory: George.db<br/>Knowledge Graph]
        MM3[Memory: Ray.db<br/>Knowledge Graph]
        MM4[Memory: Cathie.db<br/>Knowledge Graph]
    end

    subgraph "Data Layer"
        DB[(SQLite Database<br/>accounts.db)]
        MarketAPI[Polygon.io API<br/>Market Data]
    end

    subgraph "UI Layer"
        UI[Gradio Dashboard<br/>Real-time Monitoring]
    end

    Scheduler -->|"Concurrent Execution"| T1
    Scheduler -->|"Concurrent Execution"| T2
    Scheduler -->|"Concurrent Execution"| T3
    Scheduler -->|"Concurrent Execution"| T4

    T1 -->|"Uses as Tool"| R
    T2 -->|"Uses as Tool"| R
    T3 -->|"Uses as Tool"| R
    T4 -->|"Uses as Tool"| R

    T1 -->|"MCP Tools"| A
    T1 -->|"MCP Tools"| M
    T1 -->|"MCP Tools"| P
    T2 -->|"MCP Tools"| A
    T2 -->|"MCP Tools"| M
    T2 -->|"MCP Tools"| P
    T3 -->|"MCP Tools"| A
    T3 -->|"MCP Tools"| M
    T3 -->|"MCP Tools"| P
    T4 -->|"MCP Tools"| A
    T4 -->|"MCP Tools"| M
    T4 -->|"MCP Tools"| P

    R -->|"MCP Tools"| F
    R -->|"MCP Tools"| B
    R -->|"MCP Tools"| MM1
    R -->|"MCP Tools"| MM2
    R -->|"MCP Tools"| MM3
    R -->|"MCP Tools"| MM4

    A <-->|"Read/Write"| DB
    M -->|"Fetch Prices"| MarketAPI
    M -->|"Cache"| DB
    UI <-->|"Read"| DB
```

[View full architecture diagram](docs/diagrams/architecture.mmd) | [SVG version](docs/diagrams/architecture.svg)

---

## 📁 Repository Structure

```
intellitrade/
├── trading_floor.py      # Main scheduler orchestrating trader runs
├── traders.py             # Trader agent class and model setup
├── accounts.py            # Portfolio management with concurrency control
├── market.py              # Market data integration (Polygon.io)
├── database.py            # SQLite persistence layer
├── mcp_params.py          # MCP server configuration
├── templates.py           # AI agent prompts and instructions
├── tracers.py             # Observability and logging
├── accounts_server.py      # MCP server for account operations
├── accounts_client.py     # MCP client utilities
├── market_server.py       # MCP server for market data
├── push_server.py         # MCP server for push notifications
├── app.py                 # Gradio web UI dashboard
├── reset.py               # Trader strategy initialization
├── util.py                # UI utilities (CSS/JS)
├── accounts.db            # SQLite database file
└── memory/                # Per-trader memory databases
    ├── Warren.db
    ├── George.db
    ├── Ray.db
    └── Cathie.db
```

---

## 🚀 Quickstart Guide

### Prerequisites

- Python 3.12+
- [uv](https://github.com/astral-sh/uv) package manager
- [Node.js](https://nodejs.org/) (for `npx` commands)
- API keys: OpenAI, Polygon.io

### Installation

```bash
# Install dependencies
uv sync

# Copy environment template
cp .env.example .env

# Edit .env with your API keys
# Required: OPENAI_API_KEY, POLYGON_API_KEY
# Optional: DEEPSEEK_API_KEY, GOOGLE_API_KEY, GROK_API_KEY, OPENROUTER_API_KEY
# Optional: PUSHOVER_USER, PUSHOVER_TOKEN, BRAVE_API_KEY
```

### Initialize Traders

```bash
# Reset all traders with their strategies
uv run reset.py
```

### Run Trading Floor

```bash
# Start the automated trading scheduler
uv run trading_floor.py
```

### Launch Dashboard

```bash
# Start the Gradio web interface (separate terminal)
uv run app.py
```

The dashboard will open in your browser at `http://127.0.0.1:7860`

---

## ⚙️ Configuration & Environment

### Required Environment Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `OPENAI_API_KEY` | OpenAI API key (required for default models) | `sk-...` |
| `POLYGON_API_KEY` | Polygon.io API key (required) | `...` |

### Optional Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `POLYGON_PLAN` | Polygon subscription tier | `free` |
| `RUN_EVERY_N_MINUTES` | Scheduler interval (minutes) | `60` |
| `RUN_EVEN_WHEN_MARKET_IS_CLOSED` | Run outside market hours | `false` |
| `USE_MANY_MODELS` | Use different models per trader | `false` |
| `DEEPSEEK_API_KEY` | DeepSeek API key | - |
| `GOOGLE_API_KEY` | Google/Gemini API key | - |
| `GROK_API_KEY` | Grok/x.ai API key | - |
| `OPENROUTER_API_KEY` | OpenRouter API key | - |
| `PUSHOVER_USER` | Pushover user ID | - |
| `PUSHOVER_TOKEN` | Pushover API token | - |
| `BRAVE_API_KEY` | Brave Search API key | - |

### Feature Flags

- **`USE_MANY_MODELS=true`**: Assigns different AI models to each trader:
  - Warren → `gpt-4.1-mini` (OpenRouter)
  - George → `deepseek-chat` (DeepSeek)
  - Ray → `gemini-2.5-flash-preview-04-17` (Google)
  - Cathie → `grok-3-mini-beta` (Grok)

- **`RUN_EVEN_WHEN_MARKET_IS_CLOSED=true`**: Allows trading outside market hours

- **`POLYGON_PLAN`**: Controls market data access:
  - `free`: End-of-day prices (default)
  - `paid`: 15-minute delayed prices
  - `realtime`: Real-time market data

---

## 🔧 Operational Notes

### Concurrency Safety

The system uses **per-account `asyncio.Lock`** to prevent race conditions:

- Each account has a dedicated lock
- `buy_shares()` and `sell_shares()` acquire lock before modifying account
- Latest account state reloaded from database before each transaction
- Ensures transaction integrity even with concurrent traders

### Async Resource Management

- **AsyncExitStack**: All MCP servers managed in single context
- **Guaranteed Cleanup**: Servers closed even on exceptions
- **Timeout Handling**: 120-second timeout for MCP server connections

### Retry & Error Handling

- **Market Data Fallback**: Random price fallback per stakeholder requirements
- **Error Isolation**: Trader failures don't stop other traders
- **Logging**: All errors logged to database for analysis

### Database Schema

- **`accounts`**: Account data (JSON serialized)
- **`logs`**: Structured logging (trace, agent, function, generation, response, account)
- **`market`**: Cached market data per date

---

## 📊 Architecture Diagrams

- **[System Architecture](docs/diagrams/architecture.mmd)** - High-level system overview
- **[Runtime Sequence](docs/diagrams/runtime-sequence.mmd)** - Trading cycle execution flow
- **[Component Dependencies](docs/diagrams/components.mmd)** - Module relationships

See [ARCHITECTURE.md](docs/ARCHITECTURE.md) for detailed architectural documentation.

---

## 🧪 Testing & Local Development

Mock external APIs with `unittest.mock.patch`. Run async cycles with `asyncio.run()`. See [OPERATIONS.md](docs/OPERATIONS.md) for details.

## 🐳 Deployment

Dockerfile and docker-compose examples available. See [OPERATIONS.md](docs/OPERATIONS.md) for complete deployment guide.

---

## 🐳 Docker Setup

### Build the Docker Image

```bash
# Build the Docker image
docker build -t agentic-ai-trading .
```

### Run the Container

```bash
# Run the container (with environment variables)
docker run --env-file .env -p 7860:7860 agentic-ai-trading
```

### Benefits of Dockerization

Dockerizing the IntelliTrade system provides several advantages:

- **Portability**: Run the application consistently across different environments (development, staging, production) without worrying about Python version conflicts or dependency issues.

- **Isolation**: The application runs in a contained environment, preventing conflicts with system packages and ensuring clean dependency management.

- **Easy Deployment**: Deploy to any Docker-compatible platform (AWS ECS, Google Cloud Run, Azure Container Instances, Kubernetes) with minimal configuration.

- **Reproducibility**: The exact same environment can be recreated anywhere, making debugging and collaboration easier.

### Additional Docker Commands

**Rebuild without cache** (useful when dependencies change):
```bash
docker build --no-cache -t agentic-ai-trading .
```

**View container logs**:
```bash
docker logs -f <container-id>
```

**Run in detached mode** (background):
```bash
docker run -d --env-file .env -p 7860:7860 --name intellitrade agentic-ai-trading
```

**Stop and remove container**:
```bash
docker stop <container-id>
docker rm <container-id>
```

### Local vs Production Usage

**Local Development**:
- Use `--env-file .env` to load environment variables from your local `.env` file
- Mount volumes if you need persistent database storage: `-v $(pwd)/agents/intellitrade:/app/agents/intellitrade`
- Access the dashboard at `http://localhost:7860`

**Production Deployment**:
- Consider using Docker secrets or environment variable injection from your orchestration platform
- Use Docker volumes or external databases for persistent data storage
- Configure reverse proxy (nginx, Traefik) for HTTPS and domain routing
- Set up health checks and auto-restart policies

### Troubleshooting

**Port conflicts**: If port 7860 is already in use, map to a different port:
```bash
docker run --env-file .env -p 8080:7860 agentic-ai-trading
```

**Environment variables not loading**: Ensure your `.env` file is in the project root and contains all required variables (`OPENAI_API_KEY`, `POLYGON_API_KEY`, etc.).

**Container exits immediately**: Check logs with `docker logs <container-id>` to identify startup errors. Common issues include missing API keys or database initialization problems.

**Permission errors**: If you encounter permission issues with database files, ensure the container has write access to the mounted volumes or use Docker volumes for data persistence.

---

## 🔍 Troubleshooting

**Common Issues**: `POLYGON_API_KEY not found` → Check `.env` in `agents/` directory. `OPENAI_API_KEY not set` → Required for default models. `MCP server not found` → Install `uv`, `uvx`, `npx`. Database locks → Protected by `asyncio.Lock`. Market data fallback → Intentional (stakeholder requirement). See [OPERATIONS.md](docs/OPERATIONS.md) for details.

---

## 🗺️ Roadmap

Prometheus metrics, circuit breakers, idempotency keys, automated backups, health checks, rate limiting, structured logging, graceful shutdown, cost tracking, performance monitoring.

---

## 📚 Documentation

- **[ARCHITECTURE.md](docs/ARCHITECTURE.md)** - Detailed architectural documentation
- **[OPERATIONS.md](docs/OPERATIONS.md)** - Deployment and operations guide
- **[SECURITY.md](docs/SECURITY.md)** - Security best practices

---

## 📄 License

MIT License - see LICENSE file for details.

---

## 🙏 Credits

Built with:
- [OpenAI Agents SDK](https://github.com/openai/openai-agents)
- [Model Context Protocol](https://modelcontextprotocol.io/)
- [Polygon.io](https://polygon.io/) - Market data
- [Gradio](https://gradio.app/) - Web interface
- [Pydantic](https://docs.pydantic.dev/) - Data validation

