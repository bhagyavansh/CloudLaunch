from flask import Flask, jsonify, request
import time
import logging
import os
from datetime import datetime, timezone
from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST
import threading

app = Flask(__name__)

# Configuration
APP_NAME = os.getenv('APP_NAME', 'CloudLaunch')
APP_VERSION = os.getenv('APP_VERSION', '1.0.0')
LOG_LEVEL = os.getenv('LOG_LEVEL', 'INFO')
PORT = int(os.getenv('PORT', 5000))

# Configure structured logging
logging.basicConfig(
    level=getattr(logging, LOG_LEVEL),
    format='{"timestamp": "%(asctime)s", "level": "%(levelname)s", "app": "%(name)s", "message": "%(message)s"}',
    handlers=[
        logging.StreamHandler(),
        logging.FileHandler('app.log')
    ]
)
logger = logging.getLogger(__name__)

# Prometheus metrics
request_count = Counter(
    'http_requests_total',
    'Total HTTP requests',
    ['method', 'endpoint', 'status']
)

request_latency = Histogram(
    'http_request_duration_seconds',
    'HTTP request latency',
    ['method', 'endpoint']
)

error_count = Counter(
    'http_errors_total',
    'Total HTTP errors',
    ['method', 'endpoint', 'status']
)

app_uptime = Gauge(
    'app_uptime_seconds',
    'Application uptime in seconds'
)

active_requests = Gauge(
    'active_requests',
    'Number of active requests'
)

# Track application start time
start_time = time.time()

def update_uptime():
    """Update uptime metric periodically"""
    while True:
        app_uptime.set(time.time() - start_time)
        time.sleep(5)

# Start uptime tracking thread
uptime_thread = threading.Thread(target=update_uptime, daemon=True)
uptime_thread.start()

@app.before_request
def before_request():
    """Track active requests"""
    active_requests.inc()
    request.start_time = time.time()

@app.after_request
def after_request(response):
    """Track request metrics"""
    active_requests.dec()
    
    latency = time.time() - request.start_time
    request_latency.labels(
        method=request.method,
        endpoint=request.url_rule.rule if request.url_rule else "unmatched"
    ).observe(latency)
    
    request_count.labels(
        method=request.method,
        endpoint=request.url_rule.rule if request.url_rule else "unmatched",
        status=response.status_code
    ).inc()
    
    if response.status_code >= 400:
        error_count.labels(
            method=request.method,
            endpoint=request.url_rule.rule if request.url_rule else "unmatched",
            status=response.status_code
        ).inc()
    
    logger.info(
        f"Request completed",
        extra={
            "method": request.method,
            "endpoint": request.path,
            "status": response.status_code,
            "latency_ms": round(latency * 1000, 2)
        }
    )
    
    return response

@app.route('/health')
def health():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "app": APP_NAME,
        "version": APP_VERSION
    }), 200

@app.route('/ready')
def ready():
    """Readiness check endpoint"""
    return jsonify({
        "status": "ready",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "checks": {
            "database": "not_configured",
            "cache": "not_configured"
        }
    }), 200

@app.route('/metrics')
def metrics():
    """Prometheus metrics endpoint"""
    return generate_latest(), 200, {'Content-Type': CONTENT_TYPE_LATEST}

@app.route('/')
def index():
    """Root endpoint"""
    return jsonify({
        "app": APP_NAME,
        "version": APP_VERSION,
        "status": "running",
        "endpoints": {
            "health": "/health",
            "ready": "/ready",
            "metrics": "/metrics"
        }
    }), 200

@app.route('/api/data', methods=['GET', 'POST'])
def api_data():
    """Sample API endpoint for testing"""
    if request.method == 'GET':
        return jsonify({
            "data": "sample_data",
            "timestamp": datetime.now(timezone.utc).isoformat()
        }), 200
    elif request.method == 'POST':
        data = request.get_json()
        logger.info("POST data received")
        return jsonify({
            "status": "received",
            "data": data
        }), 201

@app.errorhandler(404)
def not_found(error):
    logger.warning(f"404 error: {request.path}")
    return jsonify({
        "error": "Not Found",
        "path": request.path
    }), 404

@app.errorhandler(500)
def internal_error(error):
    logger.error(f"500 error: {str(error)}")
    return jsonify({
        "error": "Internal Server Error"
    }), 500

if __name__ == '__main__':
    logger.info(f"Starting {APP_NAME} v{APP_VERSION} on port {PORT}")
    app.run(host='0.0.0.0', port=PORT, debug=False)
