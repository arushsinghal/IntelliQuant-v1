# Operations Guide

## Preflight Checklist

Before deploying IntelliTrade, ensure:

- [ ] Python 3.12+ installed
- [ ] `uv` package manager installed
- [ ] `npx` available (Node.js installed)
- [ ] `uvx` available (comes with `uv`)
- [ ] `.env` file configured with required API keys
- [ ] Database directory writable
- [ ] Network access to Polygon.io and AI provider APIs

---

## Environment Setup

### Required Dependencies

**System Tools**:
- `uv`: Python package manager ([install](https://github.com/astral-sh/uv))
- `npx`: Node.js package runner (comes with Node.js)
- `uvx`: Universal package runner (comes with `uv`)

**Python Version**:
- Python 3.12 or higher required
- Check: `python --version`

### Installation Steps

```bash
# 1. Install uv (if not installed)
curl -LsSf https://astral.sh/uv/install.sh | sh

# 2. Install dependencies
cd agents/intellitrade
uv sync

# 3. Create .env file
cp .env.example .env  # Or create manually

# 4. Configure environment variables
# Edit .env with your API keys
```

---

## Environment Variables

### Required Variables

```bash
# OpenAI API (required for default models)
OPENAI_API_KEY=sk-...

# Polygon.io API (required)
POLYGON_API_KEY=...
```

### Optional Variables

```bash
# Polygon subscription tier
POLYGON_PLAN=free  # Options: free, paid, realtime

# Scheduler configuration
RUN_EVERY_N_MINUTES=60
RUN_EVEN_WHEN_MARKET_IS_CLOSED=false
USE_MANY_MODELS=false

# Additional AI providers (only needed if USE_MANY_MODELS=true)
DEEPSEEK_API_KEY=...
GOOGLE_API_KEY=...
GROK_API_KEY=...
OPENROUTER_API_KEY=...

# Push notifications (optional)
PUSHOVER_USER=...
PUSHOVER_TOKEN=...

# Web search (optional)
BRAVE_API_KEY=...
```

### Environment File Location

The `.env` file should be located at:
```
agents/.env  (parent directory of intellitrade/)
```

The code looks for it at `../env` relative to `intellitrade/` directory.

---

## Initialization

### Reset Traders

Before first run, initialize trader strategies:

```bash
uv run reset.py
```

This will:
- Create accounts for Warren, George, Ray, Cathie
- Set initial balance ($10,000 each)
- Assign investment strategies
- Create memory databases

### Verify Database

Check that `accounts.db` was created:

```bash
ls -lh accounts.db
sqlite3 accounts.db "SELECT name FROM accounts;"
```

---

## Running the System

### Trading Floor (Background Process)

Start the automated trading scheduler:

```bash
uv run trading_floor.py
```

**Output**:
```
Starting scheduler to run every 60 minutes
```

**Behavior**:
- Checks market hours (unless `RUN_EVEN_WHEN_MARKET_IS_CLOSED=true`)
- Runs all traders concurrently
- Waits `RUN_EVERY_N_MINUTES` between cycles
- Continues indefinitely until stopped

**Stopping**:
- Press `Ctrl+C` to stop gracefully
- System will complete current cycle before stopping

### Dashboard (Separate Process)

Start the web interface in a separate terminal:

```bash
uv run app.py
```

**Output**:
```
Running on local URL:  http://127.0.0.1:7860
```

**Access**:
- Opens automatically in browser
- Or navigate to `http://127.0.0.1:7860`

**Features**:
- Real-time portfolio values
- Portfolio charts
- Holdings and transactions tables
- Live log streaming

---

## Monitoring

### Database Queries

**Check account balances**:
```bash
sqlite3 accounts.db "SELECT name, json_extract(account, '$.balance') as balance FROM accounts;"
```

**View recent logs**:
```bash
sqlite3 accounts.db "SELECT datetime, name, type, message FROM logs ORDER BY datetime DESC LIMIT 20;"
```

**Check market data cache**:
```bash
sqlite3 accounts.db "SELECT date FROM market ORDER BY date DESC LIMIT 5;"
```

### Log Analysis

**View trader-specific logs**:
```bash
sqlite3 accounts.db "SELECT datetime, type, message FROM logs WHERE name='warren' ORDER BY datetime DESC LIMIT 10;"
```

**View errors**:
```bash
sqlite3 accounts.db "SELECT datetime, name, message FROM logs WHERE type='error' ORDER BY datetime DESC;"
```

**View account operations**:
```bash
sqlite3 accounts.db "SELECT datetime, name, message FROM logs WHERE type='account' ORDER BY datetime DESC LIMIT 20;"
```

---

## Backup & Recovery

### Manual Backup

**Database backup**:
```bash
# Create timestamped backup
cp accounts.db "backups/accounts_$(date +%Y%m%d_%H%M%S).db"

# Or use sqlite3 backup command
sqlite3 accounts.db ".backup 'backups/accounts_backup.db'"
```

**Memory databases**:
```bash
# Backup all memory databases
tar -czf "backups/memory_$(date +%Y%m%d_%H%M%S).tar.gz" memory/*.db
```

### Automated Backups

**Cron job example** (daily at 2 AM):
```bash
0 2 * * * cd /path/to/intellitrade && cp accounts.db "backups/accounts_$(date +\%Y\%m\%d).db"
```

### Recovery

**Restore database**:
```bash
# Stop trading floor
# Copy backup over current database
cp backups/accounts_YYYYMMDD_HHMMSS.db accounts.db
# Restart trading floor
```

**Restore memory databases**:
```bash
# Stop trading floor
# Extract backup
tar -xzf backups/memory_YYYYMMDD_HHMMSS.tar.gz
# Restart trading floor
```

---

## Troubleshooting

### "POLYGON_API_KEY not found"

**Symptoms**: System fails to start with ValueError

**Solutions**:
1. Check `.env` file exists in `agents/` directory
2. Verify key is set: `grep POLYGON_API_KEY ../.env`
3. Check file permissions: `ls -la ../.env`
4. Verify key is valid (not empty, correct format)

### "OPENAI_API_KEY not set"

**Symptoms**: Error when creating default models

**Solutions**:
1. Add `OPENAI_API_KEY=sk-...` to `.env`
2. Verify key is valid
3. Check key has sufficient credits

### "MCP server not found"

**Symptoms**: Errors about `uv`, `uvx`, or `npx` not found

**Solutions**:
1. Install `uv`: `curl -LsSf https://astral.sh/uv/install.sh | sh`
2. Install Node.js (for `npx`): `brew install node` or `apt install nodejs`
3. Verify in PATH: `which uv && which npx && which uvx`
4. Restart terminal after installation

### Database Lock Errors

**Symptoms**: SQLite database locked errors

**Solutions**:
1. Ensure only one trading floor process running
2. Check file permissions: `ls -la accounts.db`
3. Verify no other process accessing database
4. If persistent, restart system

### Market Data Fallback

**Symptoms**: Random prices in trades

**Explanation**: This is intentional behavior (stakeholder requirement). System falls back to random prices when Polygon API fails.

**Monitoring**:
- Check logs for API errors: `SELECT * FROM logs WHERE message LIKE '%Polygon API error%'`
- Verify Polygon API key is valid
- Check Polygon API status

### Trader Not Executing

**Symptoms**: Trader appears in logs but no trades

**Solutions**:
1. Check market hours (unless `RUN_EVEN_WHEN_MARKET_IS_CLOSED=true`)
2. Verify trader has sufficient balance
3. Check logs for errors: `SELECT * FROM logs WHERE name='warren' AND type='error'`
4. Verify MCP servers are starting correctly

### UI Not Updating

**Symptoms**: Dashboard shows stale data

**Solutions**:
1. Check auto-refresh is enabled (should be automatic)
2. Manually refresh browser
3. Check database has recent data: `SELECT MAX(datetime) FROM logs`
4. Restart UI: Stop and restart `app.py`

---

## Performance Tuning

### Scheduler Interval

Adjust `RUN_EVERY_N_MINUTES` based on needs:

- **Faster cycles**: Lower value (e.g., `30` for 30-minute intervals)
- **Cost optimization**: Higher value (e.g., `120` for 2-hour intervals)

**Trade-offs**:
- More frequent = more API calls = higher costs
- Less frequent = slower response to market changes

### Market Data Caching

Market data is cached per date. To force refresh:

```bash
# Clear market cache
sqlite3 accounts.db "DELETE FROM market WHERE date='2024-01-15';"
```

### Concurrent Execution

Traders run concurrently by default. To run sequentially (not recommended):

Modify `trading_floor.py`:
```python
# Instead of:
await asyncio.gather(*[trader.run() for trader in traders])

# Use:
for trader in traders:
    await trader.run()
```

**Note**: Sequential execution significantly increases cycle time.

---

## Maintenance

### Database Cleanup

**Old logs** (keep last 30 days):
```sql
DELETE FROM logs WHERE datetime < datetime('now', '-30 days');
```

**Old market data** (keep last 90 days):
```sql
DELETE FROM market WHERE date < date('now', '-90 days');
```

### Memory Database Cleanup

Memory databases can grow large. To reset:

```bash
# Stop trading floor
rm memory/*.db
# Restart - databases will be recreated
```

---

## Deployment Considerations

### Production Checklist

- [ ] Set up automated backups
- [ ] Configure monitoring/alerting
- [ ] Set up log rotation
- [ ] Configure rate limiting
- [ ] Set up health checks
- [ ] Configure graceful shutdown
- [ ] Set up error alerting
- [ ] Document runbooks

### Resource Requirements

**Minimum**:
- CPU: 2 cores
- RAM: 2 GB
- Disk: 1 GB (for database and logs)

**Recommended**:
- CPU: 4 cores
- RAM: 4 GB
- Disk: 10 GB (with backups)

### Scaling Considerations

- Each trader runs independently
- Can run traders on different machines
- Database can be moved to shared storage
- MCP servers can be externalized

---

## Support

For issues or questions:
1. Check logs in database
2. Review [ARCHITECTURE.md](ARCHITECTURE.md) for system design
3. Review [SECURITY.md](SECURITY.md) for security concerns
4. Check GitHub issues (if applicable)

