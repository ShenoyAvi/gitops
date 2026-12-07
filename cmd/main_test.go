package main

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestHandlers(t *testing.T) {
	handler := newHandler()

	tests := []struct {
		name       string
		path       string
		wantStatus int
		wantBody   string
	}{
		{
			name:       "home endpoint",
			path:       "/",
			wantStatus: http.StatusOK,
			wantBody:   "Hello from Kubernetes!\n",
		},
		{
			name:       "health endpoint",
			path:       "/health",
			wantStatus: http.StatusOK,
			wantBody:   "OK\n",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(
				http.MethodGet,
				tt.path,
				nil,
			)

			rec := httptest.NewRecorder()

			handler.ServeHTTP(rec, req)

			if rec.Code != tt.wantStatus {
				t.Errorf(
					"expected status %d, got %d",
					tt.wantStatus,
					rec.Code,
				)
			}

			if rec.Body.String() != tt.wantBody {
				t.Errorf(
					"expected body %q, got %q",
					tt.wantBody,
					rec.Body.String(),
				)
			}
		})
	}
}
