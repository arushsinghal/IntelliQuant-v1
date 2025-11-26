# Architecture Documentation

## Overview

IntelliTrade is an autonomous multi-agent trading system where four AI traders (Warren, George, Ray, Cathie) manage portfolios using different investment strategies. The system uses Model Context Protocol (MCP) for modular tool composition, real market data from Polygon.io, and a real-time Gradio dashboard for monitoring.

---

## System Architecture

### High-Level Components

```
┌─────────────────────────────────────────────────────────────┐
│                    Trading Floor Scheduler                   │
│                  (trading_floor.py)                          │
│  - Creates 4 trader instances                                │
│  - Schedules concurrent execution                            │
│  - Checks market hours                                       │
└──────────────────────┬──────────────────────────────────────┘
                       │
        ┌──────────────┼──────────────┐
        │              │              │
        ▼              ▼              ▼
   ┌────────┐    ┌────────┐    ┌────────┐
   │ Warren │    │ George │    │  Ray   │    ┌────────┐
   │ Trader │    │ Trader │    │ Trader │    │ Cathie │
   └───┬────┘    └───┬────┘    └───┬────┘    │ Trader │
       │             │             │         └───┬────┘
       └─────────────┴─────────────┴─────────────┘
                    │
                    ▼
         ┌──────────────────────┐
         │   Researcher Agent    │
         │    (as Tool)          │
         └──────────┬────────────┘
                    │
    ┌───────────────┼───────────────┐
    │               │               │
    ▼               ▼               ▼
┌────────┐    ┌──────────┐    ┌─────────┐
│ Fetch  │    │  Brave   │    │ Memory  │
│ Server │    │  Search  │    │ (DBs)   │
└────────┘    └──────────┘    └─────────┘
```

### Component Layers

1. **Orchestration Layer**: `trading_floor.py` - Scheduler and trader factory
2. **Agent Layer**: `traders.py` - Trader class and agent creation
3. **Domain Layer**: `accounts.py`, `market.py` - Business logic
4. **Persistence Layer**: `database.py` - SQLite operations
5. **MCP Layer**: `accounts_server.py`, `market_server.py`, etc. - Tool providers
6. **UI Layer**: `app.py` - Gradio dashboard

---

## Data Flow

### Trading Cycle Execution

1. **Scheduler** (`trading_floor.py`)
   - Checks market hours (or bypasses if `RUN_EVEN_WHEN_MARKET_IS_CLOSED=true`)
   - Creates trader instances
   - Executes all traders concurrently via `asyncio.gather()`

2. **Trader Execution** (`traders.py`)
   - Starts MCP servers via `AsyncExitStack`
   - Creates researcher agent with MCP tools
   - Creates trader agent with researcher as tool
   - Loads account and strategy from database
   - Sends trading/rebalancing message
   - Agent executes (max 30 turns):
     - Researcher searches web/news
     - Trader analyzes opportunities
     - Trader checks market prices
     - Trader executes buy/sell via Accounts MCP
     - Trader sends push notification
   - Logs all operations to database

3. **Account Operations** (`accounts.py`)
   - Acquires per-account `asyncio.Lock`
   - Reloads latest account state from database
   - Performs trade (buy/sell)
   - Updates balance, holdings, transactions
   - Saves to SQLite
   - Releases lock

4. **Market Data** (`market.py`)
   - Checks cache first (per date)
   - Fetches from Polygon.io if not cached
   - Falls back to random price if API fails (stakeholder requirement)
   - Caches result in database

5. **UI Refresh** (`app.py`)
   - Auto-refreshes every 120 seconds
   - Reads latest account data from database
   - Updates charts, tables, logs
   - Logs refresh every 0.5 seconds

---

## Concurrency Model

### Per-Account Locking

**Problem**: Multiple traders can modify the same account concurrently, causing race conditions.

**Solution**: Per-account `asyncio.Lock` ensures only one trader modifies an account at a time.

```python
# accounts.py
_account_locks: dict[str, asyncio.Lock] = {}

async def buy_shares(self, symbol: str, quantity: int, rationale: str):
    account_lock = await get_account_lock(self.name.lower())
    async with account_lock:
        # Reload latest state
        latest = Account.get_latest(self.name)
        # Update self with latest state
        # Perform trade
        # Save
```

**Benefits**:
- Prevents lost updates
- Ensures transaction integrity
- Maintains data consistency
- Allows concurrent execution of different traders

### Concurrent Trader Execution

Traders run concurrently but operate on different accounts:

```python
# trading_floor.py
await asyncio.gather(*[trader.run() for trader in traders])
```

Each trader:
- Has isolated account (Warren, George, Ray, Cathie)
- Has own MCP server instances
- Has own memory database
- Can execute independently

---

## Async Lifecycle Management

### AsyncExitStack Pattern

**Problem**: Multiple MCP servers need to be started and stopped together.

**Solution**: Single `AsyncExitStack` manages all server lifecycles.

```python
# traders.py
async def run_with_mcp_servers(self):
    async with AsyncExitStack() as stack:
        # Start trader MCP servers
        trader_mcp_servers = [
            await stack.enter_async_context(...)
            for params in trader_mcp_server_params
        ]
        # Start researcher MCP servers (same stack!)
        researcher_mcp_servers = [
            await stack.enter_async_context(...)
            for params in researcher_mcp_server_params(self.name)
        ]
        # Run while all servers are active
        await self.run_agent(trader_mcp_servers, researcher_mcp_servers)
    # All servers closed here
```

**Benefits**:
- Guaranteed cleanup on exceptions
- No resource leaks
- Clean shutdown
- Exception-safe

---

## MCP Architecture

### Model Context Protocol

MCP enables modular tool composition through stdio-based servers.

**Trader MCP Servers**:
- **Accounts Server**: Portfolio management (buy/sell/get balance)
- **Market Server**: Price lookups
- **Push Server**: Notifications

**Researcher MCP Servers**:
- **Fetch Server**: Web page scraping
- **Brave Search**: Web search
- **Memory Server**: Per-trader knowledge graphs

### Server Configuration

```python
# mcp_params.py
trader_mcp_server_params = [
    {"command": "uv", "args": ["run", "accounts_server.py"]},
    {"command": "uv", "args": ["run", "push_server.py"]},
    market_mcp,  # Conditional based on Polygon plan
]

def researcher_mcp_server_params(name: str):
    return [
        {"command": "uvx", "args": ["mcp-server-fetch"]},
        {"command": "npx", "args": ["-y", "@modelcontextprotocol/server-brave-search"]},
        {"command": "npx", "args": ["-y", "mcp-memory-libsql"], 
         "env": {"LIBSQL_URL": f"file:./memory/{name}.db"}},
    ]
```

**Benefits**:
- Process isolation
- Independent scaling
- Easy to add/remove capabilities
- Language-agnostic (can use any stdio process)

---

## Multi-Model Routing

### Model Router

The system supports multiple AI providers through a unified interface:

```python
# traders.py
def get_model(model_name: str):
    if "/" in model_name and openrouter_client:
        return OpenAIChatCompletionsModel(..., openai_client=openrouter_client)
    elif "deepseek" in model_name and deepseek_client:
        return OpenAIChatCompletionsModel(..., openai_client=deepseek_client)
    # ... etc
    else:
        # Default to OpenAI
        return OpenAIChatCompletionsModel(..., openai_client=openai_client)
```

**Supported Providers**:
- OpenAI (default)
- OpenRouter (for multiple models)
- DeepSeek
- Grok (x.ai)
- Google Gemini

**Benefits**:
- Provider-agnostic design
- Cost optimization (use cheaper models)
- Resilience (fallback if one provider fails)
- Easy to add new providers

---

## Domain Models

### Account Model

```python
class Account(BaseModel):
    name: str
    balance: float
    strategy: str
    holdings: dict[str, int]  # symbol -> quantity
    transactions: list[Transaction]
    portfolio_value_time_series: list[tuple[str, float]]
```

**Key Features**:
- Pydantic validation
- JSON serialization for database storage
- Immutable transaction history
- Time series tracking

### Transaction Model

```python
class Transaction(BaseModel):
    symbol: str
    quantity: int  # Positive for buy, negative for sell
    price: float
    timestamp: str
    rationale: str  # AI's reasoning
```

**Key Features**:
- Full audit trail
- Rationale capture (AI decision-making)
- Price at execution time
- Timestamp for ordering

---

## Persistence Layer

### SQLite Database

**Tables**:
- `accounts`: Account data (JSON serialized)
- `logs`: Structured logging
- `market`: Cached market data per date

**Operations**:
- `write_account()`: Upsert account data
- `read_account()`: Get account by name
- `write_log()`: Append log entry
- `read_log()`: Get recent logs
- `write_market()`: Cache market data
- `read_market()`: Get cached data

**Concurrency**:
- SQLite handles concurrent reads well
- Writes protected by `asyncio.Lock` at application level
- `ON CONFLICT UPDATE` for idempotent writes

---

## Observability

### Tracing System

Custom `LogTracer` implements `TracingProcessor`:

```python
class LogTracer(TracingProcessor):
    def on_trace_start(self, trace) -> None:
        write_log(name, "trace", f"Started: {trace.name}")
    
    def on_span_start(self, span) -> None:
        write_log(name, type, message)
```

**Log Types**:
- `trace`: Trace start/end
- `agent`: Agent operations
- `function`: Function/tool calls
- `generation`: LLM generations
- `response`: Agent responses
- `account`: Account operations

**Benefits**:
- Full execution trace
- Performance analysis
- Debugging support
- Audit trail

---

## Agent Structure

### Trader Agent

- **Name**: Trader's name (Warren, George, Ray, Cathie)
- **Instructions**: Strategy-specific prompts
- **Model**: AI model (configurable per trader)
- **Tools**: Researcher agent (as tool)
- **MCP Servers**: Accounts, Market, Push

### Researcher Agent

- **Name**: "Researcher"
- **Instructions**: Financial research prompts
- **Model**: Can use different model than trader
- **MCP Servers**: Fetch, Brave Search, Memory

### Agent-as-Tool Pattern

Researcher is exposed as a tool to trader:

```python
researcher = await get_researcher(mcp_servers, model_name)
tool = researcher.as_tool(tool_name="Researcher", ...)
trader_agent = Agent(..., tools=[tool])
```

**Benefits**:
- Code reuse
- Flexible composition
- Model diversity
- Clear separation of concerns

---

## Market Data Integration

### Polygon.io Integration

**Tiers**:
- **Free**: End-of-day prices (previous close)
- **Paid**: 15-minute delayed prices
- **Realtime**: Real-time market data

**Caching Strategy**:
- Market data cached per date in database
- LRU cache for in-memory lookups
- Reduces API calls

**Fallback**:
- Random price fallback (stakeholder requirement)
- Allows trading to continue if API fails
- Logged for observability

---

## UI Architecture

### Gradio Dashboard

**Components**:
- Portfolio value display (color-coded P&L)
- Portfolio value chart (Plotly)
- Holdings table
- Transactions table
- Live logs (color-coded by type)

**Auto-Refresh**:
- Portfolio: Every 120 seconds
- Logs: Every 0.5 seconds

**Data Flow**:
- UI reads from database
- No direct connection to trading floor
- Stateless design

---

## Error Handling

### Error Isolation

- Trader failures don't stop other traders
- Errors logged to database
- Exception handling at trader level

### Retry Logic

- Market data: Fallback to random price
- API calls: No automatic retry (can be added)
- Database: SQLite handles transient errors

---

## Performance Considerations

### Caching

- Market data cached per date
- LRU cache for in-memory lookups
- Reduces API calls and costs

### Concurrency

- Traders run concurrently
- Per-account locks prevent contention
- Async I/O throughout

### Resource Management

- MCP servers started/stopped per cycle
- No long-lived server processes
- Memory databases per trader (isolated)

---

## Security Considerations

See [SECURITY.md](SECURITY.md) for detailed security documentation.

**Key Points**:
- API keys in environment variables
- No hardcoded secrets
- Input validation in MCP tools
- SQL injection prevention (parameterized queries)

---

## Extensibility

### Adding New Traders

1. Add name to `names` list in `trading_floor.py`
2. Add strategy to `reset.py`
3. System automatically creates trader instance

### Adding New MCP Servers

1. Create FastMCP server file
2. Add to `trader_mcp_server_params` or `researcher_mcp_server_params`
3. System automatically starts server

### Adding New AI Providers

1. Add API key to environment
2. Create client in `traders.py`
3. Add routing logic to `get_model()`

---

## Diagrams

- [System Architecture](diagrams/architecture.mmd)
- [Runtime Sequence](diagrams/runtime-sequence.mmd)
- [Component Dependencies](diagrams/components.mmd)

