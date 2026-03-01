const express = require('express');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

let stats = {
  requests: [],
  totalRequests: 0,
  uniqueIPs: new Set(),
  blockedIPs: [],
  ddosAttempts: 0,
  failedLogins: 0,
  sqlInjectionAttempts: 0,
  xssAttempts: 0,
  pathTraversalAttempts: 0,
  serverMetrics: {
    cpuUsage: Math.random() * 30 + 10,
    memoryUsage: Math.random() * 40 + 20,
    diskIO: Math.random() * 100,
    networkConnections: Math.floor(Math.random() * 50) + 10,
    loadAverage: Math.random() * 2
  }
};

const attackPatterns = {
  sqlInjection: ["'", "OR 1=1", "UNION SELECT", "DROP TABLE", "--", ";"],
  xss: ["<script>", "javascript:", "onerror=", "onload="],
  pathTraversal: ["../", "..\\", "%2e%2e", "etc/passwd"]
};

function detectAttack(url, body) {
  const input = (url + JSON.stringify(body)).toLowerCase();
  
  for (const pattern of attackPatterns.sqlInjection) {
    if (input.includes(pattern.toLowerCase())) {
      stats.sqlInjectionAttempts++;
      return { type: 'SQL_INJECTION', pattern };
    }
  }
  
  for (const pattern of attackPatterns.xss) {
    if (input.includes(pattern.toLowerCase())) {
      stats.xssAttempts++;
      return { type: 'XSS', pattern };
    }
  }
  
  for (const pattern of attackPatterns.pathTraversal) {
    if (input.includes(pattern.toLowerCase())) {
      stats.pathTraversalAttempts++;
      return { type: 'PATH_TRAVERSAL', pattern };
    }
  }
  
  return null;
}

function getGeoLocation() {
  const countries = ['RU', 'US', 'CN', 'DE', 'FR', 'GB', 'JP', 'BR', 'IN', 'UA'];
  return countries[Math.floor(Math.random() * countries.length)];
}

function generateIP() {
  return `${Math.floor(Math.random() * 255)}.${Math.floor(Math.random() * 255)}.${Math.floor(Math.random() * 255)}.${Math.floor(Math.random() * 255)}`;
}

app.use((req, res, next) => {
  const ip = req.headers['x-forwarded-for'] || generateIP();
  const attack = detectAttack(req.url, req.body);
  
  stats.totalRequests++;
  stats.uniqueIPs.add(ip);
  
  const statusCode = req.path.includes('error') ? 500 : 
                     req.path.includes('notfound') ? 404 : 
                     req.path.includes('forbidden') ? 403 : 200;
  
  const responseTime = Math.random() * 500 + 10;
  
  stats.requests.push({
    timestamp: new Date().toISOString(),
    ip: ip,
    method: req.method,
    path: req.path,
    statusCode: statusCode,
    responseTime: Math.round(responseTime),
    userAgent: req.headers['user-agent'] || 'Unknown',
    country: getGeoLocation(),
    attack: attack,
    bytesSent: Math.floor(Math.random() * 10000) + 100
  });
  
  if (stats.requests.length > 1000) {
    stats.requests = stats.requests.slice(-500);
  }
  
  stats.serverMetrics.cpuUsage = Math.min(100, stats.serverMetrics.cpuUsage + (Math.random() * 5 - 2));
  stats.serverMetrics.memoryUsage = Math.min(100, stats.serverMetrics.memoryUsage + (Math.random() * 3 - 1));
  
  next();
});

app.get('/', (req, res) => {
  res.send(`
    <html>
    <head><title>Demo Monitoring Site</title></head>
    <body style="font-family: Arial; padding: 20px; background: #1a1a2e; color: #eee;">
      <h1>Demo Site for Monitoring</h1>
      <p>This site generates metrics for your monitoring app.</p>
      <h2>API Endpoints:</h2>
      <ul>
        <li><a href="/api/metrics">/api/metrics</a> - Full metrics</li>
        <li><a href="/api/health">/api/health</a> - Health check</li>
        <li><a href="/api/logs">/api/logs</a> - Recent logs</li>
        <li><a href="/api/threats">/api/threats</a> - Threat summary</li>
        <li><a href="/api/server">/api/server</a> - Server metrics</li>
      </ul>
      <h2>Simulate Attacks:</h2>
      <ul>
        <li><a href="/api/simulate/ddos">/api/simulate/ddos</a> - DDoS attack</li>
        <li><a href="/api/simulate/attack?ip=1.2.3.4">/api/simulate/attack?ip=X.X.X.X</a> - Attack from IP</li>
        <li><a href="/api/reset">/api/reset</a> - Reset stats</li>
      </ul>
      <h2>Test Attack Patterns:</h2>
      <ul>
        <li><a href="/search?q=' OR 1=1">SQL Injection test</a></li>
        <li><a href="/search?q=<script>alert(1)</script>">XSS test</a></li>
        <li><a href="/file?path=../../../etc/passwd">Path traversal test</a></li>
      </ul>
    </body>
    </html>
  `);
});

app.get('/api/metrics', (req, res) => {
  const now = new Date();
  const oneHourAgo = new Date(now - 60 * 60 * 1000);
  
  const recentRequests = stats.requests.filter(r => new Date(r.timestamp) > oneHourAgo);
  const requestsPerMinute = recentRequests.length / 60;
  
  const responseCodes = {
    '2xx': recentRequests.filter(r => r.statusCode >= 200 && r.statusCode < 300).length,
    '3xx': recentRequests.filter(r => r.statusCode >= 300 && r.statusCode < 400).length,
    '4xx': recentRequests.filter(r => r.statusCode >= 400 && r.statusCode < 500).length,
    '5xx': recentRequests.filter(r => r.statusCode >= 500).length
  };
  
  const countryDistribution = {};
  recentRequests.forEach(r => {
    countryDistribution[r.country] = (countryDistribution[r.country] || 0) + 1;
  });
  
  const methodDistribution = { GET: 0, POST: 0, PUT: 0, DELETE: 0 };
  recentRequests.forEach(r => {
    if (methodDistribution[r.method] !== undefined) {
      methodDistribution[r.method]++;
    }
  });
  
  const avgResponseTime = recentRequests.length > 0 
    ? Math.round(recentRequests.reduce((sum, r) => sum + r.responseTime, 0) / recentRequests.length)
    : 0;
  
  const totalBytes = recentRequests.reduce((sum, r) => sum + r.bytesSent, 0);
  
  res.json({
    site: {
      url: 'http://localhost:3000',
      name: 'Demo Monitoring Site',
      version: '1.0.0'
    },
    traffic: {
      totalRequests: stats.totalRequests,
      requestsPerMinute: Math.round(requestsPerMinute * 10) / 10,
      uniqueIPs: stats.uniqueIPs.size,
      avgResponseTime: avgResponseTime,
      totalBytes: totalBytes,
      bytesPerSecond: Math.round(totalBytes / 3600)
    },
    responseCodes: responseCodes,
    geo: countryDistribution,
    methods: methodDistribution,
    security: {
      ddosAttempts: stats.ddosAttempts,
      failedLogins: stats.failedLogins,
      sqlInjectionAttempts: stats.sqlInjectionAttempts,
      xssAttempts: stats.xssAttempts,
      pathTraversalAttempts: stats.pathTraversalAttempts,
      blockedIPs: stats.blockedIPs.slice(-20)
    },
    server: stats.serverMetrics,
    uptime: process.uptime()
  });
});

app.get('/api/health', (req, res) => {
  const isHealthy = stats.serverMetrics.cpuUsage < 90 && stats.serverMetrics.memoryUsage < 90;
  res.json({
    status: isHealthy ? 'healthy' : 'degraded',
    uptime: process.uptime(),
    timestamp: new Date().toISOString()
  });
});

app.get('/api/logs', (req, res) => {
  const limit = parseInt(req.query.limit) || 100;
  res.json({
    logs: stats.requests.slice(-limit).reverse()
  });
});

app.get('/api/threats', (req, res) => {
  const attacks = stats.requests
    .filter(r => r.attack)
    .slice(-50)
    .reverse()
    .map(r => ({
      timestamp: r.timestamp,
      ip: r.ip,
      type: r.attack.type,
      pattern: r.attack.pattern,
      path: r.path,
      severity: r.attack.type === 'SQL_INJECTION' ? 'HIGH' : 'MEDIUM'
    }));
  
  res.json({
    totalThreats: stats.sqlInjectionAttempts + stats.xssAttempts + stats.pathTraversalAttempts,
    recentThreats: attacks,
    ddosAttempts: stats.ddosAttempts
  });
});

app.get('/api/server', (req, res) => {
  res.json({
    ...stats.serverMetrics,
    uptime: process.uptime(),
    timestamp: new Date().toISOString()
  });
});

app.get('/api/config', (req, res) => {
  res.json({
    siteUrl: 'http://localhost:3000',
    apiEndpoints: {
      metrics: 'http://localhost:3000/api/metrics',
      health: 'http://localhost:3000/api/health',
      logs: 'http://localhost:3000/api/logs',
      threats: 'http://localhost:3000/api/threats',
      server: 'http://localhost:3000/api/server'
    },
    monitorInterval: 5000,
    alertThresholds: {
      responseTime: 3000,
      cpuUsage: 80,
      memoryUsage: 85,
      errorRate: 10
    }
  });
});

app.get('/api/simulate/ddos', (req, res) => {
  const count = 100;
  for (let i = 0; i < count; i++) {
    const ip = generateIP();
    stats.uniqueIPs.add(ip);
    stats.totalRequests++;
    stats.requests.push({
      timestamp: new Date().toISOString(),
      ip: ip,
      method: 'GET',
      path: '/',
      statusCode: 200,
      responseTime: Math.round(Math.random() * 2000 + 1000),
      userAgent: 'DDoS-Bot-' + i,
      country: getGeoLocation(),
      attack: null,
      bytesSent: 1000
    });
  }
  
  stats.ddosAttempts++;
  stats.serverMetrics.cpuUsage = Math.min(100, stats.serverMetrics.cpuUsage + 30);
  stats.serverMetrics.memoryUsage = Math.min(100, stats.serverMetrics.memoryUsage + 20);
  stats.serverMetrics.loadAverage = stats.serverMetrics.loadAverage + 3;
  
  res.json({ 
    message: `Simulated ${count} DDoS requests`,
    ddosAttempts: stats.ddosAttempts
  });
});

app.get('/api/simulate/attack', (req, res) => {
  const ip = req.query.ip || generateIP();
  stats.blockedIPs.push({
    ip: ip,
    reason: 'Suspicious activity',
    timestamp: new Date().toISOString()
  });
  
  res.json({
    message: `Blocked IP: ${ip}`,
    blockedIPs: stats.blockedIPs.length
  });
});

app.get('/api/reset', (req, res) => {
  stats = {
    requests: [],
    totalRequests: 0,
    uniqueIPs: new Set(),
    blockedIPs: [],
    ddosAttempts: 0,
    failedLogins: 0,
    sqlInjectionAttempts: 0,
    xssAttempts: 0,
    pathTraversalAttempts: 0,
    serverMetrics: {
      cpuUsage: Math.random() * 30 + 10,
      memoryUsage: Math.random() * 40 + 20,
      diskIO: Math.random() * 100,
      networkConnections: Math.floor(Math.random() * 50) + 10,
      loadAverage: Math.random() * 2
    }
  };
  res.json({ message: 'Stats reset' });
});

app.get('/search', (req, res) => {
  res.json({ query: req.query.q, results: [] });
});

app.get('/file', (req, res) => {
  res.json({ path: req.query.path, content: 'demo' });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Demo monitoring site running on http://localhost:${PORT}`);
  console.log(`API endpoints available at http://localhost:${PORT}/api/metrics`);
});
