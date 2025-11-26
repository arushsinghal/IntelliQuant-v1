# Security Documentation

## API Key Management

### Current Implementation

API keys are stored in environment variables via `.env` file:

```bash
OPENAI_API_KEY=sk-...
POLYGON_API_KEY=...
```

**Location**: `.env` file in `agents/` directory (parent of `intellitrade/`)

### Best Practices

1. **Never commit `.env` to version control**
   - Ensure `.env` is in `.gitignore`
   - Use `.env.example` for documentation

2. **Rotate keys regularly**
   - Rotate API keys every 90 days
   - Update `.env` file with new keys
   - Restart system after rotation

3. **Use separate keys per environment**
   - Development keys for local testing
   - Production keys for live system
   - Never mix environments

4. **Limit key permissions**
   - Use API keys with minimal required permissions
   - Set spending limits where possible
   - Monitor API usage

### Key Rotation Procedure

1. Generate new API key from provider
2. Update `.env` file with new key
3. Restart trading floor
4. Verify system works with new key
5. Revoke old key after verification

---

## Input Validation

### MCP Tool Validation

MCP tools should validate all inputs:

**Current Implementation**:
- FastMCP uses Pydantic for schema validation
- Type hints in docstrings provide validation

**Recommended Enhancements**:
- Add explicit input validation
- Whitelist allowed stock symbols
- Validate quantity ranges
- Sanitize rationale text

### Example Validation

```python
# Recommended pattern
@mcp.tool()
async def buy_shares(name: str, symbol: str, quantity: int, rationale: str) -> str:
    # Validate symbol (whitelist)
    allowed_symbols = get_allowed_symbols()
    if symbol.upper() not in allowed_symbols:
        raise ValueError(f"Symbol {symbol} not in allowed list")
    
    # Validate quantity
    if quantity <= 0 or quantity > 10000:
        raise ValueError("Quantity must be between 1 and 10000")
    
    # Validate rationale length
    if len(rationale) > 1000:
        raise ValueError("Rationale too long (max 1000 chars)")
    
    # Proceed with trade
    return Account.get(name).buy_shares(symbol, quantity, rationale)
```

---

## SQL Injection Prevention

### Current Protection

All database queries use parameterized statements:

```python
# database.py
cursor.execute('SELECT account FROM accounts WHERE name = ?', (name.lower(),))
cursor.execute('''
    INSERT INTO accounts (name, account)
    VALUES (?, ?)
    ON CONFLICT(name) DO UPDATE SET account=excluded.account
''', (name.lower(), json_data))
```

**Status**: ✅ Protected against SQL injection

### Best Practices

- Always use parameterized queries
- Never use string formatting for SQL
- Validate inputs before database operations
- Use ORM or query builder for complex queries

---

## Rate Limiting

### Current State

**No rate limiting implemented**

### Recommended Implementation

**Per-API Rate Limiting**:

```python
from collections import defaultdict
from datetime import datetime, timedelta
import asyncio

class RateLimiter:
    def __init__(self, max_calls: int, period: float):
        self.max_calls = max_calls
        self.period = period
        self.calls = defaultdict(list)
    
    async def acquire(self, key: str):
        now = datetime.now()
        # Clean old entries
        self.calls[key] = [c for c in self.calls[key] if c > now - timedelta(seconds=self.period)]
        
        if len(self.calls[key]) >= self.max_calls:
            sleep_time = self.period - (now - self.calls[key][0]).total_seconds()
            await asyncio.sleep(sleep_time)
        
        self.calls[key].append(now)

# Usage
polygon_limiter = RateLimiter(max_calls=5, period=1.0)  # 5 calls/second
await polygon_limiter.acquire("polygon")
```

**Benefits**:
- Prevents API quota exhaustion
- Reduces costs
- Prevents rate limit errors

---

## Secrets Management

### Development

**Current**: `.env` file (acceptable for development)

### Production Recommendations

**Option 1: Environment Variables**
- Set in container/system environment
- Never in code or config files
- Use secrets management service

**Option 2: Secrets Manager**
- AWS Secrets Manager
- HashiCorp Vault
- Azure Key Vault
- Google Secret Manager

**Option 3: Kubernetes Secrets**
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: trading-secrets
type: Opaque
stringData:
  OPENAI_API_KEY: sk-...
  POLYGON_API_KEY: ...
```

### Rotation Strategy

1. **Automated Rotation**:
   - Use secrets manager with auto-rotation
   - Update `.env` or environment variables
   - Restart services after rotation

2. **Manual Rotation**:
   - Generate new keys
   - Update secrets manager
   - Update environment
   - Restart services
   - Verify functionality
   - Revoke old keys

---

## Network Security

### API Communication

**Current**: All API calls over HTTPS

**Recommendations**:
- Verify SSL certificates (default in Python)
- Use certificate pinning for critical APIs
- Monitor for certificate expiration

### Internal Communication

**MCP Servers**: Communicate via stdio (local only)

**Database**: SQLite file (local only)

**No network exposure** unless explicitly configured

---

## Access Control

### Database Access

**Current**: File-based SQLite (local access only)

**Recommendations**:
- Restrict file permissions: `chmod 600 accounts.db`
- Use database user permissions if using PostgreSQL/MySQL
- Encrypt database at rest

### API Access

**Current**: API keys provide access

**Recommendations**:
- Use API keys with IP restrictions (if supported)
- Monitor API usage for anomalies
- Set up alerts for unusual activity
- Use separate keys per service

---

## Logging & Auditing

### Current Logging

All operations logged to database:
- Account operations
- Trade executions
- API calls
- Errors

### Security Logging

**Recommended Enhancements**:
- Log all API key usage
- Log failed authentication attempts
- Log suspicious activity
- Log access to sensitive data

### Audit Trail

**Current**: Full transaction history in database

**Benefits**:
- Complete audit trail
- Timestamped operations
- Rationale capture (AI decisions)

---

## Error Handling

### Information Disclosure

**Current**: Error messages may contain sensitive information

**Recommendations**:
- Sanitize error messages in production
- Log full errors internally
- Return generic messages to users
- Never expose API keys in errors

### Example

```python
# Development
raise ValueError(f"API error: {api_key[:10]}... failed")

# Production
raise ValueError("API authentication failed")
# Log full error internally
logger.error(f"API error: {api_key[:10]}... failed: {e}")
```

---

## Dependency Security

### Package Management

**Current**: `uv` with lock file

**Best Practices**:
- Regularly update dependencies
- Review security advisories
- Use `uv audit` (when available)
- Pin dependency versions

### Vulnerability Scanning

**Recommended Tools**:
- `safety` (Python)
- `npm audit` (for Node.js dependencies)
- GitHub Dependabot
- Snyk

---

## Compliance Considerations

### Data Retention

**Current**: Indefinite retention

**Recommendations**:
- Implement data retention policies
- Archive old data
- Delete data after retention period
- Document retention schedule

### Privacy

**Current**: No PII collected

**Considerations**:
- Account names are not PII
- Transaction data is financial (may have regulations)
- Logs may contain sensitive information
- Implement data minimization

---

## Incident Response

### Security Incident Procedure

1. **Identify**: Detect security issue
2. **Contain**: Stop affected services
3. **Assess**: Determine scope and impact
4. **Remediate**: Fix vulnerabilities
5. **Recover**: Restart services
6. **Document**: Record incident and lessons learned

### Key Rotation on Compromise

If API keys are compromised:

1. Immediately revoke compromised keys
2. Generate new keys
3. Update `.env` or secrets manager
4. Restart all services
5. Monitor for unauthorized usage
6. Review access logs

---

## Security Checklist

### Pre-Deployment

- [ ] All API keys in secrets manager (not code)
- [ ] `.env` in `.gitignore`
- [ ] Input validation on all endpoints
- [ ] Rate limiting configured
- [ ] Error messages sanitized
- [ ] Dependencies up to date
- [ ] Security scanning completed
- [ ] Access controls configured
- [ ] Monitoring and alerting set up
- [ ] Backup and recovery tested

### Ongoing

- [ ] Regular key rotation
- [ ] Dependency updates
- [ ] Security log review
- [ ] Access audit
- [ ] Penetration testing
- [ ] Security training

---

## Recommendations Summary

### Immediate Actions

1. **Add input validation** to MCP tools
2. **Implement rate limiting** for API calls
3. **Set up secrets management** for production
4. **Add security logging** for sensitive operations
5. **Sanitize error messages** in production

### Future Enhancements

1. **Certificate pinning** for API calls
2. **IP restrictions** on API keys
3. **Automated vulnerability scanning**
4. **Security monitoring dashboard**
5. **Automated key rotation**

---

## References

- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [Python Security Best Practices](https://python.readthedocs.io/en/latest/library/security.html)
- [API Security Best Practices](https://owasp.org/www-project-api-security/)

