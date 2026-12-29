import pytest
import requests
import time
import os
import sys

# Add parent directory to path
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from app.main import app

@pytest.fixture
def client():
    """Create a test client for the Flask app"""
    app.config['TESTING'] = True
    with app.test_client() as client:
        yield client

def test_index_endpoint(client):
    """Test the root endpoint"""
    response = client.get('/')
    assert response.status_code == 200
    data = response.get_json()
    assert 'app' in data
    assert 'version' in data
    assert data['app'] == 'CloudLaunch'

def test_health_endpoint(client):
    """Test the health check endpoint"""
    response = client.get('/health')
    assert response.status_code == 200
    data = response.get_json()
    assert data['status'] == 'healthy'
    assert 'timestamp' in data
    assert 'app' in data

def test_ready_endpoint(client):
    """Test the readiness check endpoint"""
    response = client.get('/ready')
    assert response.status_code == 200
    data = response.get_json()
    assert data['status'] == 'ready'
    assert 'checks' in data

def test_metrics_endpoint(client):
    """Test the Prometheus metrics endpoint"""
    response = client.get('/metrics')
    assert response.status_code == 200
    assert 'text/plain' in response.content_type

def test_api_data_get(client):
    """Test the API data GET endpoint"""
    response = client.get('/api/data')
    assert response.status_code == 200
    data = response.get_json()
    assert 'data' in data
    assert 'timestamp' in data

def test_api_data_post(client):
    """Test the API data POST endpoint"""
    test_data = {'key': 'value'}
    response = client.post('/api/data', json=test_data)
    assert response.status_code == 201
    data = response.get_json()
    assert data['status'] == 'received'

def test_404_endpoint(client):
    """Test 404 error handling"""
    response = client.get('/nonexistent')
    assert response.status_code == 404
    data = response.get_json()
    assert 'error' in data

def test_metrics_increment(client):
    """Test that metrics are incremented after requests"""
    # Make a request
    client.get('/')
    
    # Check metrics
    response = client.get('/metrics')
    assert response.status_code == 200
    metrics_text = response.data.decode('utf-8')
    assert 'http_requests_total' in metrics_text
