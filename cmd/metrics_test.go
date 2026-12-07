package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestPrometheusMetrics(t *testing.T) {
	handler := newHandler()

	// Simulate requests to our application.
	paths := []string{"/", "/health"}

	for _, path := range paths {
		req := httptest.NewRequest(http.MethodGet, path, nil)
		rec := httptest.NewRecorder()

		handler.ServeHTTP(rec, req)

		if rec.Code != http.StatusOK {
			t.Fatalf("expected status 200 for %s, got %d",
				path, rec.Code)
		}
	}

	// Scrape the metrics endpoint.
	req := httptest.NewRequest(http.MethodGet, "/metrics", nil)
	rec := httptest.NewRecorder()

	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected metrics endpoint status 200, got %d",
			rec.Code)
	}

	body := rec.Body.String()

	// Verify request counters.
	expectedMetrics := []string{
		`http_requests_total{method="GET",route="/",status="200"} 1`,
		`http_requests_total{method="GET",route="/health",status="200"} 1`,
		`http_request_duration_seconds_count{method="GET",route="/"} 1`,
		`http_request_duration_seconds_count{method="GET",route="/health"} 1`,
		`http_requests_in_flight 0`,
		"go_goroutines",
	}

	for _, metric := range expectedMetrics {
		if !strings.Contains(body, metric) {
			t.Errorf("expected metric not found: %s", metric)
		}
	}

	// Scraping /metrics should not increment application request counters.
	if strings.Contains(body, `route="/metrics"`) {
		t.Error("/metrics requests should not be counted as application traffic")
	}
}
